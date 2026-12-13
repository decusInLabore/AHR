## _common.R - paths, project records and colours for the RN19010 Coverage_Plots book.
## Sourced by every chapter. Holds no heavy computation: coverage is computed by the Slurm job
## scripts_slurm/run_coverage_preprocessing_RN19010.sh into workdir/02_coverage_plots/.

suppressPackageStartupMessages({
  library(jsonlite); library(yaml); library(ggplot2); library(dplyr); library(DT)
  library(openxlsx); library(htmltools); library(base64enc); library(patchwork)
  library(GenomicRanges)
})

## ---- paths -----------------------------------------------------------------------------------
rn_project_dir <- function() sub("/scripts/AHR/analysis/.*$", "", normalizePath(".", mustWork = FALSE))
PROJECT    <- rn_project_dir()
PROJECT_ID <- "RN19010"
MODULE     <- "02_coverage_plots"
REPO_NAME  <- Sys.getenv("RN_REPO", "AHR")   # git repo folder under scripts/ (differs from the project id)
DESIGN_DIR <- file.path(PROJECT, "scripts", REPO_NAME, "design")
DATA_DIR   <- file.path(PROJECT, "data")
WORK_DIR   <- file.path(PROJECT, "workdir", MODULE)
MAIN_WORK  <- file.path(PROJECT, "workdir", "01_main_analysis")
HTML_DIR   <- file.path(PROJECT, "html_local", MODULE)

## ---- project records -------------------------------------------------------------------------
settings <- jsonlite::read_json(file.path(DESIGN_DIR, paste0(PROJECT_ID, ".analysis.settings.json")), simplifyVector = TRUE)
## institute details (DB host/port/user) from the git-ignored config/local_connection.json, if present
local({ h <- file.path(dirname(DESIGN_DIR), "config", "local_connection.R")
        if (file.exists(h)) { source(h, local = TRUE)
          settings <<- rn_overlay_connection(settings, dirname(DESIGN_DIR), required = FALSE) } })
cov_cfg  <- yaml::read_yaml("coverage_settings.yaml")
dfDesign <- read.delim(file.path(DESIGN_DIR, "design.table.txt"), stringsAsFactors = FALSE)
sample_ids    <- dfDesign$sample.id
sample_groups <- unique(dfDesign$sample.group)

## ---- figure house style ------------------------------------------------------------------------
source("figure_style.R")
source("R/coverage_plotting.R")

group_cols <- setNames(dfDesign$sample.group_color[!duplicated(dfDesign$sample.group)],
                       dfDesign$sample.group[!duplicated(dfDesign$sample.group)])
COLOR_SHEET <- file.path(DESIGN_DIR, "sample.name.and.group.colors.csv")
dfColors <- sample_colors(data.frame(sample_group = dfDesign$sample.group, sampleName = dfDesign$sample.id,
                                     stringsAsFactors = FALSE),
                          csv = COLOR_SHEET, group_colors = as.list(group_cols), update = FALSE)
dfColors <- dfColors[match(dfDesign$sample.id, dfColors$sampleName), ]
sample_cols <- setNames(dfColors$sampleColor, dfColors$sampleName)

## ---- bioLOGIC gene view ------------------------------------------------------------------------
VIEWER <- "https://biologic.crick.ac.uk"
view_gene <- function(symbol) sprintf("%s/%s/gene-view?gene=%s", VIEWER, PROJECT_ID, utils::URLencode(symbol, reserved = TRUE))

## ---- precomputed coverage ----------------------------------------------------------------------
read_work <- function(file) {
  p <- file.path(WORK_DIR, file)
  if (!file.exists(p)) stop("missing analysis output: ", p, "\n  run scripts_slurm/run_coverage_preprocessing_RN19010.sh first")
  if (grepl("\\.rds$", p)) readRDS(p) else read.delim(p, stringsAsFactors = FALSE, check.names = FALSE)
}
read_gene_coverage <- function(symbol) read_work(file.path("coverage", paste0(symbol, ".coverage.rds")))

## ---- group labels and DESeq2 results ----------------------------------------------------------
## groups: sample -> group in design-table order (agonist next to control within each cell type)
cov_groups <- function() {
  g <- setNames(dfDesign$sample.group, dfDesign$sample.id)
  g[order(match(g, sample_groups), seq_along(g))]
}
group_n_text <- function() {
  n <- table(factor(dfDesign$sample.group, levels = sample_groups))
  paste(sprintf("%s (n = %d)", names(n), n), collapse = ", ")
}
## comparison label from the design table: "1_A" vs "2_B"
comp_label <- function(comp) {
  v <- unique(dfDesign[[comp]]); v <- v[nzchar(v) & !is.na(v)]
  sprintf("%s vs %s", sub("^1_", "", grep("^1_", v, value = TRUE)), sub("^2_", "", grep("^2_", v, value = TRUE)))
}
read_dge <- function(comp) read.delim(file.path(MAIN_WORK, "dge", sprintf("%s.%s.dge.tsv", PROJECT_ID, comp)),
                                      stringsAsFactors = FALSE, check.names = FALSE)
## per-gene fragments in the drawn locus, divided by the DESeq2 size factor (both strands: unstranded library)
locus_fragments <- function() {
  fr <- read_work("fragment_counts.tsv"); sf <- read_work("size_factors.tsv")
  fr$size_factor <- sf$size_factor[match(fr$sample, sf$sample)]
  fr$normalised <- fr$pairs_locus / fr$size_factor
  fr$sample.group <- dfDesign$sample.group[match(fr$sample, dfDesign$sample.id)]
  fr
}
