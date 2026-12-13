#!/bin/bash
#SBATCH --job-name=RN19010_deck
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=00:30:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Result-summary deck (skill bulkRNAseq-powerpoint-presentation): number checks, build, editability audit.
set -euo pipefail
mkdir -p /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/presentations /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/03_presentation
/camp/home/boeings/.claude-science/conda/envs/python/bin/python /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-powerpoint-presentation/scripts/build_presentation.py /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/analysis/03_presentation/RN19010.presentation_spec.yaml
