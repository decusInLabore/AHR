#!/bin/bash
#SBATCH --job-name=RN19010_ref116
#SBATCH --partition=ncpu
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=02:00:00
#SBATCH --output=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/workdir/reference/logs/%x.%j.out
# Download Ensembl release 116 GRCm39 primary-assembly FASTA + GTF, verify BSD sum checksums against Ensembl CHECKSUMS,
# decompress for nf-core, write a provenance record. Project RN19010 (cluster-first rule).
set -euo pipefail
REF=/nemo/stp/babs/working/boeings/Projects/pachnisv/yuuki.obata/694_bulkRNAseq_enteric_neurons_wt_vs_ahr_ko_RN19010/data/reference/ensembl_116
BASE=https://ftp.ensembl.org/pub/release-116
mkdir -p "$REF"; cd "$REF"
fetch() { for i in 1 2 3 4 5; do curl -fsSL --retry 5 --retry-connrefused --retry-delay 20 -C - -o "$2" "$1" && return 0; sleep $((30*i)); done; return 1; }
curl -fsSL "$BASE/fasta/mus_musculus/dna/CHECKSUMS" -o CHECKSUMS.fasta
curl -fsSL "$BASE/gtf/mus_musculus/CHECKSUMS" -o CHECKSUMS.gtf
FA=Mus_musculus.GRCm39.dna.primary_assembly.fa.gz; GTF=Mus_musculus.GRCm39.116.gtf.gz
fetch "$BASE/fasta/mus_musculus/dna/$FA" "$FA"
fetch "$BASE/gtf/mus_musculus/$GTF" "$GTF"
ok=1
for pair in "$FA CHECKSUMS.fasta" "$GTF CHECKSUMS.gtf"; do
  set -- $pair
  exp=$(awk -v f="$1" '$3==f{print $1" "$2}' "$2"); got=$(sum "$1" | awk '{print $1" "$2}')
  echo "$1 expected [$exp] got [$got]"; [ "$exp" = "$got" ] || ok=0
done
[ $ok -eq 1 ] || { echo "CHECKSUM MISMATCH"; exit 1; }
gunzip -kf "$FA"; gunzip -kf "$GTF"
{ echo "source: $BASE (Ensembl release 116, GRCm39)"; date -Iseconds
   echo "files: $FA $GTF (BSD sum verified against Ensembl CHECKSUMS)"
   grep -m1 '^#!genebuild-last-updated' Mus_musculus.GRCm39.116.gtf || true
   echo "genes in GTF: $(awk '$3=="gene"' Mus_musculus.GRCm39.116.gtf | wc -l)"
   echo "sequences in FASTA: $(grep -c '^>' Mus_musculus.GRCm39.dna.primary_assembly.fa)"; } > REFERENCE_PROVENANCE.txt
cat REFERENCE_PROVENANCE.txt; echo REF_OK
