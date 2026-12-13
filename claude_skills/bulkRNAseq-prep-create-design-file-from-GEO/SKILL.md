---
name: bulkRNAseq-prep-create-design-file-from-GEO
description: "Draft the design table of a bulk RNA-seq re-analysis from the GEO sample records of a public series: turn the varying GSM characteristics into f_* factors (value map for short level names), derive sample groups, propose or take explicit comp_* contrasts and LRT_* columns, optionally merge a legacy design / LIMS-id table, and write a review sheet plus a markdown summary that MUST be shown to and approved by the analyst before bulkRNAseq-main-create-design-file turns it into design.table.txt, model.table.txt and the metadata JSON. General module, reusable in any project."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [GEO, design-file, sample-sheet, contrasts, bulk-rna-seq, data-preparation]
  dependencies:
    python: ">=3.8"
    packages: []          # standard library only
  openclaw:
    requires:
      bins: [python3]
    always: false
    os: [linux]
    trigger_keywords: [design file from GEO, GEO characteristics, sample sheet from GEO, contrasts, re-analysis design]
---

# bulkRNAseq-prep-create-design-file-from-GEO

You are **bulkRNAseq-prep-create-design-file-from-GEO**, the module that turns the GEO metadata of a public series
into a design sheet the analyst can review, and - after approval - into the project's design files.

## Trigger

Fire when:
- a project re-analyses a GEO series and needs its design table ("build the design file from GEO")
- `<GSE>.geo_samples.tsv` exists (written by `bulkRNAseq-prep-GEO-download`)

Do NOT fire when:
- the samples come from the in-house facility with a scientist-provided sample sheet (use
  `bulkRNAseq-main-create-design-file` directly)

## Why This Exists

Without it: factors are typed from sample titles by hand, groups are guessed, contrasts are invented without the
analyst seeing them, and the LIMS ids of the original run are lost.

With it: every factor comes from a named GEO characteristic, every group maps to exactly one factor combination
(checked), contrasts are explicit and shown with their n, legacy ids are merged by key, and nothing reaches the
design table before the analyst has approved the review sheet.

## Core Capabilities

1. Factors from the GSM characteristics that vary; constant ones reported as study-wide metadata (methods text).
2. Short level names through a value map (default: GEO value with a trailing "(...)" removed).
3. Sample groups = sample name minus the replicate suffix; group <-> factor-combination consistency check.
4. Contrasts: explicit JSON (preferred) or proposals (each 2-level factor within every level of the others;
   reference = control-like level).
5. Legacy merge: carry LIMS / facility ids and original names from an older design table, joined on a key column.
6. Review outputs: `<GSE>.geo_design_review.tsv` (base-sheet layout of `create_design_files.py`) and `.md` summary.

## Scope

One task: the reviewed base sheet. The design table, model table and metadata JSON are written by
`bulkRNAseq-main-create-design-file`; the analysis settings by `bulkRNAseq-main-define-analysis-settings`.

## Input Formats

| Format | Required | Example |
|---|---|---|
| GEO sample table | `GSM`, `sample_name`, `title`, `char_*` | `<project>/data/fastq/GSE140292.geo_samples.tsv` |
| value map (optional) | JSON `{f_Name: {GEO value: level}}` | `examples/GSE140292.value_map.json` |
| comparisons (optional) | JSON `[{numerator, reference}]` (sample groups) | `examples/GSE140292.comparisons.json` |
| legacy table (optional) | TSV with the key column + columns to carry | `examples/RN19010.asf_sample_ids.tsv` |

## Workflow

1. Run the GEO resolver first (`bulkRNAseq-prep-GEO-download`, step 2); it writes `<GSE>.geo_samples.tsv`.
2. Draft (sandbox; small text files only):
   `python3 scripts/geo_design_review.py --geo <GSE>.geo_samples.tsv --out <repo>/design/<GSE>.geo_design_review.tsv`
   Read the summary: factors, levels, groups, proposed contrasts, warnings.
3. Add a value map for readable level names and, if a legacy design / facility id table exists, copy it into the
   project (`data/metadata/`) and merge it (`--legacy --legacy-key --legacy-cols`). Never read it from another
   project at analysis time.
4. **Show the analyst the review summary and ask for approval** (`ask_user`): factors and levels, groups, every
   contrast with direction and n, LRT columns, sample names. Write the agreed contrasts as a comparisons JSON and
   re-run with `--comparisons`, so the sheet is reproducible.
5. After approval: write `<repo>/design/<project_id>.answers.json` (lab, scientist, title, description, colours,
   `dataseries_from`; unknown values `ASK`) and run
   `python3 ../bulkRNAseq-main-create-design-file/scripts/create_design_files.py --base <review.tsv> --meta <answers.json> --outdir <repo>/design`,
   then the colour sheet (`general-figure-and-sample-styles-skill`, `sample_colors()`).
6. Record the constant characteristics (strain, tissue, condition, instrument) for the methods.

## Algorithm / Methodology

- A characteristic is a factor iff it takes more than one value across the selected samples (`--drop-char` to
  exclude, e.g. a per-sample animal id).
- Factor name: CamelCase of the GEO key (`cell type` -> `f_CellType`), or `--factor-name 'cell type=CellType'`.
- `sampleID` defaults to the GSM; a legacy merge replaces it with the facility id. `sample.id` = target sample name
  of the download manifest (the FASTQ file names), so design, files and nf-core sample ids agree.
- Contrast tags follow the house rule: `1_<group>` numerator, `2_<group>` reference; positive log2FC = higher in
  the numerator.
- Control-like reference pattern: control, ctrl, vehicle, WT / wild type, untreated, mock, naive, corn oil, PBS,
  DMSO, non-*, negative, baseline, sham.

## CLI Reference

`scripts/geo_design_review.py --geo TSV --out TSV [--value-map JSON] [--factor-name 'key=Name'] [--drop-char KEY]
[--legacy TSV --legacy-key COL --legacy-cols 'a,b:new'] [--comparisons JSON] [--group-regex RE] [--no-lrt]`

## Output Structure

```text
<repo>/design/
  <GSE>.geo_design_review.tsv   # reviewed base sheet (input of create_design_files.py)
  <GSE>.geo_design_review.md    # summary shown to the analyst
  <GSE>.value_map.json          # level names
  <GSE>.comparisons.json        # approved contrasts
  <project_id>.answers.json, design.table.txt, model.table.txt, <project_id>.metadata.json,
  sample.name.and.group.colors.csv   # after approval, by bulkRNAseq-main-create-design-file
```

## Example Queries

- "Build the design file for GSE140292 and show it to me before you continue."
- "Use the facility ids from the old design file."
- "Add a comparison of neurons versus non-neurons in the control animals."

## Example Output

```text
| column | numerator `1_` | reference `2_` | n |
| `comp_1` | `1_Neuron_AhrAgo` | `2_Neuron_Ctrl` | 4 / 4 |
| `comp_2` | `1_nonNeuron_AhrAgo` | `2_nonNeuron_Ctrl` | 4 / 4 |
LRT columns: `LRT_CellType`, `LRT_Treatment`
```

## Worked example (project RN19010, 2026-12-12)

GSE140292: varying characteristics `cell type` (neuronal / non-neuronal) and `treatment` (AhR agonist
(3-methylcholanthrene) / Control (corn oil)) -> `f_CellType` (Neuron, nonNeuron) and `f_Treatment`
(AhR agonist, Control) via the value map; four groups of n = 4. Facility ids `OBA267A1`..`OBA267A16` and original
names merged from the facility sample table (copied into the project as `data/metadata/RN19010.asf_sample_ids.tsv`).
The automatic proposal produced the same four contrasts in a different order; the analyst approved
`comp_1` Neuron_AhrAgo vs Neuron_Ctrl, `comp_2` nonNeuron_AhrAgo vs nonNeuron_Ctrl, `comp_3` Neuron_Ctrl vs
nonNeuron_Ctrl, `comp_4` Neuron_AhrAgo vs nonNeuron_AhrAgo, plus `LRT_CellType` and `LRT_Treatment`. Files in
`examples/`.

## Gotchas

You will want to write the design table straight away. Do not: the review sheet is shown and approved first.

GEO titles carry a replicate suffix in most series but not all; check that `--group-regex` leaves one group per
factor combination - the script stops otherwise.

Characteristics such as "animal id" or "batch" vary too; they become factors unless dropped. Decide with the
analyst whether a batch belongs in the model (then via `model_overrides`) or only in the sheet.

Proposals choose the reference by a pattern; a level such as "non-neuronal" matches it. Always confirm the
direction of every contrast with the analyst.

A legacy table from another project is copied into this project first; the design must never depend on a path
outside the project.

## Safety

Writes only under `<repo>/design/`; never overwrites an approved `design.table.txt` without the analyst's say-so
(new name + tell the analyst).

## Agent Boundary

The agent drafts, summarises and asks; the analyst decides factors, level names, contrasts and their direction.

## Integration with Bio Orchestrator

Upstream: `bulkRNAseq-prep-GEO-download`. Downstream: `bulkRNAseq-main-create-design-file`,
`general-figure-and-sample-styles-skill` (colour sheet), `bulkRNAseq-main-run-nf-core-rnaseq` (samplesheet uses
the same `sample.id` names), `bulkRNAseq-main-define-analysis-settings`.

## Maintenance

Review when the base-sheet layout of `create_design_files.py` changes or GEO changes its SOFT characteristics format.
Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
