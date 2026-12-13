---
name: bulkRNAseq-coverageplot-create-CoveragePlot-report
description: "Orchestration guide for the read-coverage report of a bulk RNA-seq project: how bulkRNAseq-coverageplot-preprocessing, bulkRNAseq-coverageplot-plotting and either bulkRNAseq-coverageplot-pathway-activation (treatment / agonist projects, used in RN19010) or bulkRNAseq-coverageplot-knockout-efficiency (conditional-knockout projects) combine with the house modules into the Quarto book analysis/<NN>_coverage_plots/ - gene list and library block, module renv, per-gene coverage from the BAMs, pathway or knockout tables, chapter set, two-pass Slurm render, post-render check, bioLOGIC tab and Report text (STEP=report_modules), live check and delivery. Gives the RN19010 runner of every step, the order constraints, the library-type rules and a transfer checklist. No analysis code of its own."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [bulk-rna-seq, coverage, igv, bam, exon, splice-junction, pathway-activation, knockout-efficiency, report, orchestration, transfer]
  dependencies: {python: ">=3.10", packages: []}
  openclaw:
    requires: {bins: [sbatch]}
    always: false
    os: [linux]
    trigger_keywords: [coverage report, coverage book, Coverage_Plots, coverage plots, transfer coverage module, IGV-style figures, pathway activation, sort purity, knockout efficiency]
---

# Building the coverage-plot report

You are **bulkRNAseq-coverageplot-create-CoveragePlot-report**. You do not compute anything yourself. You say which
module does what, in which order, which runner submits it and what must exist before the next step starts. Load the
component modules named in each step and follow their rules; where this file and a component disagree, the component
wins and this file is the defect to fix.

## Trigger

- "Add coverage plots for genes X, Y", "rebuild the coverage book", "transfer the coverage book to project Z".
- Exon-, junction- or read-level questions that gene-level counts cannot answer (alternative exons, a floxed exon,
  marker read-through, reporter / transgene reads).
- "Score pathway activation per sample" or "estimate knockout efficiency" as part of the coverage book.

Do NOT fire for the main DESeq2 book (`bulkRNAseq-main-create-Main-Analysis-report`) or for project set-up
(`general-create-project-conventions`).

## Why This Exists

The coverage book is built from two core modules, one of two alternative add-on modules, six house modules and
about eight Slurm runners. Each module documents its own step; none shows the whole chain, the order constraints,
which add-on applies to which design, or the list of values that change when the book moves to another dataset.
This file does.

## Component modules

All paths relative to `scripts/<repo>/claude_skills/` (RN19010: `scripts/AHR/claude_skills/`).

| role | module |
|---|---|
| per-gene coverage, exon-bin and junction counts, size factors, `coverage_settings.yaml`, module renv | `bulkRNAseq-coverageplot-preprocessing` |
| figure functions (group tracks with replicate shading, transcript track, locus / exon / per-sample views), book pages, render template | `bulkRNAseq-coverageplot-plotting` |
| add-on A (treatment / agonist designs; **used in RN19010**): pathway target induction per sample, reporter / transgene reads among unmapped reads as sort purity | `bulkRNAseq-coverageplot-pathway-activation` |
| add-on B (conditional-knockout designs; **not used in RN19010**, no knockout libraries exist): knockout fraction of a floxed allele, transgene reads | `bulkRNAseq-coverageplot-knockout-efficiency` |
| book layout, numbered legends, two-pass render, numbering registry | `bulkRNAseq-main-analysis-report-book` |
| house style, `style/check_report.py` | `general-html-report-style` |
| sample colours, figure style | `general-figure-and-sample-styles-skill` |
| container image, renv per book, shared renv cache | `general-reproducible-analysis-environment` |
| Slurm submission (cluster first) | `general-hpc-connection-skill` |
| web folder tab, Report text paragraph, pre- and live link checks | `bulkRNAseq-main-build-biologic-website` |
| delivery of `html_local/` to the outputs folder | `bulkRNAseq-finish-copy-results-to-output-folder` |
| house rules, leak check before every push | `<id>-project-conventions` (RN19010: `RN19010-project-conventions`) |

Choose add-on A or B from the design, not from the project folder name (the RN19010 folder name mentions a
knockout; the data are an agonist experiment). A project can use neither.

## Prerequisites (must exist before step 1)

From the main analysis (`bulkRNAseq-main-create-Main-Analysis-report`):

1. nf-core/rnaseq BAMs kept (`save_align_intermeds`); RN19010:
   `workdir/nfcore_rnaseq/rnaseq-results/star_rsem/<sample.id>.markdup.sorted.bam`. For reporter / transgene reads
   the unmapped reads must have been kept too.
2. The GTF of the run (same annotation release as the counts; RN19010: Ensembl GRCm39 release 116 in
   `data/reference/ensembl_116/`).
3. The library record in `design/<id>.analysis.settings.json` (paired / single, strandedness from the nf-core
   strand check, read length).
4. DESeq2 normalisation from the main analysis (RN19010: raw counts `data/rsem.count.txt` + normalised counts
   `workdir/01_main_analysis/normalised_counts.tsv`, from which the size factors are recovered); otherwise the
   preprocessing estimates them itself and says so.
5. `design/design.table.txt`, the colour sheet `design/sample.name.and.group.colors.csv`, and the main book's
   style files to copy (`_common.R`, `report_helpers.R`, `figure_style.R`, `<id>.report.style.css`,
   `<id>.theme.scss`, logos).
6. For add-on A: the target gene list (RN19010: `design/RN19010.ahr_target_survey.md`, core targets scored, battery
   and context genes reported) and, for sort purity, the reporter sequence (RN19010:
   `analysis/02_coverage_plots/reference/eGFP_U55762_CDS.fa`).

## Workflow (all compute as Slurm jobs; cluster first, no sandbox fallback)

Runners live in `scripts/<repo>/scripts_slurm/`; RN19010 names end in `_RN19010`. Each was generated from the
template named in the module (`templates/*.sh`). Every job exports `RN_REPO` / `REPO` (RN19010: `AHR`) because the
repository folder is not named after the project id.

| # | step | module | runner (scripts_slurm/) | leaves behind |
|---|---|---|---|---|
| 1 | gene list (symbol, role, one-line cited note per gene), `library:`, `filters:`, `normalisation:` blocks in `analysis/<NN>_coverage_plots/coverage_settings.yaml`; **confirm the gene list with the analyst** | preprocessing | - (edit) | `coverage_settings.yaml` |
| 2 | module renv restored from the book's own `renv.lock`, packages symlinked from the shared renv cache | preprocessing, reproducible-environment | `setup_renv_coverage_RN19010.sh` | `<book>/renv/library/R-4.5/...` |
| 3 | copy the module scripts into `<book>/R/`: `coverage_functions.R`, `run_coverage_preprocessing.R` (preprocessing), `coverage_plotting.R` (plotting), `count_transgene_reads.R`, `pathway_activation.R` (add-on A) | preprocessing, plotting, pathway-activation | - (copy) | `<book>/R/` |
| 4 | per-gene coverage, exon bins, junctions, read / fragment counts, size factors (optional gene arguments re-run single genes) | preprocessing | `run_coverage_preprocessing_RN19010.sh [GENE ...]` | `workdir/<book>/coverage/` (rds, `*_counts.tsv`, `size_factors.tsv`, `run_info.json`) |
| 5 | read back the count and size-factor tables before plotting (all samples present, factors match the main analysis) | preprocessing | - (read) | - |
| 6A | add-on A: reporter reads among unmapped reads (`STEP=reporter`), then pathway activation per sample (`STEP=pathway`); default `STEP=all` | pathway-activation | `run_pathway_activation_RN19010.sh` | pathway and reporter tables in `workdir/<book>/` |
| 6B | add-on B (knockout projects only): `knockout:` block, transgene reads, knockout estimate | knockout-efficiency | generate `run_transgene_reads_<id>.sh` from the module template | knockout tables |
| 7 | book pages: main page (`Coverage_Plots.qmd`), gene chapters, add-on chapter (A: `templates/NN_pathway_activation.qmd.template`), all-gene survey; `_quarto.yml` chapter list; style files from the main book | plotting, report-book, add-on | - (edit) | qmd files |
| 8 | render: two passes (pass 1 records figure / table counts in `report_numbering.json`, pass 2 numbers continuously; `PASSES=1` skips pass 2); restores the colour sheet with `git checkout` at the end | plotting, report-book | `render_coverage_book_RN19010.sh` (`RENDER_ARGS`, `PASSES`) | `html_local/<book>/` |
| 9 | post-render check - must PASS | html-report-style | no project runner yet: submit `general-html-report-style/style/check_report.py` through `general-hpc-connection-skill` (`scripts/submit.sh`) | `workdir/<book>/check_report.json` |
| 10 | pre-upload link check of the book against the built viewer tables | build-biologic-website | `biologic_precheck_RN19010.sh` | `workdir/02_biologic_website/precheck_<book>.json` |
| 11 | publish as a bioLOGIC tab (`web_deploy.py`; tab name = main qmd name, listed in `biologic.website.tabs`) | build-biologic-website | `biologic_deploy_RN19010.sh` with `BOOKS=<book>` | tab in the web folder, `web_deploy.json` |
| 12 | Report text paragraph for the tab (intro from `biologic.website.modules[]`: `tab`, `title`, `intro_html`) - **only after the analyst approves the DB write** (`ask_user`) | build-biologic-website | `run_biologic_website_RN19010.sh` with `STEP=report_modules` | Report section, undo-log entry in `operational_db_changes.json` |
| 13 | live link check of every deployed book plus the deliverable URLs | build-biologic-website | `biologic_live_check_RN19010.sh` | `live_check_<book>.json` |
| 14 | delivery (dry run first) | copy-results | no project runner yet: submit `bulkRNAseq-finish-copy-results-to-output-folder/scripts/copy_results_to_output.py` as a Slurm job | `analysis_report/`, manifest |
| 15 | leak check, commit and push (lead agent only) | project conventions | - | commit |

Order constraints: 1 confirmed before 4; 2 before 4 and 6A; 3 before 4; 4 and 5 before 6A / 6B and 8; 6A before 8
when the book has the add-on chapter; 8 before 9; 9 PASS before 10 and 11; 11 before 12 and 13; 12 needs explicit
analyst approval; 13 before 14; 15 last. Never run two renders of the same book at once (shared
`report_numbering.json` and `_freeze/`). One `singularity exec` per container call; no Quarto outside the image.

## Book layout (RN19010 worked example)

| page | content |
|---|---|
| `Coverage_Plots.qmd` (main page, bioLOGIC tab `Coverage_Plots.html`) | what the module adds, library type and counting unit, how to read the figures |
| `01_gene_coverage.qmd` | group tracks for the receptor, its targets and the cell-type markers of the sort |
| `02_ahr_pathway_activation.qmd` | add-on A chapter: target induction score per sample, reporter reads as sort purity |
| `03_gene_coverage_survey.qmd` | all genes of `coverage_settings.yaml`, one drop-down entry each |

Gene grouping into chapters is project-specific; the generic pattern is one chapter per gene or gene group, an
optional add-on chapter, and the optional all-gene survey page (`bulkRNAseq-coverageplot-plotting`).

## Library type

The preprocessing module defaults to paired-end, strand-specific libraries (unit = fragment, strand filter).
RN19010 (GSE140292) is **single-end 76 bp and unstranded** (Ovation RNA-Seq V2; nf-core strand check about
43 / 57 sense / antisense): unit = aligned read, `strand_mode: 0` (both strands kept), no proper-pair filter,
secondary / supplementary / QC-fail reads excluded, duplicates marked but kept (as in the gene-level counts). These
choices sit in `library:` and `filters:` of `coverage_settings.yaml` and must be stated in the figure legends and on
the methods part of the main page. Read strandedness from the nf-core strand check, never from the kit name.
Nuclear RNA gives high intronic coverage; that is expected, not a QC failure.

## Transfer checklist (another analysis)

Change, and only change, these values:

1. Project id, repository folder (`RN_REPO` / `REPO`), book number `<NN>`, runner suffix `_<id>`.
2. BAM folder and suffix, GTF path and annotation release.
3. `library:` block (paired / single, strandedness, read length) and `filters:`.
4. Gene list, roles, cited notes, chapter grouping, reference transcripts and any `cov_focus()` windows.
5. Size-factor source (`normalisation:` block).
6. Add-on: A (pathway targets, reporter sequence) for treatment designs, B (`knockout:` block) for a conditional
   allele, or none. Drop the chapter of the add-on you do not use.
7. bioLOGIC tab name, `biologic.website.tabs`, the `modules[]` intro text, web folder, outputs folder; edit the book
   loops of the deploy / pre-check / live-check runners if the set of books changes.
8. Interpretive text: none of the RN19010 findings transfer (e.g. which library has raised reporter reads). Rewrite
   the main page, chapter commentary and `intro_html` from the new tables.

Keep unchanged: padj < 0.05 only when DE results are quoted (no fold-change or score cut-offs), shared y axis for
group tracks, sample colours from the colour sheet, cluster-first rendering, the two-pass numbering.

## Gotchas

- Gene-level (RSEM) and coverage numbers differ (multi-mappers, introns, unit = read vs fragment); compare shapes
  and ratios, not absolute values.
- Inflated Ensembl gene spans hide the exons: use `cov_focus()`.
- Group tracks share the y axis; free axes only in the per-sample view.
- Rendering can rewrite the quoting of `design/sample.name.and.group.colors.csv`; the RN19010 coverage render runs
  `git checkout` on it at the end. If that fails (WARN in the log), restore it before committing.
- `run_pathway_activation_RN19010.sh` with the default `STEP=all` re-counts reporter reads (slow, 96 GB); use
  `STEP=pathway` after a target-list change.
- The deploy runner defaults to `BOOKS="01_main_analysis 02_coverage_plots"`; the pre-check and live-check runners
  loop over a fixed book list - add a new book there or it is never checked.
- Delivery copies all of `html_local/` and renames the previous delivery to `outdated_analysis_report_<date>`;
  nothing is deleted - tell the analyst it doubles the space.
- Keep gene names and transcript ids in `coverage_settings.yaml` and the chapters, never in the function files.

## Safety

- No credentials or DB connection details in the book, settings excerpts or runners; DB access goes through
  `config/local_connection.R` (`rn_overlay_connection()`, `rn_db_password()`) reading the git-ignored
  `config/local_connection.json`.
- Step 12 writes to the bioLOGIC database: ask the analyst first (`ask_user`), log the change in the undo log.
- On a public experiment (`public_access: true`) the live pages must not show any login, password, host or port;
  step 13 is also the anonymous credential check.

## Agent Boundary

Orchestration only. Counting, plotting, scoring and knockout rules live in the component modules; house rules live
in the project conventions. The lead agent commits and pushes.

## Maintenance

Update when a component module, a runner, the add-on choice or the chapter pattern changes, and when a missing
project runner (steps 9, 14) is added. Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick
Institute.
