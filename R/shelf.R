universe_url <- function() {
  getOption("dmk.universe", "https://dm-k1.r-universe.dev")
}

parse_universe <- function(x) {
  empty <- data.frame(
    package = character(),
    version = character(),
    title = character(),
    url = character(),
    stringsAsFactors = FALSE
  )
  if (is.null(x) || length(x) == 0) {
    return(empty)
  }
  if (!is.data.frame(x)) {
    x <- lapply(x, as.list)
  } else {
    x <- lapply(seq_len(nrow(x)), function(i) as.list(x[i, , drop = FALSE]))
  }
  field <- function(rec, name) {
    val <- rec[[name]]
    if (is.null(val) || length(val) == 0 || is.na(val[[1]])) {
      NA_character_
    } else {
      as.character(val[[1]])
    }
  }
  data.frame(
    package = vapply(x, field, character(1), name = "Package"),
    version = vapply(x, field, character(1), name = "Version"),
    title = vapply(x, field, character(1), name = "Title"),
    url = vapply(x, field, character(1), name = "RemoteUrl"),
    stringsAsFactors = FALSE
  )
}

#' List the packages in an R-universe
#'
#' Queries the R-universe API for the packages published there.
#'
#' @param universe URL of the R-universe. Defaults to
#'   `getOption("dmk.universe")`, or <https://dm-k1.r-universe.dev>.
#' @return A data frame with columns `package`, `version`, `title`, `url`.
#' @family shelf
#' @export
#' @examplesIf interactive()
#' my_packages()
my_packages <- function(universe = universe_url()) {
  rlang::check_installed("jsonlite")
  x <- jsonlite::fromJSON(paste0(universe, "/api/packages"))
  parse_universe(x)
}

#' Install packages from an R-universe
#'
#' @param packages Character vector of package names. If `NULL`, all packages
#'   in the universe are installed.
#' @param universe URL of the R-universe.
#' @param ... Passed to [utils::install.packages()].
#' @return Called for its side effect; returns `NULL` invisibly.
#' @family shelf
#' @export
#' @examplesIf interactive()
#' install_my_packages("dmk")
install_my_packages <- function(
  packages = NULL,
  universe = universe_url(),
  ...
) {
  if (is.null(packages)) {
    packages <- my_packages(universe)$package
  }
  utils::install.packages(
    packages,
    repos = c(universe, getOption("repos")),
    ...
  )
  invisible(NULL)
}
