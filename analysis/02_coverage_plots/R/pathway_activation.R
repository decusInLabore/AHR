## pathway_activation.R - per-sample activation of a known transcriptional pathway (e.g. AhR) and nuclei-sort
## purity from bulk RNA-seq (skill bulkRNAseq-coverageplot-pathway-activation). Source it from a chapter or run it
## with Rscript from the module folder (it reads coverage_settings.yaml there). Base R + yaml only.
##
## Readouts written to workdir/<module>/:
##   pathway_genes_per_sample.tsv  normalised counts, log2(norm+1), TPM of receptor, targets and markers per sample
##   pathway_induction.tsv         per target and stratum: mean log2 expression treated vs control, log2FC,
##                                 Welch t p (descriptive), n; joined with the DESeq2 padj when de_tables are given
##   pathway_score.tsv             per sample: mean z-score of the targets (z over all samples) and the score
##                                 relative to the control mean of its stratum
##   sort_purity.tsv               per sample: neuronal / non-neuronal marker scores and reporter reads
suppressPackageStartupMessages(library(yaml))
`%||%` <- function(a, b) if (is.null(a)) b else a

pa_paths <- function(module_dir = ".") {
  md <- normalizePath(module_dir)
  list(project = sub("/scripts/[^/]+/analysis/.*$", "", md),
       repo    = sub("^(.*/scripts/[^/]+)/analysis/.*$", "\\1", md),
       module  = md)
}

## median-of-ratios size factors (DESeq2 definition) on genes expressed in every sample
pa_size_factors <- function(cnt) {
  lg <- log(cnt); keep <- is.finite(rowSums(lg))
  geo <- rowMeans(lg[keep, , drop = FALSE])
  apply(cnt[keep, , drop = FALSE], 2, function(x) exp(stats::median(log(x) - geo)))
}

pa_read_matrix <- function(path, samples) {
  m <- read.delim(path, check.names = FALSE, stringsAsFactors = FALSE)
  idc <- intersect(c("gene_id", "gene_name"), names(m))
  miss <- setdiff(samples, names(m)); if (length(miss)) stop("missing samples in ", path, ": ", paste(miss, collapse = ", "))
  list(ann = m[, idc, drop = FALSE], x = as.matrix(m[, samples]))
}

pa_gene_rows <- function(ann, genes) {
  hit <- match(genes, ann$gene_name)
  if (any(is.na(hit))) warning("not in the count table: ", paste(genes[is.na(hit)], collapse = ", "))
  setNames(hit[!is.na(hit)], genes[!is.na(hit)])
}

pa_run <- function(module_dir = ".", write = TRUE) {
  p <- pa_paths(module_dir)
  cfg <- yaml::read_yaml(file.path(p$module, "coverage_settings.yaml")); pw <- cfg$pathway
  out <- file.path(p$project, "workdir", cfg$module); dir.create(out, showWarnings = FALSE, recursive = TRUE)
  des <- read.delim(file.path(p$repo, "design", "design.table.txt"), stringsAsFactors = FALSE)
  s <- des$sample.id
  cnt <- pa_read_matrix(file.path(p$project, pw$counts %||% "data/rsem.count.txt"), s)
  tpm <- pa_read_matrix(file.path(p$project, pw$tpm %||% "data/dfTPM.txt"), s)
  cx  <- round(cnt$x); sf <- pa_size_factors(cx); norm <- sweep(cx, 2, sf, "/")
  genes <- unique(c(pw$receptor, pw$targets, pw$battery, pw$context_genes, unlist(pw$markers)))
  r <- pa_gene_rows(cnt$ann, genes); rt <- pa_gene_rows(tpm$ann, genes)

  long <- do.call(rbind, lapply(names(r), function(g) data.frame(
    gene = g, role = if (g %in% pw$receptor) "receptor" else if (g %in% pw$targets) "core_target" else
      if (g %in% pw$battery) "battery" else if (g %in% pw$context_genes) "context" else
      names(pw$markers)[vapply(pw$markers, function(v) g %in% v, TRUE)][1],
    sample = s, sample.group = des$sample.group,
    treatment = des[[pw$treatment_factor]], stratum = des[[pw$stratify_by]],
    norm_count = norm[r[[g]], ], log2_norm = log2(norm[r[[g]], ] + 1),
    tpm = if (g %in% names(rt)) tpm$x[rt[[g]], ] else NA_real_, stringsAsFactors = FALSE)))

  ## induction per target x stratum
  ind <- do.call(rbind, lapply(intersect(c(pw$receptor, pw$targets, pw$battery, pw$context_genes), names(r)), function(g) {
    do.call(rbind, lapply(unique(long$stratum), function(st) {
      d <- long[long$gene == g & long$stratum == st, ]; if (!nrow(d)) return(NULL)
      a <- d$log2_norm[d$treatment == pw$treated_level]; b <- d$log2_norm[d$treatment == pw$control_level]
      pv <- if (length(a) > 1 && length(b) > 1 && stats::sd(c(a, b)) > 0) tryCatch(stats::t.test(a, b)$p.value, error = function(e) NA) else NA
      data.frame(gene = g, stratum = st, n_treated = length(a), n_control = length(b),
                 mean_log2_treated = mean(a), mean_log2_control = mean(b), log2FC = mean(a) - mean(b),
                 welch_p = pv)
    }))
  }))
  if (length(pw$de_tables)) {          # stratum -> DE table (path relative to <project>)
    ind$padj_deseq2 <- NA_real_; ind$log2FC_deseq2 <- NA_real_
    for (st in names(pw$de_tables)) {
      dp <- file.path(p$project, pw$de_tables[[st]]); if (!file.exists(dp)) { warning("no DE table ", dp); next }
      de <- read.delim(dp, stringsAsFactors = FALSE)
      gcol <- intersect(c("gene_name", "gene", "symbol"), names(de))[1]
      fcol <- intersect(c("log2FC", "log2FoldChange"), names(de))[1]
      k <- ind$stratum == st; m <- match(ind$gene[k], de[[gcol]])
      ind$padj_deseq2[k] <- de$padj[m]; ind$log2FC_deseq2[k] <- de[[fcol]][m]
    }
  }

  ## pathway score per sample
  tg <- intersect(pw$targets, names(r))
  ## core targets not expressed in this tissue (mean normalised count below min_mean_count) leave the score
  minc <- as.numeric(pw$min_mean_count %||% 10)
  low <- tg[vapply(tg, function(g) mean(norm[r[[g]], ]) < minc, TRUE)]
  if (length(low)) message("score excludes core targets below ", minc, " mean normalised counts: ", paste(low, collapse = ", "))
  tg <- setdiff(tg, low)
  z <- t(scale(t(log2(norm[unlist(r[tg]), , drop = FALSE] + 1))))
  z[!is.finite(z)] <- 0
  sc <- data.frame(sample = s, sample.group = des$sample.group, treatment = des[[pw$treatment_factor]],
                   stratum = des[[pw$stratify_by]], pathway_score = colMeans(z), n_targets = length(tg),
                   score_genes = paste(tg, collapse = ","))
  ctrl_mean <- tapply(sc$pathway_score[sc$treatment == pw$control_level], sc$stratum[sc$treatment == pw$control_level], mean)
  sc$score_vs_control <- sc$pathway_score - ctrl_mean[sc$stratum]

  ## sort purity: marker scores (mean log2 norm of each marker set) + reporter reads if counted
  pur <- data.frame(sample = s, sample.group = des$sample.group, stratum = des[[pw$stratify_by]])
  for (nm in names(pw$markers)) {
    gg <- intersect(pw$markers[[nm]], names(r))
    pur[[paste0("marker_", nm)]] <- if (length(gg)) colMeans(log2(norm[unlist(r[gg]), , drop = FALSE] + 1)) else NA_real_
  }
  tgf <- file.path(out, "transgene_reads.tsv")
  if (file.exists(tgf)) {
    tr <- read.delim(tgf); m <- match(s, tr$sample)
    pur$reporter_reads <- tr$transgene_reads[m]; pur$unmapped_reads <- tr$unmapped_reads[m]
    pur$reporter_per_million_unmapped <- 1e6 * pur$reporter_reads / pur$unmapped_reads
    pur$reporter_reads_normalised <- tr$transgene_reads_normalised[m]
  }

  res <- list(genes = long, induction = ind, score = sc, purity = pur, size_factors = sf)
  if (write) {
    w <- function(x, f) write.table(x, file.path(out, f), sep = "\t", quote = FALSE, row.names = FALSE)
    w(long, "pathway_genes_per_sample.tsv"); w(ind, "pathway_induction.tsv"); w(sc, "pathway_score.tsv"); w(pur, "sort_purity.tsv")
    cat("PATHWAY OK:", length(tg), "targets,", nrow(sc), "samples ->", out, "\n")
  }
  invisible(res)
}

if (sys.nframe() == 0) pa_run(".")
