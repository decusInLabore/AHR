#!/bin/bash
#SBATCH --job-name=RN19010_inputs
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=1
#SBATCH --mem=8G
#SBATCH --time=00:20:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/logs/%x.%j.out
# Input-data record + methods snippet (bulkRNAseq-main-locate-input-data) and count / TPM matrices in design
# order (bulkRNAseq-main-create-design-file, prepare_count_matrix.py). Project RN19010.
set -euo pipefail
module purge; ml Singularity/3.6.4
IMG=/flask/apps/containers/all-singularity-images/r450.python310.ubuntu.22.04.v3.sif
SK=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/claude_skills
run() { singularity exec --cleanenv -B /nemo -B /camp -B /flask "$IMG" "$@"; }
cd /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/nfcore_rnaseq
run python3 $SK/bulkRNAseq-main-locate-input-data/scripts/capture_nfcore_provenance.py --project-id RN19010 \
    --primary /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/fastq --processed /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/nfcore_rnaseq/rnaseq-results --level gene --outdir /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design
run python3 $SK/bulkRNAseq-main-create-design-file/scripts/prepare_count_matrix.py --design /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/scripts/AHR/design/design.table.txt \
    --counts /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/nfcore_rnaseq/rnaseq-results/star_rsem/rsem.merged.gene_counts.tsv --tpm /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/nfcore_rnaseq/rnaseq-results/star_rsem/rsem.merged.gene_tpm.tsv --datadir /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data
head -2 /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/rsem.count.txt | cut -c1-300; wc -l /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/rsem.count.txt /nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/dfTPM.txt; echo INPUTS_OK
