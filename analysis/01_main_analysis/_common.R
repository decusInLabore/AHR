## _common.R - paths, project records and link helpers for the RN19010 Main_Analysis book.
## Sourced by every chapter. Holds no analysis: the heavy steps run as Slurm jobs and write the
## tables under workdir/01_main_analysis/, which the chapters read.

suppressPackageStartupMessages({
  library(jsonlite); library(yaml); library(ggplot2); library(dplyr); library(DT)
  library(openxlsx); library(htmltools); library(base64enc)
})

## ---- paths -----------------------------------------------------------------------------------
## The book lives at <project>/scripts/AHR/analysis/01_main_analysis.
rn_project_dir <- function() {
  d <- normalizePath(".", mustWork = FALSE)
  sub("/scripts/AHR/analysis/.*$", "", d)
}
PROJECT   <- rn_project_dir()
PROJECT_ID <- "RN19010"
REPO_NAME  <- Sys.getenv("RN_REPO", "AHR")   # git repo folder under scripts/ (may differ from the project id)
DESIGN_DIR <- file.path(PROJECT, "scripts", REPO_NAME, "design")
DATA_DIR   <- file.path(PROJECT, "data")
WORK_DIR   <- file.path(PROJECT, "workdir", "01_main_analysis")
HTML_DIR   <- file.path(PROJECT, "html_local", "01_main_analysis")

## ---- project records -------------------------------------------------------------------------
settings    <- jsonlite::read_json(file.path(DESIGN_DIR, paste0(PROJECT_ID, ".analysis.settings.json")),
                                   simplifyVector = TRUE)
## institute details (DB host/port/user) from the git-ignored config/local_connection.json, if present
local({ h <- file.path(dirname(DESIGN_DIR), "config", "local_connection.R")
        if (file.exists(h)) { source(h, local = TRUE)
          settings <<- rn_overlay_connection(settings, dirname(DESIGN_DIR), required = FALSE) } })
input_data  <- yaml::read_yaml(file.path(DESIGN_DIR, paste0(PROJECT_ID, ".input_data.yaml")))
metadata    <- jsonlite::read_json(file.path(DESIGN_DIR, paste0(PROJECT_ID, ".metadata.json")),
                                   simplifyVector = TRUE)
dfDesign    <- read.delim(file.path(DESIGN_DIR, "design.table.txt"), stringsAsFactors = FALSE)
dfModel     <- read.delim(file.path(DESIGN_DIR, "model.table.txt"), stringsAsFactors = FALSE)

## sample order is data, not presentation: it is the row order of the design table
sample_ids    <- dfDesign$sample.id
sample_groups <- unique(dfDesign$sample.group)

## ---- figure house style ------------------------------------------------------------------------
## Every figure of this book is drawn through the project figure helpers
## (skill general-figure-and-sample-styles-skill): theme_crick(), the Crick palette, the sample colour
## sheet, plot_volcano_ma() for differential expression and heatmap_samples() for heatmaps.
## Do not use theme_minimal()/theme_bw() or ad-hoc hex colours in a chapter.
source("figure_style.R")

## ---- colours ---------------------------------------------------------------------------------
## The group colours of this project are fixed (set in the answers file and stored in the
## design table), so they are passed in and win; samples are shaded within their group by the helper.
group_cols  <- setNames(dfDesign$sample.group_color[!duplicated(dfDesign$sample.group)],
                        dfDesign$sample.group[!duplicated(dfDesign$sample.group)])
series_cols <- setNames(dfDesign$dataseries_color[!duplicated(dfDesign$dataseries)],
                        dfDesign$dataseries[!duplicated(dfDesign$dataseries)])
COLOR_SHEET <- file.path(DESIGN_DIR, "sample.name.and.group.colors.csv")
dfColors <- sample_colors(
  data.frame(sample_group = dfDesign$sample.group, sampleName = dfDesign$sample.id,
             stringsAsFactors = FALSE),
  csv = COLOR_SHEET, group_colors = as.list(group_cols))
dfColors <- dfColors[match(dfDesign$sample.id, dfColors$sampleName), ]
sample_cols <- setNames(dfColors$sampleColor, dfColors$sampleName)

## cell-type series colours (data series = f_CellType), taken from the design table, for factor-level fills
celltype_cols  <- series_cols[c("Neuron", "nonNeuron")]
## treatment fills: the agonist in the neuronal series colour, control in neutral grey
treatment_cols <- c("AhR agonist" = CRICK[["purple"]], "Control" = NS_GREY)

## "Neuron_AhrAgo n=4, Neuron_Ctrl n=4, ..." for legends, in display order
group_n_text <- function() {
  n <- as.integer(table(dfDesign$sample.group)[sample_groups])
  ## equal group sizes: one short statement keeps subtitles within the panel width
  if (length(unique(n)) == 1) return(sprintf("%d groups, n = %d each", length(n), n[1]))
  paste(sprintf("%s n=%d", sample_groups, n), collapse = ", ")
}

## standard subtitle for a comparison figure: the groups, their sizes and the thresholds in force
fig_subtitle <- function(comparisonID = NULL, thresholds = TRUE) {
  parts <- character(0)
  if (!is.null(comparisonID)) parts <- c(parts, comparison_label(comparisonID))
  ## Significance - and therefore colour - is the adjusted p-value alone (RN19010: no fold-change cut-off).
  lfc <- as.numeric(settings$thresholds$log2fc_for_highlighting)
  if (thresholds) parts <- c(parts, if (isTRUE(lfc > 0))
    sprintf("colour: padj < %s | line at |log2FC| = %s", settings$thresholds$padj, lfc) else
    sprintf("colour: padj < %s (no fold-change cut-off)", settings$thresholds$padj))
  ## the threshold statement goes on its own line so long comparison labels are not cut off
  paste(parts, collapse = "\n")
}

## ---- comparison helpers ----------------------------------------------------------------------
dge_rows <- dfModel[dfModel$type == "DGE", ]
lrt_rows <- dfModel[dfModel$type == "LRT", ]
## contrast index n is the position of comp_<n> in the model table, as the viewer expects
contrast_index <- function(comparisonID) as.integer(sub("^comp_", "", comparisonID))
## column names of the viewer contract; see workdir/01_main_analysis/viewer_column_contract.md
col_logFC <- function(n, cmp) sprintf("contrast_%d_logFC_%s", n, cmp)
col_padj  <- function(n, cmp) sprintf("contrast_%d_padj_%s",  n, cmp)
col_lg10p <- function(n, cmp) sprintf("contrast_%d_lg10p_%s", n, cmp)
col_stat  <- function(n, cmp) sprintf("contrast_%d_stat_%s",  n, cmp)
col_bmean <- function(n, cmp) sprintf("contrast_%d_lg2BaseMean_%s", n, cmp)

## group sizes of a comparison, for the legends
comparison_n <- function(comparisonID) {
  v <- dfDesign[[comparisonID]]
  num <- unique(v[grepl("^1_", v)]); ref <- unique(v[grepl("^2_", v)])
  list(numerator = num, reference = ref, n_num = sum(v == num), n_ref = sum(v == ref))
}
comparison_label <- function(comparisonID) {
  k <- comparison_n(comparisonID)
  sprintf("%s (n = %d) versus %s (n = %d)", sub("^1_", "", k$numerator), k$n_num,
          sub("^2_", "", k$reference), k$n_ref)
}

## ---- bioLOGIC viewer links -------------------------------------------------------------------
## Every interactive link in a legend is built here, so the whole report uses one URL convention.
VIEWER <- "https://biologic.crick.ac.uk"
## verified against the uploaded reference project: gene-view takes a query parameter;
## the path form /gene-view/<symbol> returns 404
view_gene     <- function(symbol) sprintf("%s/%s/gene-view?gene=%s", VIEWER, PROJECT_ID,
                                          utils::URLencode(symbol, reserved = TRUE))
view_category <- function(cat_id) sprintf("%s/%s/category-view/%s", VIEWER, PROJECT_ID, cat_id)
view_scatter  <- function(x, y, ...) {
  extra <- list(...)
  q <- paste0("x_axis=", utils::URLencode(x, TRUE), "&y_axis=", utils::URLencode(y, TRUE))
  if (length(extra)) q <- paste0(q, "&", paste(sprintf("%s=%s", names(extra),
                                 vapply(extra, function(v) utils::URLencode(as.character(v), TRUE), "")), collapse = "&"))
  sprintf("%s/%s/scatterplot?%s", VIEWER, PROJECT_ID, q)
}
view_pca <- function(x = "PC1", y = "PC2") sprintf("%s/%s/pca?x_axis=%s&y_axis=%s", VIEWER, PROJECT_ID, x, y)
## legend sentence that carries an interactive link; appended to the legend text
link_sentence <- function(url, what = "An interactive version of this figure")
  sprintf(' %s is available <a href="%s" target="_blank">here</a>.', what, url)

## ---- reading the precomputed analysis ----------------------------------------------------------
read_work <- function(file) {
  p <- file.path(WORK_DIR, file)
  if (!file.exists(p)) stop("missing analysis output: ", p,
                            "\n  run the Slurm jobs in scripts/AHR/scripts_slurm/ first")
  read.delim(p, stringsAsFactors = FALSE, check.names = FALSE)
}

## ---- interactive MA / volcano links for the enrichment chapters --------------------------------
## MA and volcano views of one comparison in the viewer. Both are the SAME scatterplot page with
## different axes, so a reader can open the interactive version of either plot of a comparison:
##   MA      x = lg2BaseMean, y = logFC
##   volcano x = logFC,       y = lg10p
## cat_id: the viewer may highlight the genes of a category on top of the scatter. The parameter name
## is NOT part of the documented URL contract, so it is taken from the settings record
## (biologic.viewer.category_highlight_param) and verified against the live site after the upload; when it
## is unset the links are the plain, verified scatterplot URLs.
CAT_HL_PARAM <- settings$biologic$viewer$category_highlight_param   # NULL until verified on the live site
view_ma      <- function(n, cmp, cat_id = NULL) view_scatter_cat(col_bmean(n, cmp), col_logFC(n, cmp), cat_id)
view_volcano <- function(n, cmp, cat_id = NULL) view_scatter_cat(col_logFC(n, cmp),  col_lg10p(n, cmp), cat_id)
view_scatter_cat <- function(x, y, cat_id = NULL) {
  if (is.null(cat_id) || is.null(CAT_HL_PARAM) || !nzchar(CAT_HL_PARAM)) return(view_scatter(x, y))
  args <- list(x, y); args[[CAT_HL_PARAM]] <- cat_id
  do.call(view_scatter, args)
}
## the sentence every enrichment / GSEA legend carries: BOTH interactive plots of the comparison, MA first
ma_volcano_links <- function(comparisonID, cat_id = NULL) {
  n <- contrast_index(comparisonID); cmp <- dge_rows$comparison[match(comparisonID, dge_rows$comparisonID)]
  sprintf(' The genes behind this result can be inspected interactively in the <a href="%s" target="_blank">MA plot</a> and the <a href="%s" target="_blank">volcano plot</a> of %s%s.',
          view_ma(n, cmp, cat_id), view_volcano(n, cmp, cat_id), comparison_label(comparisonID),
          if (!is.null(cat_id) && !is.null(CAT_HL_PARAM) && nzchar(CAT_HL_PARAM)) ", with this category highlighted" else "")
}
