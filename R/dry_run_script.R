# Code: R/standalone-dmk-dry-run.R (also copied into projects as a standalone
# file). Documentation only here.

#' Try a script without its slow functions
#'
#' @description
#' Runs an R script from start to end, with quick stand-ins for the functions
#' that take long, such as a fit with Stan. So a mistake after the slow step
#' shows up in seconds, and not after hours.
#'
#' The script runs in a temporary copy of the project and in a new R session.
#' What it writes in the project ends up in the copy, which is deleted, and
#' nothing in your workspace can help it by accident.
#'
#' @details
#' It stops at the first error, and says at which line. It also warns when the
#' script reads a column that a data frame does not have with `$`: that gives
#' `NULL` instead of an error, so the script goes on with nothing.
#'
#' It does not test the functions that you replace, and the numbers mean
#' nothing. A stand-in is useful only when it has the form of the real result:
#' the same names, columns and types. The surest way is to run the real
#' function once on something small, save the result with [saveRDS()], and give
#' that: `replace = list(slow_fit = readRDS("slow_fit.rds"))`. Save it again
#' when the function changes.
#'
#' Other things to know:
#'
#' * A path outside the project is not redirected: what the script writes
#'   there is really written, and what it does on the internet really happens.
#'   Paths outside the project that are written out in the script are named
#'   before it starts.
#' * A stand-in replaces a function in the script and in the files that it
#'   sources, also when called as `package::f()`. It does not replace the calls
#'   that packages make themselves.
#' * The new session uses the packages of this session. It does not read
#'   `.Rprofile`, and does not copy `.git`, `renv`, `.RData` and the like.
#'
#' Use [missing_functions()] and [script_problems()] first: these need no
#' stand-ins.
#'
#' @param file Path of the script.
#' @param replace A named list: the names of the functions to replace, each with
#'   a function to use instead, or a value to return. A stand-in that is a
#'   function must not need anything from your workspace.
#' @param project The folder that the script belongs to. It is copied, and the
#'   script runs in it.
#' @param leave_out Files and folders of the project, as paths in it, that are
#'   not copied. More than 1 GB is refused.
#' @param seconds Stop when the script takes longer than this.
#' @param show Show what the script prints?
#' @return How often each stand-in was called, invisibly. It is an error when
#'   the script stops.
#' @family code checks
#' @name dry_run_script
#' @usage
#' dry_run_script(
#'   file,
#'   replace = list(),
#'   project = ".",
#'   leave_out = character(),
#'   seconds = 300,
#'   show = FALSE
#' )
#' @export
#' @examplesIf rlang::is_installed("callr")
#' project <- tempfile("project-")
#' dir.create(project)
#' script <- file.path(project, "analysis.R")
#' writeLines(c(
#'   "slow_fit <- function(x) {",
#'   "  Sys.sleep(3600)",
#'   "  data.frame(estimate = mean(x))",
#'   "}",
#'   "fit <- slow_fit(mtcars$mpg)",
#'   "write.csv(fit[, 'estimate'], 'estimate.csv')"
#' ), script)
#' dry_run_script(
#'   script,
#'   replace = list(slow_fit = data.frame(estimate = 1)),
#'   project = project
#' )
NULL
