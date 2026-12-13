#!/usr/bin/env Rscript
## enrichment_RN19010.R - hypergeometric and fGSEA category enrichment
## (skill bulkRNAseq-main-category-enrichment). Every result row keeps its cat_id, so the report can
## build a bioLOGIC category link from the table alone.
## Outputs: hypergeometric -> workdir/01_main_analysis/enrichment/, fGSEA -> workdir/01_main_analysis/gsea/.
## Significant genes: padj < 0.05 only, no log2FC cut-off (RN19010 open decision 5).
suppressPackageStartupMessages({ library(fgsea); library(jsonlite); library(data.table); library(BiocParallel) })

PROJECT    <- Sys.getenv("RN_PROJECT"); PROJECT_ID <- "RN19010"
REPO_NAME  <- Sys.getenv("RN_REPO", "AHR")
DESIGN     <- file.path(PROJECT, "scripts", REPO_NAME, "design")
WORK       <- file.path(PROJECT, "workdir", "01_main_analysis")
CAT        <- file.path(WORK, "categories"); ENR <- file.path(WORK, "enrichment"); GSEA <- file.path(WORK, "gsea")
dir.create(ENR, recursive = TRUE, showWarnings = FALSE); dir.create(GSEA, recursive = TRUE, showWarnings = FALSE)
NCPU <- as.integer(Sys.getenv("SLURM_CPUS_PER_TASK", "1"))

settings <- jsonlite::read_json(file.path(DESIGN, paste0(PROJECT_ID, ".analysis.settings.json")),
                                simplifyVector = TRUE)
padj_cut <- as.numeric(settings$thresholds$padj)
dfModel  <- read.delim(file.path(DESIGN, "model.table.txt"), stringsAsFactors = FALSE)
dge_rows <- dfModel[dfModel$type == "DGE", ]

pathways <- gmtPathways(file.path(CAT, paste0(PROJECT_ID, ".projectGmtFile.gmt")))
idx <- read.delim(file.path(CAT, paste0(PROJECT_ID, ".category_index.tsv")), stringsAsFactors = FALSE,
                  quote = "", comment.char = "")
cep <- jsonlite::read_json(file.path(CAT, "category_export_parameters.json"), simplifyVector = TRUE)
cat(sprintf("%d categories loaded\n", length(pathways)))
MINSIZE <- 15; MAXSIZE <- 500

annotate <- function(d) {
  m <- match(d$cat_id, idx$cat_id)
  d$cat_name <- idx$cat_name[m]; d$collection <- idx$collection[m]
  d
}

fg_all <- list(); hg_all <- list(); summ <- list()
for (i in seq_len(nrow(dge_rows))) {
  cmpID <- dge_rows$comparisonID[i]; cmp <- dge_rows$comparison[i]
  de <- read.delim(file.path(WORK, "dge", sprintf("%s.%s.dge.tsv", PROJECT_ID, cmpID)),
                   stringsAsFactors = FALSE)
  ## genes tested = padj not NA (DESeq2 independent filtering / outliers set padj NA), as in dge_summary.tsv;
  ## the same genes form the fGSEA ranking and the hypergeometric universe
  de <- de[!is.na(de$gene_name) & nzchar(de$gene_name) & is.finite(de$stat) & !is.na(de$padj), ]
  de <- de[order(-abs(de$stat)), ]; de <- de[!duplicated(de$gene_name), ]

  ## ---- fGSEA ----
  rank_stat <- sort(setNames(de$stat, de$gene_name), decreasing = TRUE)
  rank_lfc  <- setNames(de$log2FoldChange, de$gene_name)
  rank_lfc  <- sort(rank_lfc[is.finite(rank_lfc)], decreasing = TRUE)
  set.seed(42)
  fg <- as.data.frame(fgsea(pathways = pathways, stats = rank_stat, minSize = MINSIZE, maxSize = MAXSIZE,
                            eps = 0, nproc = NCPU))
  set.seed(42)
  fg_lfc <- as.data.frame(fgsea(pathways = pathways, stats = rank_lfc, minSize = MINSIZE, maxSize = MAXSIZE,
                                eps = 0, nproc = NCPU))
  m2 <- match(fg$pathway, fg_lfc$pathway)
  fg$NES_logFC_ranking  <- fg_lfc$NES[m2]
  fg$padj_logFC_ranking <- fg_lfc$padj[m2]
  r_nes <- suppressWarnings(cor(fg$NES, fg$NES_logFC_ranking, use = "complete.obs", method = "spearman"))
  fg$leadingEdge_size <- lengths(fg$leadingEdge)
  fg$leadingEdge <- vapply(fg$leadingEdge, function(x) paste(head(x, 50), collapse = ";"), "")
  names(fg)[names(fg) == "pathway"] <- "cat_id"
  fg <- annotate(fg); fg$comparisonID <- cmpID; fg$comparison <- cmp
  fg <- fg[order(fg$padj, -abs(fg$NES)), ]
  write.table(fg, file.path(GSEA, sprintf("fgsea_%s.tsv", cmpID)), sep = "\t", row.names = FALSE, quote = FALSE)
  fg_all[[cmpID]] <- fg
  n_fg   <- sum(fg$padj < padj_cut, na.rm = TRUE)
  n_fg2  <- sum(fg$padj < 0.01 & abs(fg$NES) > 2, na.rm = TRUE)
  n_lfc  <- sum(fg$padj_logFC_ranking < padj_cut, na.rm = TRUE)
  cat(sprintf("%s fGSEA (Wald stat): %d sets tested, %d padj<%.2f, %d padj<0.01&|NES|>2 | logFC ranking: %d padj<%.2f | Spearman NES stat vs lfc %.2f\n",
              cmpID, nrow(fg), n_fg, padj_cut, n_fg2, n_lfc, padj_cut, r_nes))

  ## ---- hypergeometric test on the significant genes ----
  universe <- de$gene_name
  sig_up   <- de$gene_name[!is.na(de$padj) & de$padj < padj_cut & de$log2FoldChange > 0]
  sig_dn   <- de$gene_name[!is.na(de$padj) & de$padj < padj_cut & de$log2FoldChange < 0]
  inuniv <- lapply(pathways, function(p) intersect(p, universe))
  sizes  <- lengths(inuniv); use <- sizes >= MINSIZE & sizes <= MAXSIZE
  hg_n <- c(up = NA, down = NA, any = NA)
  for (dir in c("up", "down", "any")) {
    genes <- switch(dir, up = sig_up, down = sig_dn, any = c(sig_up, sig_dn))
    if (!length(genes)) {
      cat(sprintf("%s hypergeometric %-4s: no significant genes - no test run\n", cmpID, dir)); next
    }
    ov <- vapply(inuniv[use], function(p) length(intersect(p, genes)), 0L)
    k <- length(genes); N <- length(universe); K <- sizes[use]
    pval <- phyper(ov - 1, K, N - K, k, lower.tail = FALSE)
    d <- data.frame(cat_id = names(inuniv)[use], overlap = ov, set_size = K,
                    n_genes = k, universe = N,
                    expected = k * K / N, fold_enrichment = (ov / k) / (K / N),
                    pvalue = pval, padj = p.adjust(pval, "BH"),
                    direction = dir, comparisonID = cmpID, comparison = cmp,
                    genes = vapply(inuniv[use], function(p) paste(intersect(p, genes), collapse = ";"), ""),
                    stringsAsFactors = FALSE)
    d <- annotate(d); d <- d[d$overlap > 0, ]; d <- d[order(d$pvalue), ]
    write.table(d, file.path(ENR, sprintf("hypergeometric_%s_%s.tsv", cmpID, dir)),
                sep = "\t", row.names = FALSE, quote = FALSE)
    hg_all[[paste(cmpID, dir)]] <- d
    hg_n[dir] <- sum(d$padj < padj_cut, na.rm = TRUE)
    cat(sprintf("%s hypergeometric %-4s: %d genes, %d sets tested, %d with padj < %.2f\n",
                cmpID, dir, k, sum(use), hg_n[dir], padj_cut))
  }
  summ[[cmpID]] <- data.frame(comparisonID = cmpID, comparison = cmp, genes_ranked = length(rank_stat),
      sig_up = length(sig_up), sig_down = length(sig_dn), hg_sets_tested = sum(use),
      hg_sig_up = hg_n["up"], hg_sig_down = hg_n["down"], hg_sig_any = hg_n["any"],
      gsea_sets_tested = nrow(fg), gsea_sig = n_fg, gsea_sig_strict = n_fg2,
      gsea_sig_logFC_ranking = n_lfc, spearman_NES_stat_vs_logFC = round(r_nes, 3))
}
print(warnings()); summ <- do.call(rbind, summ); rownames(summ) <- NULL
write.table(summ, file.path(ENR, "enrichment_summary.tsv"), sep = "\t", row.names = FALSE, quote = FALSE)
print(summ)

saveRDS(hg_all, file.path(ENR, "hypergeometric_results.rds"))
saveRDS(fg_all, file.path(GSEA, "fgsea_results.rds"))
par <- list(date = format(Sys.time(), "%Y-%m-%dT%H:%M:%S"),
            fgsea_version = as.character(packageVersion("fgsea")),
            n_categories = length(pathways), collections = cep$collections,
            min_set_size = MINSIZE, max_set_size = MAXSIZE, padj = padj_cut, log2fc_cutoff = "none",
            ranking = "DESeq2 Wald statistic, decreasing; shrunken log2FC ranking kept as a comparison column",
            seed = 42, contrasts = dge_rows$comparisonID,
            lrt = "not run: the LRT has no direction and no Wald statistic to rank on",
            hypergeometric_universe = "genes tested in that comparison (padj not NA after DESeq2 independent filtering) with a gene symbol; duplicated symbols collapsed to the gene with the largest |Wald statistic|",
            hypergeometric_gene_lists = "padj < 0.05, split by sign of log2FC (up, down) and combined (any); no log2FC cut-off")
jsonlite::write_json(par, file.path(ENR, "enrichment_parameters.json"), auto_unbox = TRUE, pretty = TRUE)
jsonlite::write_json(par, file.path(GSEA, "enrichment_parameters.json"), auto_unbox = TRUE, pretty = TRUE)
writeLines(capture.output(sessionInfo()), file.path(ENR, "enrichment_sessionInfo.txt"))
print(warnings())
cat("DONE\n")
