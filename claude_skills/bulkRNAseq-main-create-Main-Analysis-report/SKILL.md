---
name: bulkRNAseq-main-create-Main-Analysis-report
description: "Orchestration guide for the main analysis report of a bulk RNA-seq project, from raw data to a published and delivered Quarto book: how the bulkRNAseq-prep-* (GEO download, design from GEO), bulkRNAseq-main-* (input record, design file, nf-core/rnaseq, analysis settings, DESeq2, PCA variance attribution, category enrichment, report book, methods, literature contextualization, result reasoning, bioLOGIC website, project-only custom chapters), bulkRNAseq-powerpoint-presentation / bulkRNAseq-publish-powerpoint-presentation-on-biologic and bulkRNAseq-finish-copy-results-to-output-folder modules chain into analysis/01_main_analysis/. Gives the RN19010 runner of every step, the chapter-to-module map, the order constraints (website STEP=build before the final render, one render at a time, MA before volcano, padj only), the analyst decisions to collect, and a transfer checklist. No analysis code of its own."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [bulk-rna-seq, deseq2, report, quarto, biologic, powerpoint, orchestration, transfer]
  dependencies: {python: ">=3.10", packages: []}
  openclaw:
    requires: {bins: [sbatch]}
    always: false
    os: [linux]
    trigger_keywords: [main analysis report, Main_Analysis, main book, end to end bulk RNA-seq, transfer main analysis, rebuild report, which module builds chapter]
---

# Building the main analysis report

You are **bulkRNAseq-main-create-Main-Analysis-report**. You do not compute anything yourself. You say which module
does what, in which order, which runner submits it, what must exist before the next step, and which decisions the
analyst makes. Load the component modules and follow their rules; where they disagree with this file, they win and
this file is the defect to fix.

## Trigger

- "Run the bulk RNA-seq analysis end to end", "rebuild the main book", "transfer this analysis to project X".
- "Which module builds chapter N?", "what has to run before the website / the deck / the delivery?"

Do NOT fire for the coverage book (`bulkRNAseq-coverageplot-create-CoveragePlot-report`), the pathway / TF activity
book (`bulkRNAseq-programs-create-Pathway-TF-Activity-report`, where present) or project set-up
(`general-create-project-conventions`).

## Why This Exists

The main report chains about twenty modules and some twenty-five Slurm runners. Each module documents its own step.
None shows the whole chain, the order constraints (several are easy to get wrong: the Excel workbook must exist
before the final render; the result review is written last; a DB write needs approval), or the values that change
when the analysis moves to another dataset. This file does.

## Component modules

All under `scripts/<repo>/claude_skills/` (RN19010: `scripts/AHR/claude_skills/`).

| phase | module | governs |
|---|---|---|
| set-up | `<id>-project-conventions` (RN19010: `RN19010-project-conventions`) | house rules, design summary, open decisions; load first |
| set-up | `general-*` modules | folder, HPC, environment, styles, process map - see `general-create-project-conventions` |
| prep | `bulkRNAseq-prep-GEO-download` | public FASTQ: GSE -> GSM -> SRR, md5- and read-count-verified, manifest |
| prep | `bulkRNAseq-prep-create-design-file-from-GEO` | GEO review table, proposed factors / contrasts, analyst approval |
| main | `bulkRNAseq-main-locate-input-data` | input record, nf-core provenance, quantification level |
| main | `bulkRNAseq-main-create-design-file` | design table, model table, metadata JSON, colour sheet, count / TPM matrices in design order |
| main | `bulkRNAseq-main-run-nf-core-rnaseq` | reference preflight, samplesheet, params, Slurm head job, BAM + counts |
| main | `bulkRNAseq-main-define-analysis-settings` | `design/<id>.analysis.settings.json` |
| main | `bulkRNAseq-main-deseq2-analysis` | Wald per `comp_*`, LRTs, shrinkage, VST, PCA, viewer column contract |
| main | `bulkRNAseq-main-pca-variance-attribution` | per-PC variance attribution to modelled and recorded factors |
| main | `bulkRNAseq-main-category-enrichment` | project GMT keyed by cat_id, hypergeometric + fGSEA, clickable categories |
| main | `bulkRNAseq-main-analysis-report-book` | Quarto book, numbered legends, two-pass render, post-render checks |
| main | `bulkRNAseq-main-methods-summary` | `13_methods.qmd` |
| main | `bulkRNAseq-main-analysis-contextualization` | literature chapter: every claim tied to a stored, quoted publication |
| main | `bulkRNAseq-main-result-reasoning` | closing review chapter, written last, numbers from checked tables only |
| main | `bulkRNAseq-main-build-biologic-website` | viewer tables, Excel result table, upload, web folder tabs, Report text, link checks, undo log |
| main, project-only | `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps` | worked example of a custom chapter: every heatmap gene set again as two separate heatmaps, neuronal and non-neuronal (`07b`) |
| deck | `bulkRNAseq-powerpoint-presentation` | result-summary deck from the rendered books only |
| deck | `bulkRNAseq-publish-powerpoint-presentation-on-biologic` | slide export, slideshow, pptx / pdf download in the Report text |
| finish | `bulkRNAseq-finish-copy-results-to-output-folder` | delivery of `html_local/` to the outputs folder, Report filesystem section |
| style | `general-html-report-style`, `general-figure-and-sample-styles-skill` | page and figure house style, `check_report.py` |

Custom chapters are named `bulkRNAseq-main-custom-chapter-<id>-<topic>`; they belong to one project and are dropped
(or replaced by the new project's own) when transferring.

## Analyst decisions to collect first (ask; never assume)

1. Data source: public GEO series (which SubSeries) or in-house FASTQ / nf-core results.
2. Factors, contrasts (`comp_*`, numerator `1_` / reference `2_`), LRT models, factors recorded but not modelled.
3. Reference genome and annotation release; nf-core/rnaseq version.
4. Sample colours; report title; lab, scientist, analyst; publication to cite.
5. Significance: house rule **padj < 0.05 only** - no log2FC cut-off in tables, gene lists or figure highlighting,
   no threshold lines (RN19010 confirmed). Record any deviation the analyst asks for.
6. Genes of interest, pathway target lists; category collections for enrichment.
7. Project-only chapters (RN19010: separate neuronal / non-neuronal heatmaps).
8. bioLOGIC: website yes / no, database, viewer, access (`public_access`), users; GitHub button target.
9. Outputs folder for delivery.

All answers go into `design/<id>.analysis.settings.json` and the project conventions.

## Workflow

All compute runs as Slurm jobs (`general-hpc-connection-skill`, cluster first); the sandbox only edits, looks up
KB-sized metadata and submits / polls. Runner names are the RN19010 ones (`scripts/AHR/scripts_slurm/*_RN19010.sh`);
for a new project replace `_RN19010` by `_<id>` and regenerate them from the module templates. Every job exports
`RN_REPO` / `REPO` (RN19010: `AHR`).

### A. Data and design

| # | step | module | runner (scripts_slurm/) | leaves behind |
|---|---|---|---|---|
| A1 | project folder (`envs/ workdir/ html_local/ data/ scripts/`), repository | `general-setup-folder-structure-and-project-directory` | - | folders |
| A2 | GEO / ENA FASTQ download, md5 + read-count verification (public data only) | `bulkRNAseq-prep-GEO-download` | `run_geo_download_GSE140292.sh` (submits the module's array job) | `data/fastq/<sample.name>.fastq.gz`, `data/fastq/<GSE>.download_manifest.tsv` |
| A3 | GEO review table, proposed factors / contrasts - **show to the analyst for approval** | `bulkRNAseq-prep-create-design-file-from-GEO` | - (`geo_design_review.py`, KB-sized metadata) | `design/<GSE>.geo_design_review.tsv` |
| A4 | design table, model table, metadata JSON, colour sheet | `bulkRNAseq-main-create-design-file` | - (`create_design_files.py`) | `design/design.table.txt`, `model.table.txt`, `<id>.metadata.json`, `sample.name.and.group.colors.csv` |
| A5 | reference download (when no prebuilt index exists for the chosen release) | `bulkRNAseq-main-run-nf-core-rnaseq` | `download_reference_ensembl116_RN19010.sh` | `data/reference/ensembl_116/` + provenance |
| A6 | nf-core/rnaseq: preflight, samplesheet in sample names, params, head job; keep BAMs and unmapped reads | `bulkRNAseq-main-run-nf-core-rnaseq` | `run_nfcore_rnaseq_RN19010.sh` (module `preflight_nfcore.sh` first) | `workdir/nfcore_rnaseq/rnaseq-results/` |
| A7 | input record, nf-core provenance, counts and TPM in design order | `bulkRNAseq-main-locate-input-data`, `bulkRNAseq-main-create-design-file` (`prepare_count_matrix.py`) | `record_inputs_RN19010.sh` | `data/rsem.count.txt`, `data/dfTPM.txt`, input record |
| A8 | analysis settings (strandedness and read length from the pipeline, thresholds, genes of interest, viewer labels, bioLOGIC block) | `bulkRNAseq-main-define-analysis-settings` | `build_settings_RN19010.sh` | `design/<id>.analysis.settings.json` |

### B. Analysis

| # | step | module | runner | leaves behind |
|---|---|---|---|---|
| B1 | book renv from its own `renv.lock`, symlinked from the shared renv cache | `general-reproducible-analysis-environment` | `setup_renv_main_RN19010.sh` | `<book>/renv/library/R-4.5/...` |
| B2 | DESeq2: Wald per `comp_*`, LRTs, shrunken log2FC (ranking only), VST, PCA, viewer contract assertion | `bulkRNAseq-main-deseq2-analysis` | `run_deseq2_RN19010.sh` (driver `deseq2_analysis_RN19010.R`) | `workdir/01_main_analysis/` (`dge/<id>.comp_N.dge.tsv`, `vst.tsv`, `normalised_counts.tsv`, `pca_*.tsv`, `<id>.gene.table.tsv`) |
| B3 | PCA variance attribution | `bulkRNAseq-main-pca-variance-attribution` | no own runner: the book copy `analysis/01_main_analysis/pca_variance_attribution.R` runs inside the render of `06_pca.qmd` | `workdir/01_main_analysis/pca_variance_attribution.tsv` |
| B4 | read-only bioLOGIC look-ups (category DB, schema) | `bulkRNAseq-main-category-enrichment`, build-biologic-website | `run_biologic_lookup_RN19010.sh`, `run_biologic_schema_check_RN19010.sh` | look-up logs |
| B5 | project GMT keyed by cat_id | `bulkRNAseq-main-category-enrichment` | `run_build_gmt_RN19010.sh` (driver `build_project_gmt_RN19010.R`) | `workdir/01_main_analysis/categories/` |
| B6 | hypergeometric on padj < 0.05 gene lists + fGSEA on ranked lists | `bulkRNAseq-main-category-enrichment` | `run_enrichment_RN19010.sh` (driver `enrichment_RN19010.R`) | `enrichment/`, `gsea/` |
| B7 | pathway activation tables read by chapter 09b (project add-on from the coverage book) | `bulkRNAseq-coverageplot-pathway-activation` | `run_pathway_activation_RN19010.sh` | `workdir/02_coverage_plots/` tables |
| B8 | literature searches, stored full texts, reference table, citation check | `bulkRNAseq-main-analysis-contextualization` | no own runner; its scripts (`build_reference_table.py`, `check_citations.py`) run as Slurm jobs via `general-hpc-connection-skill` | `workdir/01_main_analysis/contextualization/` |

### C. Book (`analysis/01_main_analysis/`, rendered to `html_local/01_main_analysis/`)

| page | module(s) |
|---|---|
| `Main_Analysis.qmd` (main page, bioLOGIC tab) | `bulkRNAseq-main-analysis-report-book`, `general-html-report-style` (front matter from `design/<id>.answers.json`, cited paper) |
| `01_analysis_guide.qmd`, `02_data_access.qmd` | report-book templates; data access without any login on a public site |
| `03_design_and_model.qmd` | `bulkRNAseq-main-create-design-file` |
| `04_alignment_qc.qmd` | `bulkRNAseq-main-locate-input-data` (nf-core / MultiQC) |
| `05_sample_characterization.qmd` | report-book, `general-figure-and-sample-styles-skill` |
| `06_pca.qmd` | `bulkRNAseq-main-deseq2-analysis`, `bulkRNAseq-main-pca-variance-attribution` (loadings scatter: all genes as one plain dot layer) |
| `07_heatmaps.qmd` | report-book, figure styles |
| `07b_custom_heatmaps_by_celltype.qmd` | `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps` (**project-only**; label "non-neuronal", never "glia") |
| `08_dge.qmd`, `09_lrt.qmd` | `bulkRNAseq-main-deseq2-analysis` (MA plot before every volcano; no fold-change lines) |
| `09b_ahr_pathway_activation.qmd` | project chapter fed by `bulkRNAseq-coverageplot-pathway-activation` (B7) |
| `09c_literature_context.qmd` | `bulkRNAseq-main-analysis-contextualization` |
| `10_enrichment_hypergeometric.qmd`, `11_gsea.qmd` | `bulkRNAseq-main-category-enrichment` (legends carry MA-then-volcano links and the category link) |
| `12_project_summary.qmd` | report-book |
| `13_methods.qmd` | `bulkRNAseq-main-methods-summary` |
| `14_result_review.qmd` | `bulkRNAseq-main-result-reasoning` - written last; in RN19010 it is kept out of the `_quarto.yml` render list until it is written |
| process-map chapter (optional, first, rendered last) | `general-nf-metro-dokumentation-skill` - not yet part of the RN19010 book |

Render: `render_book_RN19010.sh` (two passes: pass 1 records counts in `report_numbering.json`, pass 2 numbers
continuously; `PASSES=1`, `RENDER_ARGS`). Check: `general-html-report-style/style/check_report.py` as a Slurm job
(no project runner yet) - must PASS.

### D. Publication and delivery

| # | step | module | runner | leaves behind |
|---|---|---|---|---|
| D1 | viewer tables + Excel result table | build-biologic-website | `run_biologic_website_RN19010.sh` `STEP=build` (`STEP=result_table` rebuilds only the workbook) | `workdir/02_biologic_website/`, `workdir/01_main_analysis/<id>.result.table.xlsx` |
| D2 | final book render + check (now the book can link the workbook) | report-book | `render_book_RN19010.sh` | `html_local/01_main_analysis/` |
| D3 | pre-upload link check of every book | build-biologic-website | `biologic_precheck_RN19010.sh` | `precheck_<book>.json` |
| D4 | upload tables, gene sets, settings, experiment / Report / users / permission rows, read-only R account - **DB write: `ask_user` approval first**, undo log | build-biologic-website | `run_biologic_website_RN19010.sh` `STEP=upload` (`STEP=replace TABLES=...` for later table swaps) | DB rows, `operational_db_changes.json` |
| D5 | web folder: tabs (`biologic.website.tabs`: Main_Analysis, further books, MultiQC, `GitHub_Repo.html` last) | build-biologic-website | `biologic_deploy_RN19010.sh` (`BOOKS="01_main_analysis ..."`) | web folder, `web_deploy.json` |
| D6 | result deck from the rendered books only (Minto ghost deck approved first; every number asserted against its table) | `bulkRNAseq-powerpoint-presentation` | `build_presentation_RN19010.sh` (spec `analysis/03_presentation/<id>.presentation_spec.yaml`) | `presentations/<id>.result.summary.pptx` |
| D7 | slide export (preview, then publish) | `bulkRNAseq-publish-powerpoint-presentation-on-biologic` | `export_slides_preview_RN19010.sh` (`MODE=preview` / `MODE=publish`) | `presentations/slides/`, pdf |
| D8 | presentation copy to the web folder + Report text sections `report_modules`, `report_result_table`, `report_presentation`, then `verify_r` - **DB write: approval first** | publish-powerpoint, build-biologic-website | `biologic_report_sections_RN19010.sh` (or single `STEP=` calls of `run_biologic_website_RN19010.sh`) | Report sections, undo-log entries |
| D9 | live link check: books, workbook, deck, slides, Report and About pages, GitHub button target; anonymous credential check on a public site | build-biologic-website | `biologic_live_check_RN19010.sh` | `live_check_<book>.json` |
| D10 | delivery to the outputs folder (dry run first), Report filesystem section (`STEP=report_filesystem`, approval first; the RN19010 website driver has no `report_filesystem` branch yet - add it from the finish module before use) | `bulkRNAseq-finish-copy-results-to-output-folder` | no project runner yet: `copy_results_to_output.py` as a Slurm job | `analysis_report/`, manifest |
| D11 | leak check, commit, push (lead agent only) | project conventions | - | commit |

Further books (coverage, pathway / TF activity) follow their own orchestration modules and reuse D3, D5, D8 (with
`STEP=report_modules`), D9 and D10.

## Order constraints

A3 approved before A4; A4 before A6; A6 before A7 / A8; A8 before B2; B2 before B3-B6 and every chapter; B7 before
the render of `09b`; B8 before `09c`; `14_result_review` after every other analysis chapter is final;
**D1 before the final render** (D2) so the Excel workbook exists and the book can link it; D2 check PASS before D3;
D3 before D4 / D5; D6 only after all books are final; D7 before D8; D9 after every deploy; D10 last before the
commit. **Never run two renders of the same book at once** (shared numbering registry and `_freeze/`). Every DB write
(D4, D8, D10 Report section, coverage `report_modules`) needs explicit analyst approval via `ask_user`.

## House rules carried by every step

- padj < 0.05 only; no log2FC or score cut-off anywhere; shrunken log2FC only for ranking.
- Every volcano plot is accompanied by its MA plot, shown **before** it (book, review, slides, links).
- Gene-level and PCA-loadings scatter plots show all points as one plain layer.
- Figures and colours only through `general-figure-and-sample-styles-skill` and the colour sheet.
- Numbers in text, review and deck are read back from saved tables, never re-typed.

## Transfer checklist (another analysis)

1. Project id, repository folder (`RN_REPO` / `REPO`), project folder, runner suffix, web folder, outputs folder.
2. Data source (A2 / A3 only for public data; rename the GEO runner after the series) and the design: factors,
   contrasts, LRTs, unmodelled factors.
3. Reference and annotation release (A5 only without a prebuilt index); nf-core version and params.
4. Colours, title, authors, cited publication, front-page answers.
5. Thresholds (keep padj-only unless the analyst decides otherwise), genes of interest, category collections.
6. Project-only chapters: drop `07b` / `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps` and the AhR chapter
   `09b` unless the new design has an equivalent; write the new project's own custom chapter module.
7. bioLOGIC project, database, viewer, access, users, tabs, module intros, GitHub button target.
8. Interpretive text: none of the RN19010 conclusions transfer. Rewrite summary, review, literature chapter, deck
   and Report intros from the new tables.
9. Missing runners (book check, delivery, contextualization jobs): generate them from the module templates so every
   compute step has a committed Slurm script.

## Gotchas

- Use the canonical project path (`.../Projects/...`), not a symlinked variant; symlinks break inside the container.
- Never reuse results of an earlier analysis of the same data; recompute.
- `render_book_RN19010.sh` does not restore the colour sheet: run `git checkout -- design/sample.name.and.group.colors.csv`
  after every main render (the coverage render does it itself).
- A fresh render (`_freeze/` removed) re-executes every chapter; budget the Slurm time accordingly.
- Most RN19010 shell runners fall back to the project id as repo folder; without `REPO=AHR` / `RN_REPO=AHR` they
  look for a non-existent `scripts/RN19010/`.
- Delivery copies all of `html_local/` and renames the previous delivery to `outdated_analysis_report_<date>`.
- On a public site the data-access chapter prints placeholders ("issued on request"), never a login, host or port.

## Safety

- No credentials or connection details in books, settings excerpts, runners or slides; DB code sources
  `config/local_connection.R` (`rn_overlay_connection()`, `rn_db_password()`) reading the git-ignored
  `config/local_connection.json`.
- Every bioLOGIC DB write: `ask_user` approval first, undo log written, read-back verified.
- Nothing in `data/` is overwritten in place.

## Agent Boundary

Orchestration only; method rules live in the component modules, house rules in the project conventions. The lead
agent commits and pushes.

## Maintenance

Update when a module, runner or chapter is added, renamed or removed, or when a missing project runner or driver
branch is created.
Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
