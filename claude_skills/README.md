# Claude skill modules - project RN19010 (repo AHR)

Skill modules used by Claude Science sessions in project RN19010: stand-alone re-analysis of GEO GSE140292 (bulk
nuclear RNA-seq of colonic myenteric neuronal / non-neuronal nuclei, AhR agonist 3MC vs corn oil; Obata et al.
2020, Nature 578:284). Each folder is a self-contained module with a `SKILL.md` (the rules), a `README.md`
(one-screen summary) and, where useful, `scripts/`, `templates/` and `examples/`.

Load **`RN19010-project-conventions` first in every conversation**; it lists the rest and their precedence.
House rule: **submit as much work as possible to the Crick HPC as Slurm jobs** (`general-hpc-connection-skill`).

| module | load when | governs |
|---|---|---|
| `RN19010-project-conventions` | start of every conversation | house rules: plan first and confirm with the analyst, cluster-first (Slurm), the design table and contrasts, sample naming, fixed output paths, the module list, the open decisions |
| `bulkRNAseq-prep-GEO-download` | when the primary data are public (GEO / SRA / ENA) | GSE -> GSM -> SRR resolution through GEO and ENA, md5- and read-count-verified fastq.gz under biological sample names, Slurm array job, download manifest; sra-tools container fallback |
| `bulkRNAseq-prep-create-design-file-from-GEO` | after the GEO download is planned, before `bulkRNAseq-main-create-design-file` | GEO sample characteristics -> `f_*` factors, groups, proposed `comp_*` / `LRT_*`, optional merge with a legacy design / LIMS-id table; review table shown to the analyst before anything is written |
| `bulkRNAseq-main-locate-input-data` | before any chapter that reads counts, FASTQ or QC files | asks where the primary sequencing data and the nf-core/rnaseq results are and which quantification level is used; records the reference annotation release, samplesheet, launch command and tool versions for the report |
| `bulkRNAseq-main-create-design-file` | after the input data are located, and whenever comparisons, samples or colours change | collects lab, scientist, bioLOGIC project + id, title and description; builds `design/design.table.txt`, `design/model.table.txt` and `design/<id>.metadata.json`; keeps the sample order of the sheet; prepares the count matrix when the analysis starts from counts |
| `bulkRNAseq-main-run-nf-core-rnaseq` | when processed data are missing or the pipeline must be re-run | asks for species and reference, checks the reference is readable, builds the nf-core samplesheet in the biological sample names, writes the params file and submits the Slurm head job (BAMs via `save_align_intermeds`) |
| `bulkRNAseq-main-define-analysis-settings` | once the input data are located and the design file is built, before the first analysis chapter | the analysis settings: library properties read from the pipeline (strandedness, read length), DE engine, model and thresholds, top variable genes, genes of interest, timecourse, viewer and figure labels, bioLOGIC database, and the tissue, collection and manuscript details the methods section needs |
| `bulkRNAseq-main-deseq2-analysis` | after the design file and the analysis settings exist, before the first analysis chapter | differential expression with DESeq2 called directly: per-comparison Wald fits, likelihood-ratio tests, shrunken fold changes, variance stabilisation, PCA and per-gene PC regression, written in the column names the bioLOGIC viewer parses and asserted against that contract before anything is written |
| `bulkRNAseq-main-pca-variance-attribution` | when the PCA chapter is written and the design has more than one factor | regresses each principal component on the design factors twice - independent (every factor in one model, p from dropping it) and dependent-tolerant (each factor alone) - and produces the per-component significance table and the two tile plots; the contrast between the panels is what exposes confounding |
| `bulkRNAseq-main-category-enrichment` | once differential expression results exist | gene category enrichment against the viewer's own category database: the project GMT keyed by cat_id, hypergeometric tests on the significant gene lists, fGSEA on the ranked lists, and the link conventions that make every reported category clickable |
| `bulkRNAseq-main-analysis-report-book` | when the analysis tables exist and the deliverable has to be written or rebuilt | the Quarto book and the mirrored Jupyter notebook: chapter set, numbered legends with a download link and an interactive link, continuous figure and table counters, container and kernel setup, Slurm renders and the post-render checks that must pass |
| `bulkRNAseq-main-result-reasoning` | last, after every other chapter is computed, rendered and checked | the closing review: the results read back against the stated goals, the checks that attack the headline result, the effectors the literature names, the published context, and what would settle each open question |
| `bulkRNAseq-main-build-biologic-website` | after the report is rendered and `check_report.py` PASSED | the bioLOGIC website: tables in the viewer contract (incl. RSEM counts for the R download), the formatted Excel result table of all genes (`<id>.result.table.xlsx`, built before the render, Report section), link checks, gene sets, settings JSON, operational rows, users and permissions, read-only R account, web folder with tabs and a GitHub tab, undo log |
| `bulkRNAseq-coverageplot-preprocessing` | when coverage plots, exon-level or junction-level counts are needed (analysis module `NN_coverage_plots`) | strand-specific, size-factor-normalised fragment coverage per base from the BAMs, exon-bin and splice-junction counts, recovered DESeq2 size factors; the module renv linked from the shared renv cache; Slurm runners |
| `bulkRNAseq-coverageplot-plotting` | after the coverage preprocessing, for figures and the coverage book | IGV-style group tracks with exact replicate-agreement shading, transcript track with reference transcript and exon numbers, locus and intron-compressed exon views, per-sample tracks, highlight bands, per-exon tables; the coverage Quarto book |
| `bulkRNAseq-coverageplot-knockout-efficiency` | optional: only for a conditional allele that removes defined exons | knockout fraction per sample from deleted/retained exon coverage and junctions, reporter (e.g. eGFP) reads among unmapped reads, matched controls, negative-control gene, caveats; an optional chapter set of the coverage book switched on by a `knockout:` block |
| `bulkRNAseq-coverageplot-pathway-activation` | when a treatment activates a known transcriptional pathway and/or a reporter transgene marks a sorted fraction (RN19010: AhR agonist, eGFP-KASH) | per-sample induction of the pathway's canonical targets, receptor expression, coverage tracks of the targets, reporter reads among unmapped reads as sort purity; optional chapter set of the coverage book |
| `bulkRNAseq-programs-create-Pathway-TF-Activity-report` | when pathway and TF activity are wanted, after DESeq2 | leader: book `04_pathway_tf_activity`, renv, resource fetch, PROGENy and TF runs on Slurm, render, check, Pathway_TF_Activity tab, Report text |
| `bulkRNAseq-programs-decoupler` | with any decoupleR activity analysis | decoupleR conventions: contrast Wald stat and gene-centred VST inputs, mlm/ulm, minsize 5, BH per column, padj<0.05 |
| `bulkRNAseq-programs-PROGENy-signaling` | pathway activity chapter | PROGENy 14 pathways (mlm primary, ulm check), per contrast and per sample, neuronal / non-neuronal subsets |
| `bulkRNAseq-programs-CollecTRI-DoRothEA` | TF activity chapter | CollecTRI ulm primary, DoRothEA A-C check, UniProt->symbol translation via Ensembl xrefs of the same release, TF own expression |
| `bulkRNAseq-run-GEO-bulkRNAseq-study` | a whole GEO study, start to finish, or its transfer to a new GEO dataset | bracket above the leaders: intake of the study record (GEO ids, project folder / id, repository, release, design, optional stages), stages S0-S10 (set-up, GEO download, nf-core, main, coverage, pathway / TF, optional website, deck, delivery), Slurm only, ledger + leak check + commit + push after every stage |
| `general-create-project-conventions` | when a new project starts, before any analysis | leader: creates `<id>-project-conventions`, wires the general-* modules, local connection config (git-ignored), leak check before every push, public-site hygiene |
| `bulkRNAseq-main-create-Main-Analysis-report` | when the main analysis report is built end to end | leader: order of the prep / main / website / presentation / finish modules for the Main_Analysis tab, RN19010 runners, order constraints, transfer checklist |
| `bulkRNAseq-coverageplot-create-CoveragePlot-report` | when the coverage book is built end to end | leader: order of the coverage preprocessing, plotting, pathway-activation / knockout-efficiency modules, render, check, Coverage_Plots tab |
| `bulkRNAseq-powerpoint-presentation` | when a result-summary presentation is wanted, after the books are rendered and checked | editable deck in the Crick template from existing results only: Minto ghost deck first, metadata cover, nf-metro schematic, downsized figures, number checks, editability audit |
| `bulkRNAseq-publish-powerpoint-presentation-on-biologic` | after the deck is approved and the website is live | JPEG per slide (`001_slide_1.jpg ...`) via a Slurm job, `slides/` + `report_presentations/` next to `html/` on the web folder (Slideshow), Report text section with the downloads |
| `bulkRNAseq-finish-copy-results-to-output-folder` | last: final delivery to the lab | `html_local/` -> lab outputs folder as `analysis_report/` (variant-spelling check, inherited ACLs kept, 755/644 on the copy), lab-side path verified, Report text section with that path |
| `general-setup-folder-structure-and-project-directory` | project set-up, deciding where a file belongs | project folder layout (`envs/ workdir/ html_local/ data/ scripts/`), no large files in `scripts/` |
| `general-reproducible-analysis-environment` | before running code | container, venv, renv, Jupyter + rpy2 notebooks, Quarto book, `envs/` record |
| `general-hpc-connection-skill` | anything that runs a tool over data | Slurm jobs on the Crick HPC |
| `general-figure-and-sample-styles-skill` | every figure | Crick palette, colour sheet, heatmaps, volcano and MA plots |
| `general-html-report-style` | every report | Quarto books, numbered legends with downloads, dynamic tables, post-render check |
| `general-nf-metro-dokumentation-skill` | process map chapter | metro-style process map (first chapter, rendered last) |

## Conventions for these modules

- The canonical copy of every module is the one in this repo (`decusInLabore/AHR`); edit here, commit, push.
- The repo is self-contained: no module may require a look-up in another project. The modules were copied on
  2026-12-12 from an earlier BABS bulk RNA-seq project and adapted: operational paths and ids point at RN19010,
  and the `examples/` files of the generic modules are an anonymised worked example from that project (id
  `EXAMPLE`, a knockout x treatment design) that illustrates file formats only. A reference to any other project
  is a defect to fix - neutralise it (placeholder, or the thing it illustrates) so the `general-` modules stay as
  general as possible. Every module ships its own copy of templates and palettes. Check before every commit with
  `grep -rniE "$(python3 -c 'import json;print(json.load(open("config/local_connection.json"))["leak_check_pattern"])')" claude_skills/`
  (only the pattern lines and the anonymised examples should hit) and
  `grep -rnoE '/(nemo|camp|flask)/[A-Za-z0-9_./-]+' claude_skills/ | sort -u` (every absolute path inside this
  project or institute infrastructure).
- Project-specific facts belong in `RN19010-project-conventions` or in the design files, not in a `general-` module.
- `bulkRNAseq-prep-GEO-download` and `bulkRNAseq-prep-create-design-file-from-GEO` are written to be reusable in
  any project: they carry no RN19010 value except in their worked-example section.
