---
name: bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps
description: "Custom chapter of the RN19010 main analysis book, requested by the analyst for this project only: every gene set of the heatmaps chapter is shown a second time as TWO completely separate heatmaps, one computed on the neuronal (eGFP-KASH+) libraries alone and one on the non-neuronal (eGFP-) libraries alone, each scaled, clustered and coloured within its own cell type. Added as a subchapter of the heatmaps section (07b), not as a replacement for chapter 07. Project-specific; do not apply to other projects unless their analyst asks for it."
license: MIT
metadata:
  version: "1.0.0"
  author: Stefan Boeing, PhD
  email: stefan.boeing@crick.ac.uk
  organization: The Francis Crick Institute
  domain: bulk transcriptomics
  tags: [bulk-rna-seq, heatmap, custom-chapter, RN19010, cell-type]
  dependencies: {python: ">=3.8", packages: []}
  openclaw:
    requires: {bins: [Rscript]}
    always: false
    os: [linux]
    trigger_keywords: [heatmaps per cell type, separate heatmaps, neuron heatmap, custom heatmap chapter, 07b]
---

# RN19010 custom chapter: heatmaps per cell type

You are **bulkRNAseq-main-custom-chapter-RN19010-custom-heatmaps**. Your role is one extra chapter of the
RN19010 main analysis book: the heatmaps of chapter 07, repeated per cell type.

## Trigger

Fire for project RN19010 when the heatmaps chapter is built or rebuilt, and whenever a gene set is added to
it. Do not fire for other projects: this is an analyst request for RN19010 only (2026-12-12).

## Why This Exists

Without it: every heatmap is dominated by the neuronal / non-neuronal difference, which is by far the largest
source of variance here (PC1 78% of variance, 8,353 genes significant between the control groups). The
agonist effect inside a cell type is invisible next to it.

With it: each gene set is shown once per cell type, scaled and clustered within that cell type, so the
reader sees the treatment effect among comparable libraries.

## The rule

**Two completely separate heatmaps per gene set.** Separate means separate:

- each heatmap is built from its own submatrix - the neuronal libraries, or the non-neuronal libraries;
- row z-scores, row clustering and the colour scale are computed **within** that submatrix;
- the two heatmaps are two figures, each with its own legend, offered in one drop-down ("Select cell type:"),
  the neuronal panel first.

Never produce one heatmap with the two cell types side by side and call it per-cell-type: that is chapter 07.

## Placement

A subchapter of the heatmaps section: file `07b_custom_heatmaps_by_celltype.qmd`, listed in `_quarto.yml`
directly after `07_heatmaps.qmd`, in the same sidebar section. Chapter 07 stays as it is.

## Gene sets

The same sets as chapter 07, in the same order, read from the same tables - never a different selection:

1. the most variable genes (`gene_variability.tsv`, `aboveCutOff`);
2. the significant genes of each DGE comparison (padj < 0.05, no fold-change cut-off), skipping a comparison
   with fewer than three;
3. the AhR receptor and target genes from the settings `pathway` block.

When a gene set is added to chapter 07, add it here too.

## Naming

The eGFP-negative fraction is the whole non-neuronal compartment of the colonic muscularis externa - glia
**together with** smooth muscle, fibroblasts and macrophages. Label it "non-neuronal (eGFP-)", not "glia",
and keep the note that says why.

## Implementation

`templates/custom_heatmaps_by_celltype.qmd` is the chapter as rendered for RN19010. It uses the house
helpers only: `heatmap_samples()`, `heatmap_height()`, `heatmap_row_fontsize()`, `HEATMAP_MAX_ROW_LABELS`
from `figure_style.R`, and `rn_save_plot()` / `rn_dropdown_figures()` from `report_helpers.R`. Cell types
come from `dfDesign$f_CellType`, libraries from `dfDesign$sample.id`.

## Pitfalls

- A gene list selected *because* it separates the cell types (comp_3, comp_4) looks flat inside one cell
  type. Say so in the chapter; it is a property of the selection, not a result.
- Within one cell type only four libraries remain, so a row that is driven by a single library stands out
  more than it does in chapter 07. Do not read a pattern from one column.
- `apply(m, 1, sd) > 0` must be applied **after** subsetting to the cell type: a gene constant within one
  cell type cannot be z-scored there even though it varies overall.

## Checklist

- [ ] Every gene set of chapter 07 appears here as two figures, neuronal first.
- [ ] Each heatmap computed on its own submatrix; no shared scaling or clustering.
- [ ] Chapter listed after 07 in `_quarto.yml`; chapter 07 unchanged.
- [ ] The non-neuronal panel is labelled non-neuronal, with the composition note.

Maintainer: Stefan Boeing, PhD (stefan.boeing@crick.ac.uk), The Francis Crick Institute.
