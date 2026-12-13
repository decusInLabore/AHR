# general-create-project-conventions

Orchestration guide for starting a project with the `general-*` modules (folder, HPC, environment, style, process
map), porting and neutralising the skill modules, keeping institute details out of the repository with the local
connection config (`config/local_connection.json` git-ignored, example JSON tracked, `config/local_connection.R`
helpers), the leak check before every push, public bioLOGIC rules, and writing the project's
`<id>-project-conventions` skill (required sections and house-rule checklist). No analysis code of its own.

| file | purpose |
|---|---|
| `SKILL.md` | component modules, set-up workflow, connection config, leak check, public rules, conventions-skill contents, transfer checklist |
| `templates/leak_check.sh` | pre-push scan of index, untracked files, full history, commit messages, office files and images against the local `leak_check_pattern` and connection values; prints file names and counts only |
