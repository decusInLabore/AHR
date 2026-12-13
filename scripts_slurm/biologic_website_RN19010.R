## biologic_website_driver.R - build / upload / verify the bioLOGIC website of a project (copy to
## scripts_slurm/biologic_website_<id>.R; set the GTF of the project's annotation release)
## (skill bulkRNAseq-main-build-biologic-website). STEP = build | result_table | upload | replace (TABLES=main,...) | report_result_table | verify_r ; run by
## run_biologic_website.sh inside the project container on a compute node.
PROJECT <- Sys.getenv("RN_PROJECT")
STEP    <- Sys.getenv("STEP", "build")
REPO    <- file.path(PROJECT, "scripts", Sys.getenv("REPO", Sys.getenv("PROJECT_ID")))   # repo folder may differ from the id
SKILL   <- file.path(REPO, "claude_skills", "bulkRNAseq-main-build-biologic-website", "scripts")
for (f in c("biologic_tables.R", "biologic_upload.R", "biologic_operational.R", "biologic_result_table.R"))
  if (file.exists(file.path(SKILL, f))) source(file.path(SKILL, f))
## presentation section (skill bulkRNAseq-publish-powerpoint-presentation-on-biologic); needs biologic_operational.R first
PRES <- file.path(REPO, "claude_skills", "bulkRNAseq-publish-powerpoint-presentation-on-biologic", "scripts",
                  "biologic_presentation_section.R")
if (file.exists(PRES)) source(PRES)

cfg <- bl_config(
  settings_json = file.path(REPO, "design", paste0(Sys.getenv("PROJECT_ID"), ".analysis.settings.json")),
  design_dir    = file.path(REPO, "design"),
  work_dir      = file.path(PROJECT, "workdir", Sys.getenv("BOOK", "01_main_analysis")),
  data_dir      = file.path(PROJECT, "data"),
  html_dir      = file.path(PROJECT, "html_local", Sys.getenv("BOOK", "01_main_analysis")),
  out_dir       = file.path(PROJECT, "workdir", "02_biologic_website"),
  gtf           = file.path(PROJECT, "data", "reference", "ensembl_116", "Mus_musculus.GRCm39.116.gtf"),   # project download; no BABS prebuilt tree for r116
  homologene    = "/nemo/stp/babs/working/boeings/Projects/reference_data/20160303.homologene.data.txt")

if (STEP == "build") {
  T <- bl_build_all(cfg)
  print(bl_write_all(T, cfg))
  bl_result_table(cfg, main = T$gene)          # formatted Excel result table (all genes) for the report
} else if (STEP == "result_table") {
  bl_result_table(cfg)
} else if (STEP == "report_modules") {
  bl_report_modules(cfg)                        # one intro section per module tab (coverage book)
} else if (STEP == "report_presentation") {
  bl_report_presentation(cfg)                   # slideshow pointer + pptx/pdf download
} else if (STEP == "report_amendment") {
  bl_report_amendments(cfg)                     # dated amendment sections at the end of the Report text
} else if (STEP == "report_result_table") {
  bl_report_result_table(cfg)                   # Report text section linking the workbook (after web_deploy.py)
} else if (STEP == "upload") {
  bl_run_upload(cfg)
} else if (STEP == "replace") {
  bl_replace_tables(cfg, strsplit(Sys.getenv("TABLES", "main"), "[ ,]+")[[1]])
} else if (STEP == "verify_r") {
  bl_verify_r_access(cfg, file.path(PROJECT, "workdir", "project_access", "project_access.txt"))
} else stop("unknown STEP ", STEP)
