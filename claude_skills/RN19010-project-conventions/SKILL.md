---
name: RN19010-project-conventions
description: "Mandatory house rules for project RN19010 (re-analysis of the published bulk nuclear RNA-seq GSE140292: colonic myenteric neuronal and non-neuronal nuclei from mice treated with the AhR agonist 3-methylcholanthrene or corn oil; Obata et al. 2020 Nature 578:284; Pachnis lab, Yuuki Obata; Crick BABS, Stefan Boeing). Load at the START of EVERY conversation in this project, before any planning or code. Plan first and confirm with the analyst; submit as much work as possible as Slurm jobs on the Crick HPC; design table design/design.table.txt (f_CellType, f_Treatment, LRT_*, comp_1..comp_4) is the single source of truth; fixed naming sample.id / sample.name / sampleColor; fixed output paths; lists the skill modules to load and the open decisions."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [project-conventions, bulk-rna-seq, differential-expression, design-file, GEO, AhR, enteric-nervous-system, RN19010]
  dependencies:
    python: ">=3.10"
    packages: [pandas, numpy, matplotlib, pyyaml]
  openclaw:
    requires:
      bins: [python3, Rscript]
    always: false
    os: [linux]
    trigger_keywords: [project RN19010, AHR, AhR agonist, 3MC, GSE140292, enteric neurons, house rules, project conventions, start of conversation, design file]
---

# RN19010 Project Conventions

You are **RN19010-project-conventions**, the project skill module for project RN19010: a stand-alone re-analysis of
the published bulk nuclear RNA-seq of colonic myenteric neurons and non-neuronal cells from mice treated with the
aryl hydrocarbon receptor (AhR) agonist 3-methylcholanthrene (3MC) or vehicle (corn oil). Your role is to apply the
project house rules at the start of every conversation: plan first, confirm the plan with the analyst, run the
work on the Crick HPC, follow the bulk RNA-seq base approach, and load the listed skill modules.

## Trigger

Fire this skill when the user says any of:
- anything at the START of a conversation in project RN19010 (loaded before any planning or code)
- "project RN19010", "AHR", "AhR agonist", "3MC", "GSE140292", "enteric neurons", "house rules", "project conventions"
- a request to plan or start an analysis in this project
- a question about the design file, the contrasts (`comp_1` .. `comp_4`), sample naming, object or output locations

Do NOT fire when:
- the task only concerns report style, folder layout, the environment, HPC jobs, figure styles or the process map;
  those are the modules listed under *Skill modules to load*, which this skill tells you to load anyway

## Why This Exists

Without it: each conversation picks its own counts matrix, sample names, contrast definitions and output paths,
runs heavy steps on the Claude machine, and starts without a confirmed plan.

With it: one set of project rules (plan first, confirm, cluster first, one design file, fixed sample naming, fixed
output locations) and the list of skill modules that govern the rest.

## Core Capabilities

1. Plan-first, confirm-first rule for every analysis that is more than a single look-up.
2. Cluster-first rule: every step that runs a tool over data is a Slurm job on the Crick HPC.
3. The bulk RNA-seq base approach for this project: design file, contrasts, DE engine, result table conventions.
4. Fixed naming and fixed output locations for FASTQ, counts, DE tables, figures and reports.
5. The list of skill modules to load, their precedence, and the decisions still open.

## Scope

One task: set the project rules at the start of a conversation. Specific analyses, report styling, environment,
HPC and figure styles are handled by the sibling modules listed under *Integration with Bio Orchestrator*.

### Project RN19010: house rules

Project folder: `/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010`
(referred to below as `<project>`; always use the canonical `Projects` spelling, never a `projects` symlink).
Git repo: `<project>/scripts/AHR/` (GitHub `https://github.com/decusInLabore/AHR`, branch `main`, pushed over SSH).
Repo copy of this skill: `<project>/scripts/AHR/claude_skills/RN19010-project-conventions/` (canonical; edit there,
commit, push). All other skill modules live beside it in `<project>/scripts/AHR/claude_skills/`.

**Stand-alone repo.** Nothing in this repo may require a look-up in another project. The modules were copied on
2026-12-12 from an earlier BABS bulk RNA-seq project and adapted: operational paths and ids point at RN19010; the
`examples/` files of the generic modules are an **anonymised worked example** from that earlier project (project id
`EXAMPLE`, a knockout x treatment design) and illustrate file formats only - never read them as RN19010 data. A
reference to any other project is a defect to fix (neutralise it), not a path to follow. Every module ships its own
templates, palettes and lock files.

Two checks before every commit (run from `scripts/AHR/`):
`grep -rniE "$(python3 -c 'import json;print(json.load(open("config/local_connection.json"))["leak_check_pattern"])')" claude_skills/ design/ scripts_slurm/ analysis/`
(the pattern lives in the git-ignored `config/local_connection.json`, so the identifiers it lists are never published; expected hits: none - examples hold this project's own public GSE140292 material; sections
titled *Worked example (anonymised earlier project ...)*), and
`grep -rnoE '/(nemo|camp|flask)/[A-Za-z0-9_./-]+' claude_skills/ | sort -u` - every absolute path must be inside
`<project>` or institute infrastructure (apptainer image, BABS reference genomes, shiny/web server, home
filesystem, generic bind roots), never another project or user area.

#### Cluster-first rule (added 2026-12-12 at the analyst's request)

**Submit as much work as possible to the Crick HPC as Slurm jobs** (`general-hpc-connection-skill`; submission over
SSH to `<login node>`, account `u_babs`, `sbatch` / `squeue` only on the login node). The Claude
Science machine is used for planning, light look-ups (a file header, a KB-sized GEO/ENA metadata query), writing
configs, skill files and design tables, and git. Everything that runs a tool over data - FASTQ downloads, nf-core,
DESeq2, enrichment, coverage, notebook execution, Quarto renders, slide exports, website builds - is a Slurm job
whose script is committed under `scripts/AHR/scripts_slurm/`. If in doubt, it is a Slurm job. A data step on the
Claude machine needs the analyst's explicit confirmation in the conversation, recorded in the report.

#### Project specifics (added 2026-12-12)

- **Publication**: Obata Y, Castaño Á, Boeing S, ..., Pachnis V. *Neuronal programming by microbiota regulates
  intestinal physiology.* Nature 578, 284-289 (2020). doi:10.1038/s41586-020-1975-8, PMID 32025031. The bulk
  nuclear RNA-seq (nRNA-seq) of this project is the 3MC experiment of that paper (main Fig. 2 / Extended Data).
- **Data**: GEO **GSE140292** (SubSeries of GSE140293; BioProject PRJNA589101; SRA SRP229632), 16 libraries,
  Illumina HiSeq 4000, **single-end 76 bp**, Ovation RNA-Seq System V2 (NuGen) libraries from nuclear RNA.
  Sequencing facility run **RN19010**, ASF sample ids `OBA267A1` .. `OBA267A16`.
  **The public FASTQs are downsampled to exactly 25,000,000 reads per library** (the full-depth files were not
  submitted). Decided 2026-12-12: this project uses the public GEO/ENA FASTQs (stand-alone, reproducible); state the
  downsampling in the methods.
- **Biology**: mice (C57BL/6, SPF) were injected intravenously with AAV9-CaMKII-eGFP-KASH; 5 weeks later colonic
  muscularis externa / myenteric plexus was collected, nuclei were sorted into eGFP-KASH+ (neuronal) and
  eGFP-KASH- (non-neuronal) fractions. Treatment: AhR agonist 3MC i.p. versus corn oil vehicle.
- **No Ahr knockout RNA-seq exists** for this study: the AhrEN-KO mice (AAV9-CaMKII-Cre in Ahr fl/fl) of the paper
  were characterised by imaging, RNAscope and motility, not sequenced. The project folder name ("wt_vs_ahr_ko")
  is historical. The knockout-efficiency module therefore does not apply; its place is taken by
  `bulkRNAseq-coverageplot-pathway-activation` (AhR target induction + eGFP-KASH reporter reads as sort purity).
- **Design** (approved by the analyst 2026-12-12): `f_CellType` (`Neuron`, `nonNeuron`) x `f_Treatment`
  (`AhR agonist`, `Control`), n = 4 per group, balanced.
- **Reference**: Ensembl GRCm39 release 116 (`data/reference/ensembl_116/`), see open decision 4.
- **Contrasts** (the `1_` group is the numerator; positive log2FC = higher in the `1_` group):

  | column | numerator `1_` | reference `2_` | n | question |
  |---|---|---|---|---|
  | `comp_1` | `1_Neuron_AhrAgo` | `2_Neuron_Ctrl` | 4 / 4 | AhR agonist response in neurons (primary) |
  | `comp_2` | `1_nonNeuron_AhrAgo` | `2_nonNeuron_Ctrl` | 4 / 4 | AhR agonist response in non-neuronal cells |
  | `comp_3` | `1_Neuron_Ctrl` | `2_nonNeuron_Ctrl` | 4 / 4 | neuronal identity at baseline (sort control) |
  | `comp_4` | `1_Neuron_AhrAgo` | `2_nonNeuron_AhrAgo` | 4 / 4 | neuronal identity under agonist |

  LRT models: `LRT_CellType`, `LRT_Treatment` (`~ condition` vs `~1`).
- **Naming**: `sampleID` = ASF id (`OBA267A13`), `sample.id` / `sample.name` = biological name as on GEO
  (`Neuron_AhrAgo_1`), used in every figure and table; `original.sample.name` (`AhR_agonist_neuron_1`), `GSM` and
  `Run` (SRR) kept for provenance. Groups written as in the factors (`Neuron`, `nonNeuron`, `AhR agonist`,
  `Control`); short forms (`AhrAgo`, `Ctrl`) only inside group and contrast labels.
- **Colours**: one colour sheet, `scripts/AHR/design/sample.name.and.group.colors.csv`
  (`sample_group, sampleName, groupColor, sampleColor`); every figure takes its colours from it.
- **Objects and outputs** (always the latest state under a fixed name):

  | content | path |
  |---|---|
  | GEO/ENA FASTQ + manifest | `data/fastq/<sample.name>.fastq.gz`, `data/fastq/GSE140292.download_manifest.tsv` (skill `bulkRNAseq-prep-GEO-download`) |
  | GEO review table | `scripts/AHR/design/GSE140292.geo_design_review.tsv` (skill `bulkRNAseq-prep-create-design-file-from-GEO`) |
  | design + model table + metadata | `scripts/AHR/design/design.table.txt`, `model.table.txt`, `RN19010.metadata.json` |
  | nf-core samplesheet / params | `scripts/AHR/design/RN19010.nfcore_samplesheet.csv`, `RN19010.nfcore_params.yaml` |
  | nf-core results | `workdir/nfcore_rnaseq/rnaseq-results/` |
  | raw counts / TPM (design order) | `data/rsem.count.txt`, `data/dfTPM.txt` |
  | per-contrast DE tables | `workdir/<book>/dge/RN19010.<comp_n>.dge.tsv` |
  | report books | `scripts/AHR/analysis/<nn>_<book>/`, rendered to `html_local/` |
  | Slurm job scripts | `scripts/AHR/scripts_slurm/` (logs not committed) |

- **Significance**: padj < 0.05 (Benjamini-Hochberg), **no log2FC threshold** in tables, gene lists or figures
  (open decision 5, analyst 2026-12-12).
- **Figures**: never styled by hand; `general-figure-and-sample-styles-skill`. DE shown as MA plot first, volcano
  second - every volcano plot is accompanied by its MA plot, shown before it, wherever it appears (book,
  result review, slides); never a volcano alone; the PCA loadings scatterplot shows all genes, the
  central low-loading genes included, all as the same plain dot (one layer, no restyling of the centre); repeated figure types go into a drop-down.
- **Enrichment and GSEA legends** always carry the interactive MA and volcano link of their comparison
  (`ma_volcano_links()`), MA first, besides the category-view link (analyst 2026-12-12).
- **The model table is the contract for the statistics** (`design/model.table.txt`; overrides only through the
  answers file).
- **Git**: notebooks only through nbstripout; code and small records only (no FASTQ, BAM, sif, rds in the repo).

#### Delivery rule - analyst 2026-12-12 (mandatory, part of "website done")
- A **result-summary PowerPoint** (`bulkRNAseq-powerpoint-presentation`, `presentations/RN19010.result.summary.pptx`)
  summarises the key results of the rendered books, including the literature-context chapter.
- The deck is **published on the bioLOGIC project** (`bulkRNAseq-publish-powerpoint-presentation-on-biologic`):
  slideshow JPEGs next to `html/`, pptx + pdf in `report_presentations/`, and a **download link in the Report
  text** of the bioLOGIC site (`STEP=report_presentation`).
- The **Excel result table** `RN19010.result.table.xlsx` is offered **for download in the Report text** of the
  bioLOGIC site (`STEP=report_result_table`, section `data-section="result-table"`), in addition to the book.
- The site has a **GitHub button**: `GitHub_Repo.html` in the web folder, a minimal redirect to
  https://github.com/decusInLabore/AHR in the form of the house example
  <site>/mdata/<id>/html/GitHub_Repo.html of an earlier published project, shown as the last tab.
- The website step is not complete until the live Report text shows both download sections, the GitHub button
  opens the repository, and all these links return HTTP 200.

#### Public repository and public website hygiene - analyst 2026-12-12 (mandatory)
- **No institute or machine details in the repository.** DB host, port and user, the password-file path, the NEMO
  login node and username, and image source paths live in the git-ignored `config/local_connection.json`; scripts
  overlay them at run time (`config/local_connection.R`: `rn_overlay_connection()`, `rn_db_password()`). The repo
  carries only `config/local_connection.example.json` with placeholders.
- **No other project's material.** Skill-module examples hold this project's own public GSE140292 files, never
  copies from the template or any other project - check text AND images (reference figures can carry real data).
- **Before every push**: scan current files and the full history for secrets, institute details and the
  identifiers in `leak_check_pattern` of the local config; look at every committed image.
- **Public website**: when `public_access` is true the Data access chapter prints no login, password, host or port
  (placeholders + "issued on request"); after every deploy, check the live pages anonymously for credentials.

#### Open decisions - confirm with the analyst before the matching step runs

1. ~~Data source~~ - answered 2026-12-12: public FASTQs from GEO/ENA (25 M reads per library).
2. ~~Design and contrasts~~ - answered 2026-12-12: as tabulated above.
3. ~~Knockout module~~ - answered 2026-12-12: replaced by AhR pathway activation + eGFP-KASH sort purity.
4. ~~Genome and annotation~~ - answered 2026-12-12: a recent reference, not the publication's (paper GRCm38 release
   86; GEO processing text GRCm38 release 89). Ensembl **GRCm39, release 116** (current release on 2026-12-12; gene set
   2025-11). No BABS prebuilt index exists for 116 (only release 105), so the FASTA + GTF are downloaded into
   `data/reference/ensembl_116/` by a Slurm job (CHECKSUMS verified) and nf-core builds the STAR + RSEM index once
   (`save_reference: true`).
5. ~~Significance thresholds~~ - answered 2026-12-12: **padj < 0.05 only, no log2FC cut-off anywhere** - not in the
   DE tables, not in the significant gene lists (enrichment, project gene sets, counts of DE genes), and not for
   highlighting in MA / volcano plots or heatmaps. Shrunken log2FC is used for ranking only. This overrides the
   house default of `general-figure-and-sample-styles-skill` (|log2FC| > 1 highlight): pass a zero fold-change
   cut-off to every `volcano_ma()` call, draw no fold-change threshold lines, and say so in the figure legends.
6. ~~bioLOGIC viewer~~ - answered 2026-12-12: yes, a **public** bioLOGIC viewer and website (`public_access: true`).
   Looked up and confirmed 2026-12-12: data schema `vpl_data`, lab categories `vp_lab_categories`, operational
   project 9 (CRK0005), users stefan.boeing + yuuki.obata WRITE, Vassilis.Pachnis + pachnis_lab_internal READ.
7. ~~Report front page~~ - answered 2026-12-12: composed from GEO GSE140292 and Obata et al. 2020 (title, description,
   main question, short description, tissue / collection / library details) in `design/RN19010.answers.json`.
8. ~~AhR target list~~ - answered 2026-12-12 by a literature survey, `design/RN19010.ahr_target_survey.md`: core
   (scored) Cyp1a1, Cyp1b1, Ahrr, Tiparp, Cyp1a2 if expressed; AhR-Nrf2 battery (reported) Nqo1, Ugt1a6a, Gsta1;
   neuron context (reported, circular) Kcnj12.
10. **GSEA highlight links** - the analyst asked for the category's genes to be highlighted in the interactive MA /
   volcano links. The scatterplot page is behind SSO and returns the same HTML for any parameter, so the
   highlight parameter name could not be verified by script. `biologic.viewer.category_highlight_param` stays
   empty (plain verified links) until it is confirmed in a logged-in browser; then set it and re-render 10/11.
9. **Colour palette** - provisional (Crick palette, one base colour per group), confirm when the first figures exist.

All answers go into `design/RN19010.analysis.settings.json` (skill `bulkRNAseq-main-define-analysis-settings`).

## Workflow

### Start of every conversation

1. Load this skill, then the modules under *Integration with Bio Orchestrator*.
2. **Plan before running anything beyond a single look-up**: inputs, steps, parameters, outputs and locations,
   and the Slurm resources / expected run time of every job.
3. **Confirm the plan with the analyst before executing it**; stop and re-confirm if it changes materially.
4. Execute data steps as Slurm jobs (cluster-first rule); poll from the sandbox; read logs from the shared filesystem.

### Analysis sections

1. Each analysis is a numbered book folder under `scripts/AHR/analysis/` with a matching `workdir/<book>/`.
2. Every section reads the design table; nothing hard-codes sample names, groups or contrasts.
3. Outputs under `workdir/<book>/`; the parameters actually used are recorded in the report.
4. Results the analyst acts on are written as files and linked with a numbered legend.

## Algorithm / Methodology

- Standard bulk RNA-seq route: nf-core/rnaseq (STAR + RSEM, single-end, strandedness from the pipeline),
  gene-level counts, filtering of unexpressed genes, DESeq2 with the model from the design file, shrunken log2
  fold changes for ranking, BH-adjusted p-values.
- Never re-derive the model from sample names; report every requested contrast, including empty ones.
- Nuclear RNA: expect a high intronic read fraction; do not treat it as a QC failure.
- The non-neuronal fraction is heterogeneous (glia, smooth muscle, immune, fibroblasts); `comp_3` / `comp_4` act
  as positive controls for the sort (neuronal markers such as Elavl4, Snap25, Ret, Phox2b up in `Neuron`).

## Example Queries

- "Plan the differential expression analysis for project RN19010."
- "Which contrasts are defined in this project?"
- "Download the GSE140292 FASTQs."
- "Where do the DE tables go?"

## Example Output

```text
Plan: inputs = data/fastq/*.fastq.gz (GSE140292, 16 x SE76, 25 M reads); steps = nf-core/rnaseq star_rsem ->
      DESeq2 ~ condition per comp_1..comp_4 + LRT_CellType, LRT_Treatment; outputs = workdir/<book>/dge/*.tsv;
      HPC = Slurm head job, u_babs / ncpu, ~3 h.
Confirmed by analyst: yes/no
```

## Output Structure

```text
<project>/
  data/            fastq/ (GEO download), metadata/, rsem.count.txt, dfTPM.txt
  scripts/AHR/     git repo (no large files): analysis/, design/, scripts_slurm/, claude_skills/
  workdir/         per-book working outputs, nfcore_rnaseq/
  html_local/      rendered reports
  envs/            container / venv / renv records
```

## Dependencies

python (`pandas`, `numpy`, `matplotlib`, `pyyaml`), R with DESeq2, the Crick HPC (Slurm over SSH). Helper:
`scripts/design_txt_to_yaml.py`; templates in `templates/`; examples in `examples/` (RN19010 design yaml and
sample sheet).

## Gotchas

You will want to start straight away. Do not: plan, confirm, then submit Slurm jobs.

You will want to run "small" data steps on the Claude machine. Do not: downloads, notebook runs and renders are
Slurm jobs too.

You will want to call this a knockout project because of the folder name. It is an AhR agonist experiment; no
knockout samples exist.

The GEO FASTQs carry 25,000,000 reads each because they were downsampled before submission; numbers will not match
the publication's full-depth analysis exactly. Say so in the methods.

The repository folder (`scripts/AHR`) is not named after the project id (`RN19010`). The template scripts assumed
`scripts/<project_id>/`; they now read the repo folder from `RN_REPO` (R) / `REPO` (shell), defaulting to the
project id. **Export `RN_REPO=AHR` / `REPO=AHR` in every job of this project** - this is required, not a safety
net: only `analysis/01_main_analysis/_common.R` falls back to `AHR`; every other script (the DESeq2 driver, the
coverage scripts, `run_biologic_website.sh` and the other shell templates) falls back to the project id `RN19010`
and would look for a non-existent `scripts/RN19010/`. All `scripts_slurm/*_RN19010.sh` jobs written so far set it.

`sample.id` (biological name) and `sampleID` (ASF id) are easy to swap; check one row by hand.

## Safety

### Checklist (every analysis section)

- [ ] Plan written and confirmed by the analyst before the work started.
- [ ] Every data step ran as a Slurm job; job scripts committed under `scripts_slurm/`.
- [ ] Factors, LRT models and contrasts taken from the design file, not from sample names.
- [ ] Significance = padj < 0.05 only; no log2FC cut-off in any table, gene list or figure.
- [ ] Sample naming and colour sheet used in every figure and table.
- [ ] Outputs under the fixed paths; parameters recorded in the report; numbers read back from saved tables.
- [ ] Both stand-alone grep checks pass before the commit.

Nothing in `<project>/data/` is deleted or overwritten in place; new versions get a new name and the analyst is told.

## Agent Boundary

The agent plans, asks the analyst for the open decisions, confirms the plan, then submits Slurm jobs. Analysis code
lives in the book folders and `scripts_slurm/`, not in this skill.

## Integration with Bio Orchestrator

Trigger: load at the start of every conversation in project RN19010, then load the modules below.

### Skill modules to load and respect throughout every analysis

Load all of them at the start (`skill("<name>")`; repo copies under `scripts/AHR/claude_skills/`):

| module | repo path | governs |
|---|---|---|
| `bulkRNAseq-prep-GEO-download` | `claude_skills/bulkRNAseq-prep-GEO-download/` | public FASTQ download for a GEO series: GSE -> GSM -> SRR via GEO + ENA, md5- and read-count-verified fastq.gz under biological names, Slurm array job, manifest |
| `bulkRNAseq-prep-create-design-file-from-GEO` | `claude_skills/bulkRNAseq-prep-create-design-file-from-GEO/` | review table of a GEO series (characteristics -> `f_*` factors, groups, proposed `comp_*` / `LRT_*`, optional legacy id merge), analyst approval, hand-off to `bulkRNAseq-main-create-design-file` |
| `bulkRNAseq-coverageplot-pathway-activation` | `claude_skills/bulkRNAseq-coverageplot-pathway-activation/` | AhR pathway activation per sample (Cyp1a1, Ahrr, Cyp1b1, Tiparp, Nqo1; Ahr itself), coverage tracks, eGFP-KASH reporter reads among unmapped reads as sort purity |
| `bulkRNAseq-main-locate-input-data` | `claude_skills/bulkRNAseq-main-locate-input-data/` | where the primary sequencing data and the nf-core/rnaseq results are, which quantification level is used, and the reference annotation release / samplesheet / pipeline command and versions for the report (load before any chapter that reads counts, FASTQ or QC files) |
| `bulkRNAseq-main-create-design-file` | `claude_skills/bulkRNAseq-main-create-design-file/` | the design table, the DESeq2 model table and the project metadata JSON in `design/`; sample order, sample groups and colours; the count-matrix start (copy, rename LIMS ids to sample names, re-order, save as `data/rsem.count.txt` / `data/dfTPM.txt`) |
| `bulkRNAseq-main-run-nf-core-rnaseq` | `claude_skills/bulkRNAseq-main-run-nf-core-rnaseq/` | running or re-running nf-core/rnaseq on NEMO: reference check, samplesheet in biological sample names, params file, Slurm head job, BAM + TPM outputs |
| `bulkRNAseq-main-define-analysis-settings` | `claude_skills/bulkRNAseq-main-define-analysis-settings/` | the analysis settings record `design/RN19010.analysis.settings.json`: strandedness and read length read from the pipeline, DE engine and model, thresholds, top variable genes, genes of interest, timecourse, viewer and figure labels, bioLOGIC database, methods details |
| `bulkRNAseq-main-deseq2-analysis` | `claude_skills/bulkRNAseq-main-deseq2-analysis/` | differential expression with DESeq2 called directly: per-comparison Wald fits, likelihood-ratio tests, shrunken fold changes, variance stabilisation, PCA and per-gene PC regression, written in the column names the bioLOGIC viewer parses and asserted against that contract before anything is written |
| `bulkRNAseq-main-category-enrichment` | `claude_skills/bulkRNAseq-main-category-enrichment/` | gene category enrichment against the viewer's own category database: the project GMT keyed by cat_id, hypergeometric tests on the significant gene lists, fGSEA on the ranked lists, and the link conventions that make every reported category clickable |
| `bulkRNAseq-main-analysis-report-book` | `claude_skills/bulkRNAseq-main-analysis-report-book/` | the Quarto book and the mirrored Jupyter notebook: chapter set, numbered legends with a download link and an interactive link, continuous figure and table counters, container and kernel setup, Slurm renders and the post-render checks that must pass |
| `bulkRNAseq-main-analysis-contextualization` | `claude_skills/bulkRNAseq-main-analysis-contextualization/` | the literature-context chapter: searches recorded, every claim tied to a publication and quoted verbatim from stored text, access level per reference, DOI retrieval list for what could not be read, plus directions, follow-up analyses and experiments |
| `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps` | `claude_skills/bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps/` | RN19010 only: every heatmap gene set repeated as two completely separate heatmaps, neuronal and non-neuronal, as subchapter 07b |
| `bulkRNAseq-main-result-reasoning` | `claude_skills/bulkRNAseq-main-result-reasoning/` | the closing review chapter, written last and only from numbers already in checked tables |
| `bulkRNAseq-main-build-biologic-website` | `claude_skills/bulkRNAseq-main-build-biologic-website/` | the bioLOGIC website: five tables in the viewer contract (incl. the RSEM count table for the R download), link check before and after upload, project gene sets, settings JSON, experiment / Report / users / permissions rows, read-only R account, web folder with tabs and the `GitHub_Repo.html` button to the repository, undo log |
| `bulkRNAseq-coverageplot-preprocessing` | `claude_skills/bulkRNAseq-coverageplot-preprocessing/` | analysis module `02_coverage_plots`: per-gene coverage, exon-bin and junction counts from the BAMs (strand-specific, DESeq2 size-factor normalised), module renv from the shared cache |
| `bulkRNAseq-coverageplot-plotting` | `claude_skills/bulkRNAseq-coverageplot-plotting/` | coverage figures (group tracks with replicate shading, transcript track, locus / exon views, per-sample tracks) and the `02_coverage_plots` book |
| `bulkRNAseq-coverageplot-knockout-efficiency` | `claude_skills/bulkRNAseq-coverageplot-knockout-efficiency/` | not used in RN19010 (no knockout samples); kept as the template of the pathway-activation module |
| `bulkRNAseq-programs-create-Pathway-TF-Activity-report` | `claude_skills/bulkRNAseq-programs-create-Pathway-TF-Activity-report/` | leader: book `04_pathway_tf_activity`, renv, resource fetch, PROGENy and TF runs on Slurm, render, check, Pathway_TF_Activity tab, Report text |
| `bulkRNAseq-programs-decoupler` | `claude_skills/bulkRNAseq-programs-decoupler/` | decoupleR conventions: contrast Wald stat and gene-centred VST inputs, mlm/ulm, minsize 5, BH per column, padj<0.05 |
| `bulkRNAseq-programs-PROGENy-signaling` | `claude_skills/bulkRNAseq-programs-PROGENy-signaling/` | PROGENy 14 pathways (mlm primary, ulm check), per contrast and per sample, neuronal / non-neuronal subsets |
| `bulkRNAseq-programs-CollecTRI-DoRothEA` | `claude_skills/bulkRNAseq-programs-CollecTRI-DoRothEA/` | CollecTRI ulm primary, DoRothEA A-C check, UniProt->symbol translation via Ensembl xrefs of the same release, TF own expression |
| `bulkRNAseq-run-GEO-bulkRNAseq-study` | `claude_skills/bulkRNAseq-run-GEO-bulkRNAseq-study/` | bracket module: study intake, stage order and gates, per-stage documentation in the repository (`scripts_slurm/stage_commit_RN19010.sh`, `design/RN19010.study_progress.tsv`, `config/leak_check_reviewed.tsv`) |
| `general-create-project-conventions` | `claude_skills/general-create-project-conventions/` | leader: creates `<id>-project-conventions`, wires the general-* modules, local connection config (git-ignored), leak check before every push, public-site hygiene |
| `bulkRNAseq-main-create-Main-Analysis-report` | `claude_skills/bulkRNAseq-main-create-Main-Analysis-report/` | leader: order of the prep / main / website / presentation / finish modules for the Main_Analysis tab, RN19010 runners, order constraints, transfer checklist |
| `bulkRNAseq-coverageplot-create-CoveragePlot-report` | `claude_skills/bulkRNAseq-coverageplot-create-CoveragePlot-report/` | leader: order of the coverage preprocessing, plotting, pathway-activation / knockout-efficiency modules, render, check, Coverage_Plots tab |
| `bulkRNAseq-powerpoint-presentation` | `claude_skills/bulkRNAseq-powerpoint-presentation/` | the result-summary deck from the rendered books only (no new analysis): Crick template, Minto ghost deck approved first, cover from the metadata JSON, nf-metro schematic (SVG), every element editable, figures downsized, every number asserted against its table; `presentations/RN19010.result.summary.pptx` |
| `bulkRNAseq-publish-powerpoint-presentation-on-biologic` | `claude_skills/bulkRNAseq-publish-powerpoint-presentation-on-biologic/` | slide export `presentations/slides/001_slide_1.jpg ...` (Slurm; pinned LibreOffice image in `envs/libreoffice/`, PyMuPDF), `slides/` and `report_presentations/` next to `html/` in the web folder (Slideshow at `/RN19010/about`), Report text section with the downloads (`STEP=report_presentation`) |
| `bulkRNAseq-finish-copy-results-to-output-folder` | `claude_skills/bulkRNAseq-finish-copy-results-to-output-folder/` | final delivery: `html_local/` -> `/nemo/stp/babs/outputs/pachnisv/yuuki.obata/stefan.boeing/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/analysis_report` (variant-spelling check, only missing levels created, 755/644 on the copy only, nothing deleted), lab-side path verified, Report text section (`STEP=report_filesystem`) |
| `general-html-report-style` | `claude_skills/general-html-report-style/` | HTML report design, `.html`/`.htm`, numbered legends with downloads, dynamic tables, JavaScript-free drop-downs, folded code, post-render check |
| `general-setup-folder-structure-and-project-directory` | `claude_skills/general-setup-folder-structure-and-project-directory/` | project folder, `envs/ workdir/ html_local/ data/ scripts/`, no large files in `scripts/` |
| `general-reproducible-analysis-environment` | `claude_skills/general-reproducible-analysis-environment/` | R 4.5 / python 3.10 container, Jupyter + rpy2 notebooks, renv per sub-analysis, venv, Quarto book, `envs/` record, nbstripout |
| `general-hpc-connection-skill` | `claude_skills/general-hpc-connection-skill/` | Slurm jobs on the Crick HPC - **cluster-first rule: every data step is a Slurm job** |
| `general-figure-and-sample-styles-skill` | `claude_skills/general-figure-and-sample-styles-skill/` | figure style, Crick palette, sample shades + colour sheet, heatmaps, volcano + MA |
| `general-nf-metro-dokumentation-skill` | `claude_skills/general-nf-metro-dokumentation-skill/` | process map (first report chapter, rendered last) |

Precedence: explicit instructions from the analyst > this skill > the modules. Where modules disagree, follow
`general-html-report-style` for reports and `general-figure-and-sample-styles-skill` for figures, and say so.

## Maintenance

Review when the design file, the contrast set, the output paths or the module list change, and whenever an open
decision is answered (write the answer here and in the settings record). Staleness signals: a listed module is
renamed or removed; `design.table.txt` gains or loses a `comp_*` column; the FASTQ source changes.

Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
