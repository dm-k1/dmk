# ---
# repo: dm-k1/dmk
# file: standalone-cache.R
# last-updated: 2026-12-09
# license: https://opensource.org/license/mit
# imports: [cli, codetools, rlang, utils]
# dependencies: [standalone-checks.R]
# ---
#
# Copyright (c) 2026 Diemithry Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "cache"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-09:
# * First release: cached().
#
# nocov start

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
  fingerprint <- cache_fingerprint(code, env, skip)
  fingerprint$extra <- rlang::hash(extra)

  # an unreadable file (e.g. from an older R version) counts as no file
  saved <- NULL
  if (file.exists(file)) {
    saved <- tryCatch(readRDS(file), error = function(e) NULL)
  }
  if (!rerun && !is.null(saved)) {
    changed <- cache_changed(saved$fingerprint, fingerprint)
    if (length(changed) == 0) {
      cache_restore_seed(saved$seed)
      computed <- format(saved$time, "%Y-%m-%d %H:%M") # nolint: object_usage_linter. Used in the message.
      took <- saved$duration
      cli::cli_inform(
        "{name}: loaded from cache (computed {computed}, took {took})."
      )
      cache_replay(saved$output, saved$conditions)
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
cache_fingerprint <- function(code, env, skip) {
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
  parts <- c(parts, cache_dependencies(wrapper, seen))
  parts[!duplicated(names(parts))] # packages are found more than once
}

# Variables and functions used by a function, followed into the functions
# it calls; functions from packages count by their package version.
# Names not found (e.g. column names in subset()) are left out.
cache_dependencies <- function(fn, seen) {
  parts <- list()
  for (package in cache_used_packages(fn)) {
    parts[[paste("package", package)]] <- cache_package_version(package)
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
    package <- cache_function_package(value)
    if (!is.null(package)) {
      parts[[paste("package", package)]] <- cache_package_version(package)
    } else if (is.function(value)) {
      parts[[name]] <- rlang::hash(deparse(value))
      parts <- c(parts, cache_dependencies(value, seen))
    } else {
      parts[[name]] <- rlang::hash(value)
    }
  }
  parts
}

# Packages named with :: or ::: in a function's code
cache_used_packages <- function(fn) {
  text <- paste(deparse(fn), collapse = "\n")
  pattern <- "[[:alnum:].]+(?=:::?)"
  found <- regmatches(text, gregexpr(pattern, text, perl = TRUE))[[1]]
  found <- unique(found)
  installed <- vapply(found, function(p) nzchar(system.file(package = p)), NA)
  found[installed]
}

# Package a function comes from, NULL if it is not a function from one
cache_function_package <- function(value) {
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

cache_package_version <- function(package) {
  as.character(utils::packageVersion(package))
}

# Names of the parts that differ between two fingerprints
cache_changed <- function(old, new) {
  names <- union(names(old), names(new))
  names[!mapply(identical, old[names], new[names])]
}

# Show the kept output, then the kept messages and warnings
cache_replay <- function(output, conditions) {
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

cache_restore_seed <- function(seed) {
  if (!is.null(seed)) {
    assign(".Random.seed", seed, envir = globalenv()) # nolint: object_name_linter.
  }
}

# nocov end
