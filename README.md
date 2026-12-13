# AHR - bulk RNA-seq re-analysis of enteric neurons treated with an AhR agonist (project RN19010)

Stand-alone re-analysis of the published bulk nuclear RNA-seq **GEO GSE140292** (SubSeries of GSE140293):
colonic myenteric neuronal (eGFP-KASH+) and non-neuronal (eGFP-KASH-) nuclei from C57BL/6 SPF mice treated with the
aryl hydrocarbon receptor (AhR) agonist 3-methylcholanthrene or corn oil, n = 4 per group, 16 single-end 76 bp
libraries (HiSeq 4000; public FASTQs downsampled by the submitter to 25 M reads each).

Publication: Obata Y et al. *Neuronal programming by microbiota regulates intestinal physiology.*
Nature 578, 284-289 (2020). doi:10.1038/s41586-020-1975-8

Pachnis lab (Yuuki Obata) - Bioinformatics & Biostatistics, The Francis Crick Institute (Stefan Boeing).

| folder | content |
|---|---|
| `claude_skills/` | the skill modules that govern every analysis step (start with `RN19010-project-conventions`) |
| `design/` | GEO review sheet, approved design table, model table, metadata, colour sheet, nf-core samplesheet |
| `scripts_slurm/` | Slurm job scripts (all data steps run on the Crick HPC) |
| `analysis/` | report books (Quarto + Jupyter), one numbered folder per analysis |

Comparisons (`design/model.table.txt`): `comp_1` Neuron AhR agonist vs control, `comp_2` non-neuronal AhR agonist
vs control, `comp_3` neuronal vs non-neuronal (control), `comp_4` neuronal vs non-neuronal (agonist); LRT over cell
type and over treatment.

Data and results stay outside the repository in the project folder (`data/`, `workdir/`, `html_local/`, `envs/`).
