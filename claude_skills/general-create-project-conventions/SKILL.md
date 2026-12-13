---
name: general-create-project-conventions
description: "Orchestration guide for setting up a new BABS analysis project with the general-* modules and writing its own project-conventions skill (<id>-project-conventions): folder structure, HPC connection (cluster first), container / renv / Jupyter + nbstripout, figure and sample-colour style, HTML report style, nf-metro process map, porting and neutralising the skill modules into the project repository, the local connection config (git-ignored config/local_connection.json, tracked example JSON, config/local_connection.R helpers), the leak check before every push (pattern from the local config; files, history and images), public bioLOGIC experiments that never show DB logins, no other project's material in examples, RN_REPO / REPO export, and the house-rule set a conventions skill must state. Use when starting a project or transferring an analysis to a new repository. No analysis code of its own; ships a leak-check template."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: project setup
  tags: [project-conventions, setup, reproducibility, house-style, leak-check, public-repository, orchestration, transfer]
  dependencies: {python: ">=3.10", packages: []}
  openclaw:
    requires: {bins: [sbatch, git]}
    always: false
    os: [linux]
    trigger_keywords: [new project, project conventions, set up project, port skills, house rules, transfer analysis, local connection config, leak check, public repository]
---

# Setting up a project and writing its conventions skill

You are **general-create-project-conventions**. You chain the `general-*` modules into a project set-up and produce
the project's own `<id>-project-conventions` skill. The component modules own their rules; this file owns the order,
the repository-hygiene rules and the house-rule checklist. Where a component disagrees with this file, the component
wins and this file is the defect to fix.

## Trigger

- A new analysis project starts, or an existing analysis is transferred to a new dataset or repository.
- The conventions skill of a project has to be written or brought up to date.
- "Set up the local connection config", "run the leak check", "can this repo / site be public?"

Do NOT fire for an analysis step itself: those are the three `*-create-*-report` orchestration modules.

## Why This Exists

Without it, each new project re-invents its folder layout, copies modules that still carry the template project's
names, paths, figures and conclusions, puts database hosts or user names into tracked files, and starts without a
written rule set. With it: one set-up order, one conventions skill per project, one connection-config pattern that
keeps institute details out of a public repository, and one leak check before every push.

## Component modules

All under `scripts/<repo>/claude_skills/` (RN19010: `scripts/AHR/claude_skills/`).

| role | module |
|---|---|
| project folder, default sub-folders, canonical path, what belongs where | `general-setup-folder-structure-and-project-directory` |
| SSH to the login node (from the local config), Slurm submission, preflight, job template (`scripts/submit.sh`, `job_template.sh`, `preflight.sh`) | `general-hpc-connection-skill` |
| pinned container image, renv per book (shared cache, symlinks), Jupyter venv + rpy2, nbstripout, `envs/` record | `general-reproducible-analysis-environment` |
| figure style, palette, sample colour sheet, heatmap / MA / volcano conventions | `general-figure-and-sample-styles-skill` |
| Quarto book / page house style, numbered legends, project css prefix, `style/check_report.py` | `general-html-report-style` |
| process-map chapter (first chapter, rendered last) | `general-nf-metro-dokumentation-skill` |
| connection helpers and example config (template copies) | `bulkRNAseq-main-build-biologic-website` (`templates/local_connection.R`, `templates/local_connection.example.json`) |
| book orchestration, listed in the conventions skill | `bulkRNAseq-main-create-Main-Analysis-report`, `bulkRNAseq-coverageplot-create-CoveragePlot-report`, `bulkRNAseq-programs-create-Pathway-TF-Activity-report` (where present) |

## Workflow

| # | step | module | leaves behind |
|---|---|---|---|
| 1 | **ask** for project folder, project id, lab, scientist, analyst, repository (name, public or private), the template project whose modules are ported, data source; never guess paths | - | answers in the conversation |
| 2 | folder structure: `envs/ workdir/ html_local/ data/ scripts/`; repository in `scripts/<repo>/` with `analysis/ claude_skills/ config/ design/ scripts_slurm/`; canonical path, not a symlinked variant | setup-folder-structure | folders, repo |
| 3 | local connection config (section below): `config/local_connection.json` (git-ignored, mode 600), `config/local_connection.example.json` (tracked placeholders), `config/local_connection.R`; `.gitignore` entry | this module, build-biologic-website templates | `config/` |
| 4 | HPC preflight (SSH key, account, partition, modules) with the login node and user read from the local config; from here on **all compute is a Slurm job** | hpc-connection | preflight log |
| 5 | environment: pin the image; one renv per book linked into the shared cache; project Jupyter venv inside the container; nbstripout; `envs/` record | reproducible-environment | `renv.lock`, `envs/` |
| 6 | style: colour sheet (one hue per group, replicate shades), project css / scss from the templates with the project prefix (`<id>.report.style.css`, `<id>.theme.scss`), logos, `analysis/report_authors.yml` | figure-styles, html-report-style | style files |
| 7 | process map: nf-metro venv and spec for the main book (optional) | nf-metro | spec |
| 8 | port the skill modules into `scripts/<repo>/claude_skills/`, then **neutralise** them (section below) | - | modules |
| 9 | write `claude_skills/<id>-project-conventions/` (`SKILL.md`, `README.md`, `templates/`, `examples/` with this project's own public material) with the sections listed below; list it first in `claude_skills/README.md` | this module | conventions skill |
| 10 | runners: every compute step gets a committed `scripts_slurm/<step>_<id>.sh` generated from the module template; every one exports `RN_REPO` / `REPO` | hpc-connection | runners |
| 11 | leak check (`templates/leak_check.sh`) before the first and every later push | this module | clean report |

## Local connection config (mandatory)

Institute and machine details never enter a tracked file. They live in one git-ignored JSON and are overlaid at run
time.

| file | tracked | content |
|---|---|---|
| `config/local_connection.json` | **no** (`.gitignore`; `chmod 600`) | `db_host`, `db_port`, `db_user`, `pwd_file` (path of the password file - the password itself is never in any JSON), `nemo_login`, `nemo_user`, image source paths (e.g. `libreoffice_sif_source`), `leak_check_pattern` |
| `config/local_connection.example.json` | yes | the same keys with `<placeholders>` and a `_comment` saying how to fill it in |
| `config/local_connection.R` | yes | `rn_local_connection(repo_dir)` reads the JSON; `rn_overlay_connection(settings, repo_dir)` overlays host / port / user on the settings record in memory; `rn_db_password(settings)` reads the password from `pwd_file`, never prints or writes it |

Rules:

1. Settings records (`design/<id>.analysis.settings.json`) keep connection keys empty; scripts call
   `rn_overlay_connection()` after reading them. Any script that used another resolver (e.g. a `bl_connection()`
   function carried over from a template) is re-wired to these helpers before its first run.
2. Shell runners read the login node or image source from the local config with a one-line `python3 -c 'import
   json; ...'` and fail with a clear message if it is missing (`${LOGIN:?...}`), never with a hard-coded fallback.
3. Placeholders in tracked files: `<login node>`, `<user>`, `<db host>`. Never print a credential, the password-file
   path or the config content in a log, report, chat or commit message.
4. `leak_check_pattern` is an extended regex of every identifier that must never be published: other projects' ids
   and accessions, other people's names and user areas, DB accounts, hosts, ports. It lives only in the local config,
   so the list itself is never published.

## Leak check before every push (mandatory)

Run `templates/leak_check.sh` from the repository root (copy it to `scripts_slurm/` if wanted). It:

1. fails if `config/local_connection.json` is missing, not ignored, tracked, or anywhere in the history;
2. builds the pattern from `leak_check_pattern` plus the literal host, password-file path, login node, image source
   and port of the local config (user names only through the pattern, because they are part of canonical paths);
3. scans the index (tracked + staged), untracked-but-not-ignored files, **every commit of every branch**, commit
   messages, office files (pptx / docx / xlsx unzipped) and text inside images (svg, pdf, png / jpg metadata);
4. prints file names and hit counts only, never the matching text;
5. lists every committed image - **look at each one**: a reference figure can carry another project's data;
6. summarises the absolute paths: every one must be inside this project folder or generic infrastructure (image,
   reference genomes, web server), never another project or user area.

A hit in the history needs a history rewrite and the analyst's decision; do not push. Notebook filters
(nbstripout) can break `git diff` on the login node: scan with `--no-textconv` and check the scan saw every file.

## Public repository and public website rules

- **No other project's material.** Examples hold this project's own public files (RN19010: GSE140292 manifests and
  review tables) or an anonymised worked example labelled as such (project id `EXAMPLE`); never another project's
  results, figures or conclusions. Check text **and** images.
- **Public bioLOGIC experiment** (`biologic.public_access: true`): the data-access chapter and every Report section
  print no login, password, host or port - placeholders and "issued on request". After every deploy, open the live
  pages anonymously and search them for credentials (part of the live check).
- Rendered output (`*.html`, `_freeze/`, `.quarto/`) is git-ignored; it can hold rendered connection details.
- The repository gets a `GitHub_Repo.html` button as the last bioLOGIC tab.

## Neutralising ported modules

1. Replace the template project's id, accessions, groups, paths, repo name and people by placeholders or this
   project's values; operational defaults point at this project.
2. Replace template examples by this project's own public material or an anonymised example; replace conclusions by
   generic placeholders.
3. Every module ships its own templates and palettes (no pointer into another project).
4. Scripts that hard-code `scripts/<project_id>/` read the repo folder from `RN_REPO` (R) / `REPO` (shell); when the
   repository folder is not named after the project id (RN19010: `scripts/AHR/`), **every job exports
   `RN_REPO=<repo>` / `REPO=<repo>`** - the fallback is the project id and points at a non-existent folder.
5. Run the leak check; expected hits: none.

## What a project-conventions skill must state

1. Project identity: id, title, data source (GEO / paper), lab, scientist, analyst, design summary, sample naming
   (`sample.id` vs run / facility id), canonical folder, repository and branch.
2. Load order: "load at the start of every conversation", then the module table in run order with repo paths and
   what each governs; precedence (analyst > conventions > modules).
3. Workflow rules: plan first, confirm with the analyst, re-confirm on material change.
4. **Cluster first**: every data step, render, export and website build is a Slurm job with a committed runner; the
   sandbox only plans, edits, looks up KB-sized metadata, submits / polls and runs git. A data step outside Slurm
   needs the analyst's explicit confirmation, recorded in the report.
5. Design contract: the design file is the single source of truth; contrasts (numerator / reference) and LRTs
   listed; recorded-but-not-modelled factors named.
6. Fixed paths: workdir per book, html_local, outputs folder, web folder (by settings key, e.g.
   `biologic.website.web_folder`, not by institute path where avoidable).
7. House rules (adopt, or record the analyst's deviation with date):
   - padj < 0.05 only - no log2FC or score cut-off in tables, gene lists or figure highlighting, no threshold lines;
   - **MA plot before every volcano plot**, wherever a volcano appears;
   - gene-level and **PCA-loadings scatter plots show all points** as one plain layer;
   - figures and colours only through the style module and the colour sheet;
   - no old results: recompute, never reuse an earlier analysis's tables;
   - result deck and Excel result table downloadable from the bioLOGIC Report text; `GitHub_Repo` button;
   - every bioLOGIC DB write only after explicit analyst approval, with an undo log;
   - one render of a book at a time;
   - local connection config, leak check before every push, public-site rule (sections above);
   - large downloaded resources removed by a gated cleanup step once published.
8. Project-only rules (RN19010 example: every heatmap gene set also as two separate heatmaps, neuronal and
   non-neuronal, labelled "non-neuronal", never "glia" - module `bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps`).
9. Data gotchas (RN19010: public FASTQs downsampled to 25 M reads; unstranded single-end; nuclear RNA with high
   intronic fraction; folder name mentions a knockout that was never sequenced).
10. Open decisions, each with the date it was answered.
11. The book list with the orchestration module of each.

## Transfer checklist

Copy this repository's `claude_skills/`, then change: project id and conventions skill name; folder, repo and
`RN_REPO` / `REPO`; style prefix and logos; colour sheet; design and contrasts; the house-rule deviations of the new
analyst; the new local `config/local_connection.json` (never copied - fill it in from the example) and its
`leak_check_pattern` (add this project's id and every name that must not appear in the new repo). Delete project-only
modules (`bulkRNAseq-main-custom-chapter-*`) and project chapters.

## Gotchas

- Tool paths written into `.git/config` from inside the container (nbstripout `clean` / `textconv`) do not exist on
  the login node: notebook `git add` / `git diff` fail there; register the filter with a path valid where git runs,
  or commit from inside the container.
- A symlinked project path (e.g. lower-case `projects/`) breaks inside the container; record the canonical path.
- Renaming the project or repo folder leaves stale paths in modules; grep for the old name.
- Rendering can rewrite the quoting of the colour sheet; restore it with `git checkout` before committing.
- A username is often part of the canonical project path; do not "scrub" it from paths - keep personal names that
  must not appear in `leak_check_pattern` instead.

## Safety

- Never print, log or commit credentials, the password-file path, DB host / port / user or the login node.
- Never copy `config/local_connection.json` into another repository, an artifact or a chat message.
- Destructive history rewrites and DB writes only with the analyst's explicit approval.

## Agent Boundary

Set-up, repository hygiene and the conventions skill only. Analysis steps: the `*-create-*-report` orchestration
modules. Sub-agents do not commit or push; the lead agent commits after a clean leak check.

## Maintenance

Update when a `general-` module, the connection helpers, the leak-check template or a house rule changes.
Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
