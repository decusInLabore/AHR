#!/usr/bin/env bash
# run_geo_download_GSE140292.sh - project RN19010: submit the GSE140292 FASTQ download (skill bulkRNAseq-prep-GEO-download)
# From the Claude Science sandbox:
#   ssh -o BatchMode=yes <user>@<login node> "bash /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/scripts_slurm/run_geo_download_GSE140292.sh"
export GSE=GSE140292
export OUTDIR=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/fastq
export SKILL_SCRIPTS=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-prep-GEO-download/scripts
export LOGDIR=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/geo_download/logs
export ACCOUNT=u_babs
export PARALLEL=8
bash "$SKILL_SCRIPTS/run_geo_download.sh"
