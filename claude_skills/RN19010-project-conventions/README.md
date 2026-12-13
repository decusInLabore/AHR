# RN19010-project-conventions

House rules / project skill for project RN19010: stand-alone re-analysis of GEO GSE140292 (bulk nuclear RNA-seq of
colonic myenteric neuronal and non-neuronal nuclei, AhR agonist 3MC vs corn oil; Obata et al. 2020, Nature 578:284).
Load at the start of every conversation in this project.

Content = project rules (plan first, confirm with the analyst, **cluster first: every data step is a Slurm job**)
+ the bulk RNA-seq base approach for this project (design table, contrasts `comp_1`..`comp_4`, LRT_CellType /
LRT_Treatment, naming, output paths) + the list of skill modules to follow + the decisions still open. Rules: `SKILL.md`.

| file | purpose |
|---|---|
| `SKILL.md` | the rules |
| `scripts/design_txt_to_yaml.py` | converts `design/design.table.txt` into the design yaml + sample sheet |
| `templates/design.yaml.template` | design file layout (values to confirm are marked `ASK`) |
| `templates/samples.csv.template` | sample sheet layout |
| `templates/analysis_section.qmd.template` | skeleton of an analysis section |
| `examples/` | RN19010 design yaml and sample sheet generated from the approved design table |
