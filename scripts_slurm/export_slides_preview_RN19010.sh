#!/bin/bash
#SBATCH --job-name=RN19010_slides
#SBATCH --partition=ncpu
#SBATCH --account=u_babs
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=00:45:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Pinned LibreOffice image (same digest as the house image, copied and checksum-verified), then the slide
# export (skill bulkRNAseq-publish-powerpoint-presentation-on-biologic). MODE=preview|publish.
set -euo pipefail
SIF=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/envs/libreoffice/gotenberg_9.11.1-libreoffice.sif
EXPECT=ad3ae964a5585ef90e1c4b48148a8893e642ba324ef90603550301a3bf8a6915
mkdir -p /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/envs/libreoffice
if [ ! -s "$SIF" ]; then SRC=$(python3 -c 'import json;print(json.load(open("/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/config/local_connection.json"))["libreoffice_sif_source"])'); cp "$SRC" "$SIF"; fi   # verified copy, source path in the git-ignored local config
GOT=$(sha256sum "$SIF" | cut -d' ' -f1)
[ "$GOT" = "$EXPECT" ] || { echo "image checksum mismatch: $GOT"; exit 1; }
cat > /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/envs/libreoffice/libreoffice_image.json <<J
{"image": "gotenberg/gotenberg:9.11.1-libreoffice", "pulled_from": "docker://gotenberg/gotenberg@sha256:e33b622c3bdea412eed6790d4e9cf0c63aa356157703409f9052a6b11ca6e08f", "sif": "$SIF", "sif_sha256": "$GOT", "copied_from": "house image of an earlier project, identical digest, sha256 verified", "libreoffice_version": "LibreOffice 26.8.3.1 680(Build:1)", "copied_on": "$(date +%F)", "purpose": "headless pptx -> pdf for the slide export"}
J
if [ "${MODE:-preview}" = "preview" ]; then OUT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/03_presentation/preview/slides; else OUT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/presentations/slides; fi
PROJECT=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010 PPTX=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/presentations/RN19010.result.summary.pptx OUT=$OUT bash /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills/bulkRNAseq-publish-powerpoint-presentation-on-biologic/scripts/export_slides.sbatch
ls $OUT
