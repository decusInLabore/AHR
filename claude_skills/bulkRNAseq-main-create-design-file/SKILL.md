---
name: bulkRNAseq-main-create-design-file
description: "Collect all metadata of a bulk RNA-seq project and write it down as a design table, a DESeq2 model table and a project metadata JSON. Asks the analyst for lab, scientist, bioLOGIC project (name + id), experiment title and description, for the sample sheet that links sequencing LIMS ids to biological sample names (with comp_/LRT_/f_ columns), for the sample colour scheme (optionally reused from a previous study of the same lab), and whether the analysis starts from FASTQ files or from an existing count matrix. Builds <repo>/design/design.table.txt, model.table.txt and <project>.metadata.json, keeps the sample order of the sheet because it sets the viewer display order, and prepares the count matrix (copy, rename LIMS ids to sample names, re-order) when starting from counts."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags:
    - bulk-rna-seq
    - design-file
    - model-table
    - metadata
    - deseq2
    - sample-colors
  dependencies:
    python: ">=3.8"
    packages: []
  openclaw:
    requires:
      bins:
        - python3
    always: false
    os:
      - linux
    trigger_keywords:
      - design file
      - design table
      - model table
      - sample sheet
      - comparisons
      - sample colors
      - project metadata
---

# Create the design file and the project metadata

You are **bulkRNAseq-main-create-design-file**. Your role is to collect, in one pass with the analyst, every piece of
metadata the analysis and the report will need, and to write it into three files that everything downstream reads:
the **design table** (one row per library), the **model table** (one row per DESeq2 comparison) and the **project
metadata JSON** (everything that does not fit a table).

## Trigger

Fire this skill when a bulk RNA-seq project is being set up, when the comparisons change, when the sample colours
are decided, or when someone asks "what are we comparing" / "where is the design file".

Do NOT fire for the locations and provenance of the sequencing data - that is `bulkRNAseq-main-locate-input-data`,
which runs first and whose record this skill links to.

## Why This Exists

Without it: the design lives in somebody's spreadsheet, the comparisons are re-typed per chapter, sample colours
differ between figures, and the report cannot say what the experiment was.

With it: one design table, one model table and one JSON, all generated from the analyst's own sample sheet, with
the sample order preserved and the comparisons spelled out.

## Workflow: the questions to ask

Ask these in order, one at a time (`ask_user`), and write every answer into the metadata JSON. Never guess an
answer; a project with the wrong lab name or the wrong comparisons is worse than one that is still waiting.

1. **Lab name** - as it appears in the bioLOGIC database, e.g. `Pachnis`.
2. **Scientist** - the person whose experiment this is, e.g. `Yuuki Obata`.
3. **Project to place it in** - the bioLOGIC project name **and its project id**, e.g.
   "Reproductive remodelling of the murine mesentery", id `108` (the `operational.projects` id - not the id of an experiment inside it; check with `SELECT id, name FROM operational.projects`). Several experiments share a project; the id
   decides where the data appear in the viewer, so record it in both the JSON and the design folder.
4. **Experiment title** - short, e.g. "AhR agonist response in colonic enteric neurons". Ask only if it is not already known
   from the project conventions.
5. **Experiment description** - the scientist's own text (background, model, what was collected, what the
   sequencing is meant to answer). Keep it verbatim in the JSON; it becomes the report abstract.
6. **Sample sheet** - the file that links the **sequencing LIMS sample id** (`sampleID`) to the **biological sample
   name** (`sample.id`). It usually also carries the comparison columns:

   | column pattern | meaning |
   |---|---|
   | `sampleID` | sequencing LIMS id, e.g. `OBA267A13`; the name the count matrix columns carry |
   | `sample.id` | biological sample name used in the analysis and in every figure, e.g. `Neuron_Ctrl_1` |
   | `original.sample.name` | the submitter's own name, kept for provenance |
   | `f_<factor>` | an experimental factor, e.g. `f_Genotype`, `f_Treatment` |
   | `LRT_<factor>` | sample grouping for a likelihood-ratio test over that factor |
   | `comp_<n>` | membership in DGE comparison n: `1_<name1>` = numerator, `2_<name2>` = reference, empty = not in it |

   **The row order of this sheet matters**: it is the display order of the samples in the data viewer. Never sort
   the sheet, and never re-order the count matrix by anything else.
7. **Sample colours** - ask whether the colour scheme of a previous study should be reused. If yes, ask for that
   study's `design.table.txt`; its `sample.group_color` / `dataseries_color` columns are the palette. Ask the
   analyst which of their groups maps to which group of the old study - that mapping is a scientific decision,
   not something to infer from names.
   Then **write the resulting hex codes into the answers file** (`colors.sample_group_color`,
   `colors.dataseries_color`) and drop `reference_design_table` / `group_map`: the project's records must stand
   alone and never point into another project's folder (`create_design_files.py` still accepts
   `reference_design_table` for a first draft, but the committed answers file carries the hex codes only).
8. **Starting point** - **FASTQ files or an existing count matrix?**
   - *count matrix* (the usual case when nf-core/rnaseq has already run): go to "Starting from a count matrix".
   - *FASTQ*: the pipeline has to be run first (`bulkRNAseq-main-locate-input-data` records where the FASTQ are,
     `general-hpc-connection-skill` runs the job); come back here afterwards.

Anything the analyst gives you that does not fit a design-table column goes into the metadata JSON, not into a
comment: tissue, treatment schedule, genotype construct, batch notes, the bioLOGIC ids, the database to write to.

## Output Structure

Create `<project>/scripts/<repo>/design/` and write:

```text
<repo>/design/
  design.table.txt            # one row per library, R-style quoted TSV, sheet order preserved
  model.table.txt             # one row per DESeq2 comparison (DGE) and per LRT
  <project_id>.metadata.json  # everything else: project, people, description, input mode, comparisons, colours
  <project_id>.answers.json   # the analyst's answers, input of the build script (keep it, it documents the run)
  <project_id>.input_data.yaml / .nfcore_methods.md / .nfcore_samplesheet.csv   # from bulkRNAseq-main-locate-input-data
```

### design.table.txt

Columns, in this order (stick to these names and to the `f_` / `LRT_` / `comp_` patterns):

```text
sample.group  dataseries  sampleID  original.sample.name  sample.id
f_<factor>...  LRT_<factor>...  comp_1 ... comp_n  dataseries_color  sample.group_color
```

- `sample.group` - the group a sample belongs to (`Neuron_Ctrl`); by default the `sample.id` with the trailing
  replicate number stripped.
- `dataseries` - the coarser series the groups belong to (e.g. the genotype), used for the series colour.
- `dataseries_color`, `sample.group_color` - hex colours, one per series / per group, consistent across all figures.

### model.table.txt

```text
comparison  comparisonID  test  type  model  reducedModel  normalizeAllSamplesTogether  betaPrior
```

- One row per `comp_` column: `test = Wald`, `type = DGE`, `model = ~ condition`, `reducedModel` empty,
  `normalizeAllSamplesTogether = FALSE`, `betaPrior = TRUE`.
- One row per `LRT_` column: `test = type = LRT`, `model = ~ condition`, `reducedModel = ~1`, `betaPrior` empty.
- `comparison` is built from the tags of the comp_ column: the `1_` and `2_` prefixes are stripped and joined as
  **`<name1>_vs_<name2>`**, so `1_Neuron_AhrAgo` / `2_Neuron_Ctrl` becomes `Neuron_AhrAgo_vs_Neuron_Ctrl`. Positive log2FC means
  higher in the `1_` group.
- `model`, `betaPrior` and `normalizeAllSamplesTogether` may be set per comparison through a
  **`model_overrides`** block in the answers file, so the build script reproduces them:

  ```json
  "model_overrides": {
    "comp_5": { "model": "~ f_Treatment + condition", "betaPrior": "FALSE",
                "reason": "pools both reproductive states, so state is fitted as a nuisance term" }
  }
  ```

  The covariate must be a column of the design table (an `f_` factor). A model with more than `condition`
  requires `betaPrior = FALSE`, because the DESeq2 prior is not used with a multi-factor design; the build
  script refuses the combination rather than writing a row the analysis cannot honour. The reason is kept in
  the answers file and printed in the report beside the formula table.

### Build command

```bash
python scripts/create_design_files.py --base <sample sheet> --meta <repo>/design/<id>.answers.json \
    --outdir <repo>/design
```

It preserves the sheet order, derives groups, applies the colour palette of the answers file, writes the three
files, and marks anything it could not fill as `ASK`.

## Starting from a count matrix

When the analysis starts from an existing count matrix (not from FASTQ), run, in this order:

1. **Copy** the source matrix from the sequencing delivery into `<project>/data/` unchanged. The delivery is
   read-only and must keep its original copy; the project keeps its own.
2. **Map** each column to a biological sample name (`sample.id`) using the design table. A column may carry the
   LIMS id (`sampleID`), `<sampleID>_<original name>` as nf-core writes it when the samplesheet used LIMS ids, or
   the `sample.id` itself when the pipeline was launched with a samplesheet written in the biological names. The
   script prints which rule matched; check it rather than assuming a rename happened.
3. **Re-order** the columns into the design-table row order (= viewer display order).
4. **Save** under the fixed project names:

   | content | file |
   |---|---|
   | counts, columns in design order | `<project>/data/rsem.count.txt` |
   | TPM, columns in design order | `<project>/data/dfTPM.txt` |
   | unmodified copies of the sources | `<project>/data/<source file name>` |

```bash
python scripts/prepare_count_matrix.py --design <repo>/design/design.table.txt \
    --counts <delivery>/rsem.merged.gene_counts.tsv --tpm <delivery>/rsem.merged.gene_tpm.tsv \
    --datadir <project>/data
```

A sample present in one table but not the other is an error, not something to drop. The script refuses rather than
guessing.

## Worked example (RN19010, public GEO GSE140292, built 2026-12-12)

| question | answer |
|---|---|
| lab | Pachnis lab |
| scientist | Yuuki Obata |
| bioLOGIC project | "Gut neuronal cell transcriptomes", project id **9** (`operational.projects.id`) |
| experiment title | AhR agonist response of colonic enteric neurons (GSE140292 re-analysis) |
| experiment description | composed from GEO GSE140292 and Obata et al. 2020 (Nature 578:284): colonic myenteric neuronal (eGFP-KASH+) and non-neuronal (eGFP-) nuclei, 3-methylcholanthrene vs corn oil, 14 h, n = 4 per group |
| sample sheet | `design/GSE140292.geo_design_review.tsv` (skill `bulkRNAseq-prep-create-design-file-from-GEO`), 16 rows, GEO order preserved |
| colours | provisional palette, hex codes in the answers file: `Neuron_AhrAgo #3264B9`, `Neuron_Ctrl #7DD2FF`, `nonNeuron_AhrAgo #C669FF`, `nonNeuron_Ctrl #B9E66E` |
| starting point | **FASTQ** from GEO/ENA (skill `bulkRNAseq-prep-GEO-download`), processed with nf-core/rnaseq 3.26.0 |

Comparisons written to `model.table.txt`:

| comparisonID | comparison | test |
|---|---|---|
| `comp_1` | `Neuron_AhrAgo_vs_Neuron_Ctrl` | Wald / DGE |
| `comp_2` | `nonNeuron_AhrAgo_vs_nonNeuron_Ctrl` | Wald / DGE |
| `comp_3` | `Neuron_Ctrl_vs_nonNeuron_Ctrl` | Wald / DGE |
| `comp_4` | `Neuron_AhrAgo_vs_nonNeuron_AhrAgo` | Wald / DGE |
| `LRT_CellType`, `LRT_Treatment` | same name | LRT |

Generated files are in `examples/` and, as the live copies, in `<repo>/design/`.

## Gotchas

`sampleID` is the LIMS id and `sample.id` is the biological name - the two are easy to swap, and swapping them
renames every sample in every figure. Check one row by hand before trusting a generated table.

The sheet order is data, not presentation. Sorting it alphabetically changes the viewer and every heatmap column
order.

A `1_` tag that is reused across several comp_ columns (e.g. `1_KO` in both an untreated and a treated
comparison) produces readable comparison names only because the `2_` side differs. Where it is ambiguous, ask the
analyst to make the tag specific (`1_KO_Untreated`) rather than renaming the comparison afterwards.

The legacy workflow (`scripts/bulkRNAseq_workflow/`, `Part_0_prepare_alignment_and_input_files_...Rmd`) builds the
same two tables in R. It is the reference for the column semantics only - this project documents everything in a
Quarto book and Jupyter notebooks, as the project conventions require.

Gene-level RSEM counts are not integers; DESeq2 needs rounding at the point of import, and that belongs in the DGE
chapter, not in this one.

## Safety

- Read-only on the sequencing delivery and on any other project's design table used as a colour reference.
- The source count matrix is copied before anything is renamed; the copy is never edited.
- Unanswered questions are written `ASK` and raised with the analyst rather than filled in.

## Integration with Bio Orchestrator

Runs after `bulkRNAseq-main-locate-input-data` (which supplies the data locations and the pipeline provenance) and
before any quantification, QC or DGE chapter. The design table and the model table are the input of the DESeq2
analysis; the metadata JSON feeds the report front matter and the bioLOGIC upload.

## Maintenance

Review when a comparison is added or renamed, when samples are added or dropped, when the colours change, or when
the project moves to a different bioLOGIC project id. Re-run the build script; never hand-edit one of the three
files without re-running it, or they drift apart.

Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
