# bulkRNAseq-run-GEO-bulkRNAseq-study

Bracket module above the four leader modules: asks the analyst for the study record (GEO accession(s), project
folder and id, GitHub repository, organism / release, design, optional stages), then runs the stages
S0 intake -> S1 project set-up -> S2 GEO download + design -> S3 nf-core/rnaseq -> S4 main analysis book ->
S5 coverage book -> S6 pathway / TF activity book -> S7 bioLOGIC website (optional) -> S8 deck (optional) ->
S9 delivery (optional) -> S10 close.

- All compute as Slurm jobs on the local cluster.
- Every stage ends with ledger row, leak check, commit and push (`templates/stage_commit.sh`).
- Templates: `study_intake.template.yaml`, `study_progress.template.tsv`, `stage_commit.sh`.
- Example: RN19010 (`examples/`).
