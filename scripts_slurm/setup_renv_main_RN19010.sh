#!/bin/bash
#SBATCH --job-name=RN19010_renv_main
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=8
#SBATCH --mem=32G
#SBATCH --time=02:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Restore the R library of analysis/01_main_analysis from its own renv.lock (skill general-reproducible-analysis-environment).
# Library = renv/library/R-4.5/x86_64-pc-linux-gnu in the book folder; every package a SYMLINK into the shared
# institute renv cache (no platform prefix). Nothing is copied from another project.
set -euo pipefail
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010
IMAGE=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
CACHE_ROOT=/nemo/stp/babs/working/boeings/Projects/reference_data/renv/cache
MOD=$PROJECT/scripts/AHR/analysis/01_main_analysis
LIB=$MOD/renv/library/R-4.5/x86_64-pc-linux-gnu
mkdir -p "$LIB" "$PROJECT/workdir/tmp"
module purge; ml Singularity/3.6.4
singularity exec --cleanenv -B /nemo -B /camp -B /flask \
  --env R_LIBS_USER="$LIB",MOD="$MOD",TMPDIR="$PROJECT/workdir/tmp",RENV_CONFIG_PAK_ENABLED=FALSE,RENV_PATHS_CACHE="$CACHE_ROOT",RENV_PATHS_PREFIX_AUTO=FALSE,RENV_CONFIG_CACHE_SYMLINKS=TRUE,PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/opt/conda/bin \
  "$IMAGE" Rscript -e '
    lib <- Sys.getenv("R_LIBS_USER"); mod <- Sys.getenv("MOD"); setwd(mod)
    .libPaths(c(lib, .Library)); options(Ncpus = 8)
    cat("renv cache:", renv::paths$cache(), "\n")
    renv::restore(project = mod, library = lib, lockfile = file.path(mod, "renv.lock"), prompt = FALSE, clean = FALSE)
    l <- Sys.readlink(file.path(lib, list.files(lib)))
    cat("library entries:", length(l), " symlinks into cache:", sum(nzchar(l)), "\n")
    for (p in c("DESeq2", "apeglm", "ggplot2", "ComplexHeatmap", "fgsea", "DT", "openxlsx", "IRkernel"))
      cat(sprintf("%-16s %s\n", p, tryCatch(as.character(packageVersion(p, lib.loc = lib)), error = function(e) "MISSING")))
    suppressMessages(library(DESeq2, lib.loc = lib)); cat("RENV OK\n")'
