# bulkRNAseq-prep-create-design-file-from-GEO

GEO sample records -> reviewed design base sheet: varying characteristics become `f_*` factors, groups are checked
against factor combinations, contrasts are explicit (or proposed), legacy facility ids are merged, and a summary is
shown to the analyst for approval before `bulkRNAseq-main-create-design-file` writes the design files.
General module, reusable in any project. Rules: `SKILL.md`.

| file | purpose |
|---|---|
| `scripts/geo_design_review.py` | `<GSE>.geo_samples.tsv` -> `<GSE>.geo_design_review.tsv` + `.md` summary |
| `templates/value_map.json.template` | level-name map |
| `templates/comparisons.json.template` | explicit contrasts |
| `examples/` | the GSE140292 files of project RN19010 |

    python3 scripts/geo_design_review.py --geo <project>/data/fastq/GSE140292.geo_samples.tsv \
        --out <repo>/design/GSE140292.geo_design_review.tsv --value-map ... --comparisons ... --legacy ...
