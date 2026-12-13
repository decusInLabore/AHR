## local_connection.R - institute and machine details live in config/local_connection.json, which is
## git-ignored, and are overlaid on the settings record at run time. The public repository only carries
## config/local_connection.example.json. Source this file, then call rn_overlay_connection(settings, repo_dir).
rn_local_connection <- function(repo_dir, required = TRUE) {
  f <- file.path(repo_dir, "config", "local_connection.json")
  if (!file.exists(f)) {
    if (required) stop("missing ", f, ": copy config/local_connection.example.json to it and fill it in (not versioned)")
    return(NULL)
  }
  jsonlite::read_json(f, simplifyVector = TRUE)
}
rn_overlay_connection <- function(settings, repo_dir, required = TRUE) {
  lc <- rn_local_connection(repo_dir, required = required)
  if (is.null(lc)) return(settings)
  for (k in c("db_host", "db_port", "db_user", "pwd_file")) settings$biologic[[k]] <- lc[[k]]
  settings
}
## the house database password, read from the file named in the local config; never printed or written out
rn_db_password <- function(settings) {
  f <- settings$biologic$pwd_file
  if (is.null(f) || !file.exists(f)) stop("password file not configured - see config/local_connection.json")
  trimws(readLines(f, warn = FALSE)[1])
}
