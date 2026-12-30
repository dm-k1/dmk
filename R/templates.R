#' Start an APA paper with Quarto
#'
#' Copies the bundled `apa-paper` template into `path`: a `_quarto.yml` with
#' the format settings, `paper.qmd`, `_setup.qmd` (table and figure defaults),
#' `references.bib`, an example chapter and a `.gitignore`. Then it installs
#' the apaquarto extension with `quarto add wjschne/apaquarto`, so the
#' extension is never copied by hand from another project.
#'
#' See `howto/quarto.md` in the dmk repository for why the template looks
#' like this. The template needs the apa7, flextable and ggplot2 packages
#' to render.
#'
#' @param path Folder to put the files in. Created if missing.
#' @param overwrite Replace files that already exist? If `FALSE`, the
#'   function stops and lists them, before it copies anything.
#' @param add_extension Run `quarto add wjschne/apaquarto` in `path`? Needs
#'   Quarto on the `PATH` and an internet connection.
#' @return `path`, invisibly.
#' @family templates
#' @export
#' @examplesIf interactive()
#' use_apa_paper(file.path(tempdir(), "my-paper"), add_extension = FALSE)
use_apa_paper <- function(path = ".", overwrite = FALSE, add_extension = TRUE) {
  template <- system.file("templates", "apa-paper", package = "dmk")
  if (!nzchar(template)) {
    cli::cli_abort("Can't find the bundled {.file apa-paper} template.")
  }

  # Dotfiles are stored as dot-<name>, so R CMD build keeps them.
  files <- list.files(template, recursive = TRUE, all.files = TRUE)
  names_out <- sub("(^|/)dot-", "\\1.", files)
  targets <- file.path(path, names_out)

  existing <- names_out[file.exists(targets)]
  if (!overwrite && length(existing) > 0) {
    cli::cli_abort(c(
      "Can't overwrite existing files in {.path {path}}.",
      "x" = "Already there: {.file {existing}}.",
      "i" = "Use {.code overwrite = TRUE} to replace them."
    ))
  }

  if (add_extension && !nzchar(Sys.which("quarto"))) {
    cli::cli_abort(c(
      "Can't find Quarto on the {.envvar PATH}.",
      "i" = "Install it from {.url https://quarto.org/docs/get-started/}, or use {.code add_extension = FALSE}."
    ))
  }

  for (dir in unique(dirname(targets))) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  copied <- file.copy(file.path(template, files), targets, overwrite = TRUE)
  if (!all(copied)) {
    cli::cli_abort("Could not write {.file {targets[!copied]}}.")
  }
  bullets <- rlang::set_names(
    paste0("{.file ", names_out, "}"),
    rep("*", length(names_out))
  )
  cli::cli_inform(c(
    "v" = "Created {length(names_out)} file{?s} in {.path {path}}:",
    bullets
  ))

  if (add_extension) {
    old <- setwd(path)
    on.exit(setwd(old), add = TRUE)
    status <- system2(
      Sys.which("quarto"),
      c("add", "wjschne/apaquarto", "--no-prompt"),
      stdout = FALSE,
      stderr = FALSE
    )
    if (!identical(status, 0L)) {
      cli::cli_warn(c(
        "{.code quarto add wjschne/apaquarto} failed.",
        "i" = "Run it yourself in {.path {path}}."
      ))
    } else {
      cli::cli_inform(c("v" = "Added the apaquarto extension."))
    }
  }

  invisible(path)
}
