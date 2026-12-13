## _common.R - paths, project records, colours and the decoupleR resources for the RN19010
## pathway / TF activity book (skill bulkRNAseq-programs-decoupler). Sourced by every chapter.
## Holds no heavy computation: resources are fetched once by scripts_slurm/fetch_programs_resources_RN19010.sh
## and the activities are computed by Slurm jobs into workdir/04_pathway_tf_activity/; the book only reads them.

suppressPackageStartupMessages({
  library(jsonlite); library(yaml); library(ggplot2); library(dplyr); library(DT); library(data.table)
  library(openxlsx); library(htmltools); library(base64enc); library(patchwork)
})

## ---- paths -----------------------------------------------------------------------------------
REPO_NAME  <- Sys.getenv("RN_REPO", "AHR")          # repo folder under <project>/scripts/ (export RN_REPO=AHR)
rn_project_dir <- function() sub(paste0("/scripts/", REPO_NAME, "/analysis/.*$"), "", normalizePath(".", mustWork = FALSE))
PROJECT    <- rn_project_dir()
PROJECT_ID <- "RN19010"
MODULE     <- "04_pathway_tf_activity"
DESIGN_DIR <- file.path(PROJECT, "scripts", REPO_NAME, "design")
DATA_DIR   <- file.path(PROJECT, "data")
WORK_DIR   <- file.path(PROJECT, "workdir", MODULE)
RES_DIR    <- file.path(WORK_DIR, "resources")
DE_WORK    <- file.path(PROJECT, "workdir", "01_main_analysis")     # DE tables (dge/) and vst.tsv
HTML_DIR   <- file.path(PROJECT, "html_local", MODULE)

## ---- project records -------------------------------------------------------------------------
settings <- jsonlite::read_json(file.path(DESIGN_DIR, paste0(PROJECT_ID, ".analysis.settings.json")), simplifyVector = TRUE)
dfDesign <- read.delim(file.path(DESIGN_DIR, "design.table.txt"), stringsAsFactors = FALSE)
dfModel  <- read.delim(file.path(DESIGN_DIR, "model.table.txt"), stringsAsFactors = FALSE)
dge_rows <- dfModel[dfModel$type == "DGE" & dfModel$test == "Wald", ]      # contrasts only - no LRTs here
comps    <- setNames(dge_rows$comparisonID, dge_rows$comparison)
sample_ids    <- dfDesign$sample.id
sample_groups <- unique(dfDesign$sample.group)
PADJ <- as.numeric(settings$thresholds$padj)                               # the only threshold; no log2FC cut-off

## ---- activity parameters (recorded in the report text; change here, nowhere else) ---------------
DCP <- list(organism = "mouse", progeny_top = 500, dorothea_levels = c("A", "B", "C"), minsize = 5,
            tf_method = "ulm", progeny_methods = c("mlm", "ulm"))

## ---- helpers ---------------------------------------------------------------------------------
source("figure_style.R")
source("R/decoupler_helpers.R")

group_cols <- setNames(dfDesign$sample.group_color[!duplicated(dfDesign$sample.group)],
                       dfDesign$sample.group[!duplicated(dfDesign$sample.group)])
COLOR_SHEET <- file.path(DESIGN_DIR, "sample.name.and.group.colors.csv")
dfColors <- sample_colors(data.frame(sample_group = dfDesign$sample.group, sampleName = dfDesign$sample.id,
                                     stringsAsFactors = FALSE),
                          csv = COLOR_SHEET, group_colors = as.list(group_cols), update = FALSE)
dfColors <- dfColors[match(dfDesign$sample.id, dfColors$sampleName), ]
sample_cols <- setNames(dfColors$sampleColor, dfColors$sampleName)
COLOUR_NOTE <- sprintf("Group colours from the project colour sheet (%s); sample shades within each group.",
                       paste(sprintf("%s %s", names(group_cols), group_cols), collapse = ", "))
grp_n <- table(factor(dfDesign$sample.group, levels = sample_groups))
GROUP_N_TXT <- paste(sprintf("%s n = %d", names(grp_n), as.integer(grp_n)), collapse = ", ")

## ---- project values used by the chapter templates (change here, nowhere else) ---------------------
ANNOT_LABEL <- "Ensembl GRCm39 release 116"                       # e.g. "Ensembl GRCm39 release 116" (= annotation of the counts)
KEY_COMPS <- c("comp_1", "comp_2", "comp_3", "comp_4")                          # comparisons described in the text, e.g. "comp_1", "comp_3"
CELLTYPE_COMPS <- c("comp_3", "comp_4")                # comparisons between different cell populations (caveat text)
COMP_NOTE <- c(comp_1 = "AhR agonist vs vehicle, neurons", comp_2 = "AhR agonist vs vehicle, non-neuronal cells",
               comp_3 = "neurons vs non-neuronal cells, vehicle", comp_4 = "neurons vs non-neuronal cells, AhR agonist")                          # short description per comparisonID, e.g. comp_1 = "treatment, neurons"
TFS_OF_INTEREST <- c("Ahr", "Ahrr", "Arnt", "Nfe2l2")              # e.g. "Ahr" (also passed to the TF Slurm job)
## sample subsets for the per-subset sample heatmaps (project custom-heatmap rule); list() = all samples only
SUBSET_COL <- "f_CellType"                         # design factor, e.g. f_CellType
SUBSETS <- list(neuron = list(level = "Neuron", label = "neuronal"),
                nonneuronal = list(level = "nonNeuron", label = "non-neuronal"))                           # e.g. neuron = list(level = "Neuron", label = "neuronal")
sample_subsets <- function() c(list(all = sample_ids), lapply(SUBSETS, function(s) dfDesign$sample.id[dfDesign[[SUBSET_COL]] == s$level]))

## ---- precomputed outputs (never computed here) -----------------------------------------------------
read_work <- function(file) {
  p <- file.path(WORK_DIR, file)
  if (!file.exists(p)) stop("missing analysis output: ", p, "\n  run the Slurm job of this book first")
  if (grepl("\\.json$", p)) jsonlite::read_json(p, simplifyVector = TRUE)
  else read.delim(p, stringsAsFactors = FALSE, check.names = FALSE, quote = "")
}
## the cached resources, cleaned for decoupleR (cache mode: an analysis run never fetches)
load_networks <- function() {
  specs <- dcp_resource_specs(DCP$organism, DCP$progeny_top, DCP$dorothea_levels)
  res <- dcp_get_resources(RES_DIR, specs, mode = "cache")
  lapply(setNames(names(specs), names(specs)),
         function(nm) dcp_clean_network(res[[nm]], specs[[nm]]$weight_col))
}
