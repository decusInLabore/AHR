## Read-only lookup of the bioLOGIC records the RN19010 website and enrichment steps need.
## SELECT / SHOW statements only. The password is read from the house file and never printed.
suppressPackageStartupMessages({ library(DBI); library(RMySQL); library(jsonlite) })
P <- Sys.getenv("RN_PROJECT")
source(file.path(P, "scripts/AHR/config/local_connection.R"))
settings <- rn_overlay_connection(jsonlite::read_json(file.path(P, "scripts/AHR/design/RN19010.analysis.settings.json"), simplifyVector = TRUE), file.path(P, "scripts/AHR"))
s <- settings$biologic
PWD <- rn_db_password(settings)
q <- function(db, sql) { con <- dbConnect(RMySQL::MySQL(), host = s$db_host, port = as.integer(s$db_port), user = s$db_user, password = PWD, dbname = db)
  on.exit(dbDisconnect(con)); tryCatch(dbGetQuery(con, sql), error = function(e) data.frame(error = conditionMessage(e))) }
out <- file.path(P, "workdir/02_biologic_website/lookup"); dir.create(out, recursive = TRUE, showWarnings = FALSE)
w <- function(x, f) { write.table(x, file.path(out, f), sep = "\t", row.names = FALSE, quote = FALSE); cat("==", f, nrow(x), "rows\n"); print(head(x, 40)) }
w(q("information_schema", "SELECT SCHEMA_NAME FROM SCHEMATA"), "schemas.tsv")
w(q("reference_categories_db_new", "SHOW TABLES"), "category_tables.tsv")
w(q("reference_categories_db_new", "SELECT cat_type, COUNT(*) n FROM reference_categories_db_new GROUP BY cat_type"), "cat_types.tsv")
w(q("operational", "SHOW TABLES"), "operational_tables.tsv")
w(q("operational", "SELECT * FROM projects WHERE name LIKE '%achnis%' OR lab LIKE '%achnis%' OR name LIKE '%AHR%' OR name LIKE '%neuron%'"), "pachnis_projects.tsv")
w(q("operational", "SELECT * FROM experiments WHERE lab LIKE '%achnis%' OR experiment_code LIKE 'RN19010%' OR experiment_code LIKE '%p292%'"), "pachnis_experiments.tsv")
w(q("operational", "SELECT id, email, name FROM users WHERE email LIKE '%achnis%' OR email LIKE '%obata%' OR email LIKE '%boeing%'"), "users.tsv")
