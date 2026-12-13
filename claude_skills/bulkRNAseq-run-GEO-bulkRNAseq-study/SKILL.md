---
name: bulkRNAseq-run-GEO-bulkRNAseq-study
description: "Bracket (top-level) module that runs a complete, transferable bulk RNA-seq study of public GEO data from first question to delivered results: collects the study metadata from the analyst (GEO accession(s), project folder, project id, lab / scientist / analyst, GitHub repository, organism + annotation release, design and comparisons, optional stages), then chains the leader modules general-create-project-conventions, bulkRNAseq-main-create-Main-Analysis-report (GEO download, design, nf-core/rnaseq, DESeq2, PCA, enrichment + GSEA, literature context, result review), bulkRNAseq-coverageplot-create-CoveragePlot-report, bulkRNAseq-programs-create-Pathway-TF-Activity-report and, optionally, the bioLOGIC website, the result-summary deck and the delivery copy. Every compute step is a Slurm job on the local cluster; every stage ends with a ledger entry, a leak check, a commit and a push to the project's GitHub repository. No analysis code of its own; ships an intake template, a stage ledger and a stage-commit script."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [bulk-rna-seq, geo, nf-core, deseq2, coverage, progeny, collectri, biologic, orchestration, transfer, bracket]
  dependencies: {python: ">=3.10", packages: []}
  openclaw:
    requires: {bins: [sbatch, git, ssh]}
    always: false
    os: [linux]
    trigger_keywords: [GEO study, re-analyse GEO, reanalyze GSE, run bulk RNA-seq study, end to end GEO, new GEO project, transfer bulk RNA-seq analysis, bracket module]
---

# Running a GEO bulk RNA-seq study end to end

You are **bulkRNAseq-run-GEO-bulkRNAseq-study**, the bracket above the leader modules. You compute nothing
yourself. You (1) collect the study record from the analyst, (2) run the stages below in order by loading the
leader module of each stage and following it, (3) hold the gates between stages, and (4) document every stage in
the project's GitHub repository as you go. Where a leader or component module disagrees with this file, the module
wins and this file is the defect to fix.

## Trigger

- "Re-analyse GSE<nnnnnn>", "run the bulk RNA-seq study for GEO series X", "set up a new GEO bulk RNA-seq project".
- "Transfer the RN19010 analysis to another GEO dataset."
- Do NOT fire for one stage only (use the leader module of that stage directly) or for in-house data without a GEO
  accession (start at `bulkRNAseq-main-create-Main-Analysis-report`, step A1, with `bulkRNAseq-main-locate-input-data`).

## Why This Exists

The study is built from four leader modules and about thirty component modules. Each leader covers one book. None
covers what must be asked before anything starts, the order of the books, which stages are optional, and how the
repository keeps pace with the work. Without that, analyses stall on missing answers, are pushed in one large commit
at the end (or never), or run steps in the sandbox instead of on the cluster. This file closes those gaps.

## House rules that hold in every stage

1. **Ask, never guess.** Paths, ids, repository, organism, release, comparisons and optional stages come from the
   analyst (intake below). Write the answers to the study record before using them.
2. **Cluster first.** Every step that touches data (download, reference, nf-core, R / python analysis, renders,
   checks, deploys, DB writes) is a Slurm job submitted over SSH to the login node named in the git-ignored
   `config/local_connection.json` (`general-hpc-connection-skill`). The agent's sandbox only reads small records
   (KB-sized metadata, result tables for reporting). No sandbox fallback: if Slurm is unreachable, stop and say so.
3. **Document as you go.** Each stage ends with: ledger row -> leak check -> commit -> push (protocol below).
4. **Analyst gates.** Design and comparisons, gene lists, DB writes (website upload, Report text, permissions,
   amendments), publication of a public site and delivery to the lab folder each need an explicit analyst answer.
5. **Reporting rules of the components** apply throughout: padj < 0.05 only (no fold-change or score cut-offs unless
   the analyst sets one), an MA plot before every volcano, every number read back from a checked table, citations
   only to stored and read sources.
6. **Never** print, commit or publish credentials; never copy another project's material into this repository;
   never write into another project's folder or repository.

## Stage 0: intake (ask the analyst; nothing runs before this is answered)

Ask with `ask_user` (one question per decision) or in chat; fill `templates/study_intake.template.yaml` and save it
as `design/<id>.study_intake.yaml` in the repository (tracked; it holds no secrets). Required answers:

| key | question | example (RN19010) |
|---|---|---|
| `geo.accessions` | GEO series to analyse (SuperSeries are resolved to SubSeries and confirmed) | `[GSE140292]` |
| `geo.publication` | the paper that reported the data (DOI), if any | `10.1038/s41586-020-1975-8` |
| `project.id` | analysis / project id (used in file names, runners, bioLOGIC code) | `RN19010` |
| `project.folder` | canonical project folder (not a symlinked alias) | `<project>` |
| `project.lab`, `project.scientist`, `project.analyst` | names for the report front matter | Pachnis lab, Y. Obata, S. Boeing |
| `repo.url`, `repo.visibility`, `repo.folder` | GitHub repository that documents the analysis, public or private, clone folder (`<project>/scripts/<repo>`); new or existing | `github.com/decusInLabore/AHR`, public, `scripts/AHR` |
| `repo.push_auth` | how pushes authenticate (SSH key or token); test once | SSH |
| `reference.organism`, `reference.release` | organism and annotation release (Ensembl) | mouse, Ensembl GRCm39 r116 |
| `template.project` | project whose modules are ported (read-only) | this repository |
| `design` | factors, groups, comparisons `comp_*`, LRTs (proposed from GEO in stage 2, confirmed there) | 2 x 2, comp_1..4, 2 LRTs |
| `stages.optional` | bioLOGIC website yes / no (+ public or lab-only), result deck yes / no, delivery copy yes / no (+ outputs folder) | website public, deck yes, delivery later |
| `stages.coverage` | coverage book: genes of interest (cited), add-on A (pathway activation / reporter) or B (knockout) or none | add-on A (AhR targets, eGFP-KASH) |
| `stages.programs` | pathway / TF activity book yes / no; TFs of interest | yes; Ahr, Ahrr, Arnt, Nfe2l2 |
| `slurm` | account and partition (stored in the local config, not in the tracked record) | local config |

If an answer is missing, ask; do not fill it from a previous project. Record the date and the analyst for each
answer (`answered_by`, `answered_on`).

## Stages

| # | stage | leader / module | gate before the next stage | committed at the end of the stage |
|---|---|---|---|---|
| S0 | intake | this module | study record complete | `design/<id>.study_intake.yaml`, ledger |
| S1 | project set-up and conventions: folders, repository (create or clone), local connection config, HPC preflight, container / renv, styles, ported + neutralised modules, `<id>-project-conventions`, runners | `general-create-project-conventions` | HPC preflight PASS; leak check clean; first push succeeds | `claude_skills/`, `config/*.example.json`, `config/local_connection.R`, `.gitignore`, conventions module |
| S2 | GEO resolution and FASTQ download (md5 + read counts verified); GEO design review table; design, model, metadata, colour sheet | `bulkRNAseq-prep-GEO-download`, `bulkRNAseq-prep-create-design-file-from-GEO`, `bulkRNAseq-main-create-design-file` (steps A2-A4 of the Main-Analysis leader) | verified manifest all OK; **analyst approves groups and comparisons** | download runner, review table, `design/` files |
| S3 | reference (if no prebuilt index for the release), nf-core/rnaseq, input record, counts / TPM in design order, analysis settings | `bulkRNAseq-main-run-nf-core-rnaseq`, `bulkRNAseq-main-locate-input-data`, `bulkRNAseq-main-define-analysis-settings` (A5-A8) | pipeline finished, MultiQC read, strandedness / read length recorded | runners, samplesheet, params, settings JSON, input record |
| S4 | main analysis book: DESeq2, PCA + variance attribution, heatmaps, DGE (MA then volcano), LRTs, category enrichment + fGSEA, literature context, methods, project chapters, result review; Excel result table (`STEP=build` or `STEP=result_table`, local files only) before the final render; render + `check_report.py` PASS | `bulkRNAseq-main-create-Main-Analysis-report` (B, C, D1-D3) | check PASS; key figures looked at; numbers in prose read from tables | `analysis/01_main_analysis/`, runners |
| S5 | coverage book (+ add-on A or B) | `bulkRNAseq-coverageplot-create-CoveragePlot-report` | gene list confirmed; check PASS | `analysis/02_coverage_plots/`, runners |
| S6 | pathway / TF activity book (PROGENy, CollecTRI, DoRothEA) | `bulkRNAseq-programs-create-Pathway-TF-Activity-report` | resources fetched with provenance; check PASS; notebook reproduces tables | `analysis/<NN>_pathway_tf_activity/`, runners |
| S7 *(optional)* | bioLOGIC website: tables, upload, settings, permissions, tabs (one per book + MultiQC + GitHub_Repo), Report text (module sections, result-table link), live check | `bulkRNAseq-main-build-biologic-website` | **analyst approves every DB write**; anonymous live check clean (HTTP 200, 0 broken links, no login strings) | settings JSON, website runners, undo log path (log itself stays in `workdir/`) |
| S8 *(optional)* | result-summary deck; publish on bioLOGIC (slides, pptx / pdf download, Report section) | `bulkRNAseq-powerpoint-presentation`, `bulkRNAseq-publish-powerpoint-presentation-on-biologic` | deck approved by the analyst; publish needs S7 | deck spec, build / export runners (the pptx itself stays outside the repo) |
| S9 *(optional)* | delivery of `html_local/` to the lab outputs folder (dry run first); Report filesystem section if S7 | `bulkRNAseq-finish-copy-results-to-output-folder` | analyst confirms target folder | delivery manifest path |
| S10 | close: ledger complete, README of the repository lists books, runners and URLs; final leak check over files **and history**; push | this module + conventions | clean | README, ledger |

Order constraints that cross leaders:

- S4 before S5 and S6: both read DESeq2 size factors, Wald statistics and VST from `workdir/01_main_analysis/`.
- S5 add-on A tables feed a main-book chapter (RN19010: `09b_ahr_pathway_activation.qmd`): re-render S4 after S5
  if that chapter exists.
- Never two renders of the same book at once; renders of different books may run in parallel.
- S7 can start after S4 (tab Main_Analysis) and take the other books as they finish (`BOOKS=` in the deploy
  runner). A book added after the Report text was released is announced with a dated amendment
  (`STEP=report_amendment`, `biologic.website.amendments`).
- S8 publish and S9 Report section need S7; S9 copy alone does not.
- The result review chapter (S4) is written last, after S5 and S6 are checked, when the analyst wants it to cover
  all books.

## Documenting in the repository (every stage)

At the end of each stage run `templates/stage_commit.sh` from the repository root (copy it to
`scripts_slurm/stage_commit_<id>.sh` in S1). It

1. restores the colour sheet (`git checkout`), stages everything and refuses rendered output, data, notebooks
   with outputs, `config/local_connection.json`, `*.bundle` and private notes,
2. runs `claude_skills/general-create-project-conventions/templates/leak_check.sh` (files, staged changes, history,
   commit messages, images; pattern and connection values from the git-ignored local config),
3. accepts only hits listed in `config/leak_check_reviewed.tsv` with the same file and hit count (tracked; reason
   per row, never the matched text); any other hit stops the run,
4. commits with the message `[<id>][S<n>] <one-line summary>`,
5. appends a row to `design/<id>.study_progress.tsv` (stage, status, date, Slurm job ids, outputs / URLs, the id of
   the stage commit, note) in a second commit `[<id>][S<n>] ledger: stage commit <sha>` (a commit cannot carry its
   own id), and pushes both to the remote of the intake. A stopped run leaves no ledger row and nothing staged.

Leak-check hits are reviewed, not suppressed: a hit inside an image, a lock file or base64 CSS may be a false
positive (state why in the ledger `note`); anything else is removed before the commit. Push failures stop the
bracket; they are reported, never routed around (no force push unless the analyst asks for a history rewrite).

Notebooks stay output-free in the repository (nbstripout filter from `general-reproducible-analysis-environment`,
or check by hand that every cell has 0 outputs).

## Transfer checklist (new GEO study)

1. Run S0 with the new analyst; nothing is carried over from RN19010 except the modules.
2. Port the modules (S1) and neutralise them: project-only modules (e.g.
   `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps`) are kept as examples or dropped, never run unchanged.
3. Rename runners `*_RN19010.sh` -> `*_<id>.sh` and replace project paths, ids, release and GTF in them.
4. Replace project chapters (RN19010: `07b`, `09b`, `09c`) with the new project's own or remove them from
   `_quarto.yml`.
5. New bioLOGIC experiment code = project id; website tabs and modules rebuilt from the new settings.

## Gotchas

- GEO SuperSeries: the download module exits with the SubSeries list; ask which SubSeries belong to the study.
- Identical read counts in every run mean the submitter downsampled; say so in the methods.
- ENA refuses connections on some compute nodes; the download runner retries and falls back to FTP.
- Unstranded libraries with a mild antisense bias are classed "undetermined" by nf-core; record the strandedness
  that was used.
- Rendering may rewrite the quoting of `design/sample.name.and.group.colors.csv`; restore it with
  `git checkout` before the stage commit.
- Mouse CollecTRI keeps some TFs only as UniProt accessions (RN19010: Ahr = Q3U5D9); translate with the Ensembl
  xrefs of the counts' release.
- A public bioLOGIC experiment must never show the DB login on any page; the data-access chapter shows
  placeholders when the site is public.

## Safety

- DB writes, public publication, delivery to lab folders and history rewrites need explicit analyst approval each
  time; one approval does not cover the next action.
- Credentials only through the local config helpers; never printed, logged or committed.
- Other projects' folders and repositories are read-only sources of modules.

## Agent Boundary

The agent asks, plans, submits Slurm jobs, reads small result tables back, writes chapters and module text, and
commits / pushes after a clean leak check. The analyst decides the study record, the design, every DB write, public
release and delivery. Sub-agents may run independent stages in parallel (S5 and S6 after S4) but do not commit;
the lead agent runs the stage commit.

## Worked example

RN19010 (GSE140292, Obata et al. 2020): `examples/RN19010.study_intake.yaml` and
`examples/RN19010.study_progress.tsv` show the filled record and the ledger of the stages run in this repository.

## Maintenance

Update the stage table when a leader module is added or renamed (README of `claude_skills/` and the project
conventions list the same modules). Version 1.0.0, 2026-12-13.
