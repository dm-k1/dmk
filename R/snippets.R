#' Install the dmk RStudio snippets
#'
#' Copies the bundled `r.snippets` file into RStudio's snippets directory.
#' If a different `r.snippets` already exists there, it is first saved as
#' `r.snippets.bak`.
#'
#' @return The path of the installed file, invisibly.
#' @family editor helpers
#' @export
#' @examplesIf interactive()
#' install_snippets()
install_snippets <- function() {
  src <- system.file("rstudio", "r.snippets", package = "dmk")
  if (!nzchar(src)) {
    cli::cli_abort("Can't find the bundled {.file r.snippets} file.")
  }

  dir <- rstudio_snippets_dir()
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  dest <- file.path(dir, "r.snippets")

  if (file.exists(dest) && !identical(read_raw(dest), read_raw(src))) {
    backup <- paste0(dest, ".bak")
    file.copy(dest, backup, overwrite = TRUE)
    cli::cli_inform("Existing snippets backed up to {.file {backup}}.")
  }

  file.copy(src, dest, overwrite = TRUE)
  cli::cli_inform(c("v" = "Installed snippets to {.file {dest}}."))
  invisible(dest)
}

read_raw <- function(path) {
  readBin(path, what = "raw", n = file.size(path))
}

rstudio_snippets_dir <- function() {
  override <- Sys.getenv("DMK_SNIPPETS_DIR", unset = "")
  if (nzchar(override)) {
    return(override)
  }
  if (.Platform$OS.type == "windows") {
    file.path(Sys.getenv("APPDATA"), "RStudio", "snippets")
  } else {
    path.expand("~/.config/rstudio/snippets")
  }
}
