# bulkRNAseq-coverageplot-pathway-activation

Per-sample activation of a known pathway (canonical direct targets, pathway score vs stratum controls, receptor
expression) and sort purity (marker sets, reporter-transgene reads among unmapped reads) as an optional chapter set
of the coverage book. Replaces the knockout-efficiency module in projects without a conditional allele
(RN19010: AhR agonist, eGFP-KASH-sorted neuronal nuclei). Rules: `SKILL.md`.

| file | purpose |
|---|---|
| `scripts/pathway_activation.R` | induction, score, purity tables (base R + yaml) |
| `scripts/count_transgene_reads.R` | reporter k-mer reads among unmapped reads (same as in the knockout module) |
| `templates/pathway_settings.yaml` | `pathway:` / `reporter:` blocks for coverage_settings.yaml |
| `templates/run_pathway_activation.sh` | Slurm runner (`STEP=reporter|pathway|all`) |
| `templates/NN_pathway_activation.qmd.template` | chapter skeleton in the fixed order |
| `examples/RN19010.pathway_settings.yaml` | AhR / eGFP-KASH settings of project RN19010 |
| `reference/eGFP_U55762_CDS.fa` | eGFP coding sequence (GenBank U55762, CDS 679..1398) |
