#!/usr/bin/env Rscript
## build_project_gmt_RN19010.R - export the bioLOGIC gene categories this project uses
## (skill bulkRNAseq-main-category-enrichment). Read-only: SHOW / SELECT statements only.
## The set identifier of the GMT is the cat_id, so every category link in the report can be built
## from the file itself; the human-readable cat_name is kept as the GMT description field.
suppressPackageStartupMessages({ library(DBI); library(RMySQL); library(jsonlite) })

PROJECT    <- Sys.getenv("RN_PROJECT")
PROJECT_ID <- "RN19010"
REPO_NAME  <- Sys.getenv("RN_REPO", "AHR")
OUT        <- file.path(PROJECT, "workdir", "01_main_analysis", "categories")
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)

settings <- jsonlite::read_json(file.path(PROJECT, "scripts", REPO_NAME, "design",
                                          paste0(PROJECT_ID, ".analysis.settings.json")), simplifyVector = TRUE)
source(file.path(PROJECT, "scripts", REPO_NAME, "config", "local_connection.R"))
settings <- rn_overlay_connection(settings, file.path(PROJECT, "scripts", REPO_NAME))
HOST <- settings$biologic$db_host; PORT <- as.integer(settings$biologic$db_port)
USER <- settings$biologic$db_user
LAB_TABLE <- settings$biologic$lab_categories_table          # vp_lab_categories (Pachnis lab)
## the password lives in the institute pwd file and is never echoed, logged or written out
PWD  <- rn_db_password(settings)

## collections exported for a mouse study: hallmarks, curated pathways, GO, TF targets and the lab sets
collections <- c("mysigdb_h_hallmarks", "mysigdb_c2_KEGG", "mysigdb_c2_REACTOME", "mysigdb_c2_biocarta",
                 "mysigdb_c2_1329_canonical_pathways", "mysigdb_c5_BP", "mysigdb_c5_MF", "mysigdb_c5_CC",
                 "mysigdb_c3_TF_targets", LAB_TABLE)

con <- dbConnect(RMySQL::MySQL(), host = HOST, port = PORT, user = USER, password = PWD,
                 dbname = "reference_categories_db_new")
on.exit(dbDisconnect(con), add = TRUE)
cat("connected to the category database on port", PORT, "\n")

## inspect the lab table read-only (structure + cat_type breakdown) before exporting
cat("\n== structure of", LAB_TABLE, "\n")
print(dbGetQuery(con, sprintf("SHOW COLUMNS FROM `%s`", LAB_TABLE))[, 1:2])
print(dbGetQuery(con, sprintf("SELECT cat_type, COUNT(*) AS n FROM `%s` GROUP BY cat_type", LAB_TABLE)))

gmt_lines <- character(0); index <- list(); stats <- list()
for (tb in collections) {
  q <- sprintf("SELECT cat_id, cat_name, cat_type, cat_item_size, mgi_symbol FROM `%s`", tb)
  d <- tryCatch(dbGetQuery(con, q), error = function(e) { message("skipping ", tb, ": ", e$message); NULL })
  if (is.null(d) || !nrow(d)) { stats[[tb]] <- c(rows = 0, usable = 0); next }
  d$mgi_symbol[is.na(d$mgi_symbol)] <- ""
  genes <- strsplit(gsub("^;", "", d$mgi_symbol), ";", fixed = TRUE)
  genes <- lapply(genes, function(g) unique(trimws(g[nzchar(g) & !is.na(g)])))
  keep  <- lengths(genes) >= 5 & lengths(genes) <= 2000        # fGSEA-usable set sizes
  ## GMT fields are tab separated: strip tabs / newlines from names
  nm <- gsub("[\t\r\n]+", " ", d$cat_name)
  gmt_lines <- c(gmt_lines, vapply(which(keep), function(i)
      paste(c(d$cat_id[i], nm[i], genes[[i]]), collapse = "\t"), ""))
  index[[tb]] <- data.frame(cat_id = d$cat_id[keep], cat_name = nm[keep],
                            cat_type = d$cat_type[keep], collection = tb,
                            n_genes = lengths(genes)[keep], stringsAsFactors = FALSE)
  stats[[tb]] <- c(rows = nrow(d), usable = sum(keep))
  cat(sprintf("%-38s %5d sets, %5d usable (5-2000 mouse genes)\n", tb, nrow(d), sum(keep)))
}
idx <- do.call(rbind, index); rownames(idx) <- NULL
dup <- duplicated(idx$cat_id)
if (any(dup)) { cat(sprintf("WARNING: %d duplicated cat_id dropped\n", sum(dup)))
  gmt_lines <- gmt_lines[!dup]; idx <- idx[!dup, ] }
stopifnot(!any(grepl("[^A-Za-z0-9_.-]", idx$cat_id)))           # cat_ids must be URL safe
gmt <- file.path(OUT, paste0(PROJECT_ID, ".projectGmtFile.gmt"))
writeLines(gmt_lines, gmt)
write.table(idx, file.path(OUT, paste0(PROJECT_ID, ".category_index.tsv")),
            sep = "\t", row.names = FALSE, quote = FALSE)
cat(sprintf("written %s: %d sets over %d collections\n", gmt, length(gmt_lines), length(index)))
jsonlite::write_json(list(date = format(Sys.time(), "%Y-%m-%dT%H:%M:%S"), host = HOST, port = PORT,
                          database = "reference_categories_db_new", collections = names(index),
                          lab_categories_table = LAB_TABLE,
                          sets_per_collection = lapply(stats, as.list),
                          n_sets = length(gmt_lines), min_set_size = 5, max_set_size = 2000,
                          gene_id = "mgi_symbol"),
                     file.path(OUT, "category_export_parameters.json"), auto_unbox = TRUE, pretty = TRUE)
cat("DONE\n")
