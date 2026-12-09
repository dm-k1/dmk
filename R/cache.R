#' Cache the result of a slow step
#'
#' @description
#' `cached()` runs a block of code once and saves its value to
#' `<dir>/<name>.rds`. Later calls read the value from that file instead of
#' running the code again, until something the code depends on changes. A
#' fresh R session, or a notebook cell where only the plot changed, then
#' does not rerun the analysis.
#'
#' As in the targets package, the dependencies are found by reading the
#' code (with codetools). The saved value is reused only while all of
#' these are unchanged:
#'
#' * the code itself (comments and layout are ignored);
#' * the values of the variables it uses;
#' * the code of the functions it calls, and of the functions those call;
#' * the versions of the packages whose functions it uses;
#' * the random number generator kind, the `mc.cores` option and the R
#'   version;
#' * the random number state, if the code does not call [set.seed()];
#' * `extra`: anything else, such as [tools::md5sum()] of an input file.
#'
#' When the value is computed again, a message names the parts that
#' changed.
#'
#' @details
#' * The printed output, messages and warnings of the code are saved with
#'   the value and shown again when it is loaded: first the output, then
#'   the messages and warnings, not interleaved.
#' * Variables assigned inside the braces stay there, and plots drawn
#'   inside them are not saved.
#' * Set the seed inside the braces. The random number state after the code
#'   is saved and restored on loading, so later code gets the same random
#'   numbers either way.
#' * Give each step its own `name`: two steps with one name keep replacing
#'   each other's file.
#' * Names used as column names (non-standard evaluation, as in [subset()])
#'   count as variables if a variable with that name exists. Leave them out
#'   with `skip`.
#' * The cache folder can hold row-level data: keep it out of version
#'   control and shared folders.
#'
#' The idea combines depcache (hashing code with its dependencies), xfun's
#' `cache_rds()` (named files, `rerun`) and targets (following functions).
#'
#' @param name Name of the step, used as the file name. Must be unique
#'   within `dir`.
#' @param expr Code to run, usually a block in braces.
#' @param rerun If `TRUE`, run the code even if a saved value is up to date.
#'   Deleting the file has the same effect.
#' @param skip Names in the code that are not dependencies, such as column
#'   names used with non-standard evaluation.
#' @param extra Any other value the result depends on. The step reruns when
#'   it changes.
#' @param dir Folder for the cache files. Defaults to the `dmk.cache_dir`
#'   option, or `"cache"`.
#' @return The value of `expr`, computed or loaded.
#' @family caching
#' @export
#' @examples
#' dir <- file.path(tempdir(), "dmk-cache-example")
#' slow_mean <- function(x) {
#'   Sys.sleep(1)
#'   mean(x)
#' }
#' x <- 1:10
#'
#' # computed and saved
#' cached("mean_x", slow_mean(x), dir = dir)
#' # loaded from the file
#' cached("mean_x", slow_mean(x), dir = dir)
#' # x changed: computed again
#' x <- 1:20
#' cached("mean_x", slow_mean(x), dir = dir)
#'
#' unlink(dir, recursive = TRUE)
cached <- function(
  name,
  expr,
  rerun = FALSE,
  skip = NULL,
  extra = NULL,
  dir = getOption("dmk.cache_dir", "cache")
) {
  check_string(name, "name")
  check_string(dir, "dir")
  code <- substitute(expr)
  env <- parent.frame()
  file <- file.path(dir, paste0(name, ".rds"))
  fingerprint <- code_fingerprint(code, env, skip)
  fingerprint$extra <- rlang::hash(extra)

  # an unreadable file (e.g. from an older R version) counts as no file
  saved <- NULL
  if (file.exists(file)) {
    saved <- tryCatch(readRDS(file), error = function(e) NULL)
  }
  if (!rerun && !is.null(saved)) {
    changed <- changed_parts(saved$fingerprint, fingerprint)
    if (length(changed) == 0) {
      restore_seed(saved$seed)
      computed <- format(saved$time, "%Y-%m-%d %H:%M") # nolint: object_usage_linter. Used in the message.
      took <- saved$duration
      cli::cli_inform(
        "{name}: loaded from cache (computed {computed}, took {took})."
      )
      replay(saved$output, saved$conditions)
      return(saved$value)
    }
    cli::cli_inform("{name}: rerun, changed: {changed}.")
  }

  start <- Sys.time()
  # show the output while the code runs and keep a copy (split = TRUE),
  # and keep the messages and warnings without stopping them
  kept <- new.env()
  kept$conditions <- list()
  keep <- function(condition) {
    kept$conditions[[length(kept$conditions) + 1]] <- condition
  }
  output <- withCallingHandlers(
    utils::capture.output(
      value <- eval(code, new.env(parent = env)),
      split = TRUE
    ),
    message = keep,
    warning = keep
  )
  took <- format(round(Sys.time() - start, 1))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  saved <- list(
    value = value,
    fingerprint = fingerprint,
    seed = get0(".Random.seed", envir = globalenv()),
    time = start,
    duration = took,
    output = output,
    conditions = kept$conditions
  )
  # write to a temporary file first, so an interrupted save leaves no
  # broken cache file behind
  temporary <- tempfile(tmpdir = dir, fileext = ".rds")
  saveRDS(saved, temporary)
  file.rename(temporary, file)
  cli::cli_inform("{name}: computed (took {took}).")
  value
}

# One hash per part the code depends on, named after that part
code_fingerprint <- function(code, env, skip) {
  settings <- list(RNGkind(), getOption("mc.cores"), R.version.string)
  parts <- list(
    "the code" = rlang::hash(deparse(code)),
    settings = rlang::hash(settings)
  )
  # without set.seed() in the code, its random numbers depend on the
  # random number state before it
  if (!"set.seed" %in% all.names(code)) {
    seed <- get0(".Random.seed", envir = globalenv())
    parts[["random number state"]] <- rlang::hash(seed)
  }
  wrapper <- function() NULL # the code as a function, for codetools
  body(wrapper) <- code
  environment(wrapper) <- env
  seen <- new.env() # names already handled, so each is hashed once
  for (name in skip) {
    assign(name, TRUE, envir = seen)
  }
  parts <- c(parts, dependencies(wrapper, seen))
  parts[!duplicated(names(parts))] # packages are found more than once
}

# Variables and functions used by a function, followed into the functions
# it calls; functions from packages count by their package version.
# Names not found (e.g. column names in subset()) are left out.
dependencies <- function(fn, seen) {
  parts <- list()
  for (package in used_packages(fn)) {
    parts[[paste("package", package)]] <- package_version_of(package)
  }
  for (name in codetools::findGlobals(fn)) {
    if (exists(name, envir = seen, inherits = FALSE)) {
      next
    }
    assign(name, TRUE, envir = seen)
    if (!exists(name, envir = environment(fn))) {
      next
    }
    value <- get(name, envir = environment(fn))
    package <- function_package(value)
    if (!is.null(package)) {
      parts[[paste("package", package)]] <- package_version_of(package)
    } else if (is.function(value)) {
      parts[[name]] <- rlang::hash(deparse(value))
      parts <- c(parts, dependencies(value, seen))
    } else {
      parts[[name]] <- rlang::hash(value)
    }
  }
  parts
}

# Packages named with :: or ::: in a function's code
used_packages <- function(fn) {
  text <- paste(deparse(fn), collapse = "\n")
  pattern <- "[[:alnum:].]+(?=:::?)"
  found <- regmatches(text, gregexpr(pattern, text, perl = TRUE))[[1]]
  found <- unique(found)
  installed <- vapply(found, function(p) nzchar(system.file(package = p)), NA)
  found[installed]
}

# Package a function comes from, NULL if it is not a function from one
function_package <- function(value) {
  if (is.primitive(value)) {
    return("base")
  }
  if (!is.function(value)) {
    return(NULL)
  }
  # Only functions defined directly in a namespace count as package code:
  # functions made in a script or test can sit in an environment whose
  # top level is a namespace too.
  home <- environment(value)
  if (!is.null(home) && isNamespace(home)) getNamespaceName(home) else NULL
}

package_version_of <- function(package) {
  as.character(utils::packageVersion(package))
}

# Names of the parts that differ between two fingerprints
changed_parts <- function(old, new) {
  names <- union(names(old), names(new))
  names[!mapply(identical, old[names], new[names])]
}

# Show the kept output, then the kept messages and warnings
replay <- function(output, conditions) {
  if (length(output) > 0) {
    cat(output, sep = "\n")
  }
  for (condition in conditions) {
    if (inherits(condition, "warning")) {
      warning(conditionMessage(condition), call. = FALSE)
    } else {
      message(conditionMessage(condition), appendLF = FALSE)
    }
  }
}

restore_seed <- function(seed) {
  if (!is.null(seed)) {
    assign(".Random.seed", seed, envir = globalenv()) # nolint: object_name_linter.
  }
}
