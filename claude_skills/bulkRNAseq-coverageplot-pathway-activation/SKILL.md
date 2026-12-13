---
name: bulkRNAseq-coverageplot-pathway-activation
description: "Optional add-on to the coverage module for treatment experiments: measure, per sample, how strongly a known transcriptional pathway was activated (canonical direct targets of the receptor, e.g. Cyp1a1, Cyp1b1, Ahrr, Tiparp, Nqo1 for AhR), whether the receptor itself is expressed, a per-sample pathway score relative to the controls of the same stratum, coverage tracks of the targets, and - for sorted populations - sort purity from marker gene sets and from reporter-transgene reads (e.g. eGFP-KASH) among the unmapped reads. Deployed as an optional chapter set of the coverage book, switched on by a `pathway:` block in coverage_settings.yaml. Takes the place of bulkRNAseq-coverageplot-knockout-efficiency in projects without a conditional allele."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [pathway-activation, target-engagement, reporter, sort-purity, coverage, bulk-rna-seq, AhR]
  dependencies:
    R: ">=4.3"
    packages: [yaml, Rsamtools, Biostrings]
  openclaw:
    requires:
      bins: [Rscript, sbatch]
    always: false
    os: [linux]
    trigger_keywords: [pathway activation, target engagement, agonist, AhR, Cyp1a1, reporter reads, eGFP-KASH, sort purity]
---

# Pathway activation and sort purity from bulk RNA-seq

## Trigger

Fire when a treatment is expected to switch on a known transcriptional pathway (receptor agonist, ligand, cytokine)
and the analyst wants to know, per sample, whether and how strongly it did - and/or when the samples are sorted
populations marked by a reporter transgene and the sort has to be checked. Needs the coverage module of the project
(`bulkRNAseq-coverageplot-preprocessing`, then `bulkRNAseq-coverageplot-plotting`), the count and TPM tables and,
for the reporter, the BAMs with unmapped reads.
Do not fire for a conditional knockout (use `bulkRNAseq-coverageplot-knockout-efficiency`).

## Why This Exists

The genome-wide DE result says which genes change on average; it does not say whether every treated animal
responded, whether a control was exposed, or whether the sorted fraction is what its label claims. A short panel of
canonical direct targets read per sample, scored against the controls of the same stratum, answers the first two;
marker sets and reporter reads answer the third. In project RN19010 this module replaces the knockout chapter of
the template: there is no Ahr knockout in the data, but there is an AhR agonist and an eGFP-KASH sort.

## Ask first (record the answers in `coverage_settings.yaml`, blocks `pathway:` / `reporter:` - template `templates/pathway_settings.yaml`)

1. The receptor and the list of canonical **direct** targets, with a reference (review or the study itself). Keep
   it short (4-8 genes); never pick targets from this dataset's own DE result (circular).
2. The treatment factor, treated and control levels, and the stratum within which they are compared (cell type,
   tissue, time point).
3. For sorted populations: marker sets for the expected and the contaminating populations, the reporter sequence
   (GenBank CDS into `analysis/<module>/reference/`, accession in the FASTA header) and the stratum expected to carry it.
4. Which DESeq2 comparison belongs to each stratum (`de_tables`), so the chapter can quote the padj next to the
   per-sample numbers.

## Readouts (per sample)

| readout | definition | why |
|---|---|---|
| tiers | `targets` (core, scored), `battery` (reported), `context_genes` (reported; anything selected from this dataset); core targets under `min_mean_count` leave the score | keeps the score specific and non-circular |
| target expression | log2(median-of-ratios normalised count + 1) and TPM of each target | the raw per-sample evidence |
| induction | per target and stratum: mean log2 treated - mean log2 control, Welch t p (descriptive), DESeq2 padj | effect size where it belongs |
| pathway score | mean z-score of the targets over all samples; `score_vs_control` = score - control mean of the stratum | one number per animal; responders vs non-responders, exposed controls |
| receptor | expression of the receptor per group | no receptor, no response - and agonists can down-regulate it |
| marker scores | mean log2 normalised expression of each marker set | purity / contamination of the sorted fractions |
| reporter reads | reads with any k-mer (k = 25, both strands, exact) of the reporter CDS among the **unmapped** reads; per million unmapped and size-factor normalised | the reporter is absent from the genome; the negative fraction should be near 0 |

## Deployment in the coverage book (modular)

1. Append the `pathway:` (and `reporter:`) blocks to `coverage_settings.yaml` (RN19010: `examples/RN19010.pathway_settings.yaml`).
2. Copy `scripts/pathway_activation.R` and `scripts/count_transgene_reads.R` to `analysis/<module>/R/`, the reporter
   FASTA to `analysis/<module>/reference/`.
3. **Run as a Slurm job** (cluster-first rule): `templates/run_pathway_activation.sh` filled in, `STEP=all`
   (reporter counting 30-60 min for ~20 BAMs at 8 cores / 96 GB; the pathway step takes seconds). Outputs in
   `workdir/<module>/`: `transgene_reads.tsv`, `pathway_genes_per_sample.tsv`, `pathway_induction.tsv`,
   `pathway_score.tsv`, `sort_purity.tsv`.
4. Add the chapter `NN_pathway_activation.qmd` (`templates/NN_pathway_activation.qmd.template`) to `_quarto.yml`.
   Without the `pathway:` block none of these files or jobs are needed.
5. Coverage tracks of the receptor and the strongest targets with the coverage plotting module.

## Chapter content (fixed order)

1. How activation is measured (receptor, targets + reference, score formula, strata).
2. Target induction per stratum: per-sample figure by group + induction table with DESeq2 padj (xlsx download).
3. Pathway score per sample; named responders / non-responders; elevated controls flagged.
4. Receptor expression per group.
5. Sort purity: marker scores and reporter reads per sample; samples contradicting their label flagged.
6. Coverage tracks of the receptor and the top targets.
7. Interpretation with numbers computed in the chapter, and the caveats below.

## Caveats (always state)

- The target panel measures **transcriptional** response; it says nothing about ligand dose at the cell or about
  protein. The Welch p is descriptive (n = 4 per group); the inference is the DESeq2 result.
- A mixed (non-neuronal) fraction responds as the sum of its cell types; a change there can be composition as well
  as induction.
- Nuclear RNA (sorted nuclei) carries many unspliced reads; exon-only and gene-level numbers can differ.
- Reporter k-mer counts use unmapped reads only; they are a relative measure. A fusion construct (eGFP-KASH) may
  lack the eGFP stop codon, so the last k-mers never match - harmless for the count.
- GEO re-analyses: FASTQs downsampled by the submitter lower the counts of weak targets; say so.

## Worked example (project RN19010, settings 2026-12-12; not yet run)

AhR agonist 3MC vs corn oil, strata `f_CellType` Neuron / nonNeuron (n = 4 each). Targets from a literature survey
(`examples/RN19010.ahr_target_survey.md`): core (scored) Cyp1a1, Cyp1b1, Ahrr, Tiparp, Cyp1a2 if expressed; AhR-Nrf2
battery (reported) Nqo1, Ugt1a6a, Gsta1; neuron context (reported, circular) Kcnj12; receptor
Ahr, marker sets neuronal / glial / smooth muscle / macrophage, reporter eGFP (U55762 CDS) from
AAV9-CaMKII-eGFP-KASH expected in Neuron only. The script was validated on synthetic counts (Slurm test job,
`workdir/module_tests/pathway_activation/`) before the real data existed.

## Gotchas

- `pathway_activation.R` only runs `pa_run()` by itself under `Rscript R/pathway_activation.R`; when it is `source()`d (as
  the runner and the chapter do) call `pa_run('.')` explicitly.
- Do not use the receptor as an activation readout; ligands can lower it (feedback).
- Targets missing from the count table are dropped with a warning; check the gene symbols against the annotation.
- `stratify_by` must be a design column; use a constant column when there is only one stratum.
- Reporter reads in the negative fraction above background point to sort contamination, mislabelled samples or index
  hopping; flag them, do not drop them silently.

## Safety

Read-only on BAMs and count tables; writes only to `workdir/<module>/` and the module folder.
