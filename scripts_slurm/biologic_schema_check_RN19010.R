## Read-only: which schemas hold the tables of the known Pachnis-lab experiments, and what is in vp_lab_categories.
suppressPackageStartupMessages({ library(DBI); library(RMySQL); library(jsonlite) })
P <- Sys.getenv("RN_PROJECT")
source(file.path(P, "scripts/AHR/config/local_connection.R"))
settings <- rn_overlay_connection(jsonlite::read_json(file.path(P, "scripts/AHR/design/RN19010.analysis.settings.json"), simplifyVector = TRUE), file.path(P, "scripts/AHR"))
s <- settings$biologic
PWD <- rn_db_password(settings)
q <- function(db, sql) { con <- dbConnect(RMySQL::MySQL(), host = s$db_host, port = as.integer(s$db_port), user = s$db_user,
  password = PWD, dbname = db); on.exit(dbDisconnect(con)); dbGetQuery(con, sql) }
cat("== schemas holding tables of the Pachnis experiments\n")
print(q("information_schema", "SELECT TABLE_SCHEMA, COUNT(*) n_tables, GROUP_CONCAT(DISTINCT SUBSTRING_INDEX(TABLE_NAME,'_',1)) experiments FROM TABLES WHERE TABLE_NAME REGEXP '^(RN22151|RN23051|RN23380|RN23011|RN19010)_' GROUP BY TABLE_SCHEMA"))
cat("== experiments of the Pachnis lab and the schema named in their settings\n")
print(q("operational", "SELECT e.id, e.experiment_code, e.lab FROM experiments e WHERE e.lab LIKE '%achnis%' OR e.experiment_code='RN19010'"))
cat("== vp_lab_categories: size and sample of category names\n")
print(q("reference_categories_db_new", "SELECT COUNT(*) n FROM vp_lab_categories"))
print(q("reference_categories_db_new", "SELECT cat_id, LEFT(cat_name,90) cat_name FROM vp_lab_categories WHERE cat_name REGEXP 'Obata|Pachnis|enteric|glia|RN2|vpl' LIMIT 15"))
