#!/bin/bash
#SBATCH --job-name=RN19010_cov_renv
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=02:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# renv library of analysis/02_coverage_plots restored from its own renv.lock (shared renv cache, symlinks).
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
MOD=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/analysis/02_coverage_plots
LIB=$MOD/renv/library/R-4.5/x86_64-pc-linux-gnu
module purge; ml Singularity/3.6.4
mkdir -p "$PROJECT/workdir/tmp"; cd "$MOD"
CACHE_ROOT=/nemo/stp/babs/working/boeings/Projects/reference_data/renv/cache
mkdir -p "$LIB"
singularity exec --cleanenv -B /nemo -B /camp -B /flask \
  --env R_LIBS_USER="$LIB",MOD="$MOD",TMPDIR="$PROJECT/workdir/tmp",RENV_CONFIG_PAK_ENABLED=FALSE,RENV_PATHS_CACHE="$CACHE_ROOT",RENV_PATHS_PREFIX_AUTO=FALSE,RENV_CONFIG_CACHE_SYMLINKS=TRUE,PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/opt/conda/bin \
  "$IMAGE" Rscript -e '
    lib <- Sys.getenv("R_LIBS_USER"); mod <- Sys.getenv("MOD"); .libPaths(c(lib, .Library)); options(Ncpus = 8)
    renv::restore(project = mod, library = lib, lockfile = file.path(mod, "renv.lock"), prompt = FALSE, clean = FALSE)
    for (p in c("Rsamtools","GenomicAlignments","rtracklayer","Biostrings","yaml","ggplot2","data.table"))
      cat(sprintf("%-18s %s\n", p, tryCatch(as.character(packageVersion(p, lib.loc = lib)), error = function(e) "MISSING")))
    suppressMessages({library(Rsamtools, lib.loc = lib); library(GenomicAlignments, lib.loc = lib); library(Biostrings, lib.loc = lib)}); cat("RENV OK\n")'
