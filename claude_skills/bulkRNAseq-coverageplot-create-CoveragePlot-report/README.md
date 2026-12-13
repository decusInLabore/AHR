# bulkRNAseq-coverageplot-create-CoveragePlot-report

Orchestration guide for the coverage book (`analysis/<NN>_coverage_plots/`): gene list and library block, module
renv, per-gene coverage from the BAMs, the pathway-activation add-on (treatment designs, used in RN19010) or the
knockout-efficiency add-on (conditional-knockout designs), chapters, two-pass Slurm render, check, bioLOGIC tab and
Report text, live check, delivery. Gives the RN19010 runner of every step, order constraints, library-type rules and
a transfer checklist. No code of its own; rules live in `bulkRNAseq-coverageplot-preprocessing`,
`bulkRNAseq-coverageplot-plotting`, `bulkRNAseq-coverageplot-pathway-activation`,
`bulkRNAseq-coverageplot-knockout-efficiency` and the house modules.

| file | purpose |
|---|---|
| `SKILL.md` | component modules, prerequisites, step table with runners, book layout, library type, transfer checklist, gotchas |
