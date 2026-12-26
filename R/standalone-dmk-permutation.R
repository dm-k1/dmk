# ---
# repo: dm-k1/dmk
# file: standalone-dmk-permutation.R
# version: 0.6.0.9000
# last-updated: 2026-12-09
# license: https://opensource.org/license/mit
# imports: [cli, parallel, rlang]
# dependencies: [standalone-dmk-checks.R]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "dmk-permutation"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-09:
# * First release: permute_groups(), perm_p().
#
# nocov start

permute_groups <- function(
  data,
  group,
  statistic,
  ...,
  n_perm = 1000,
  strata = NULL,
  levels = NULL
) {
  if (!is.data.frame(data)) {
    cli::cli_abort("{.arg data} must be a data frame.")
  }
  check_column(data, group, "group")
  if (!is.null(strata)) {
    check_column(data, strata, "strata")
  }
  statistic <- rlang::as_function(statistic)
  check_count(n_perm, "n_perm")
  labels <- data[[group]]
  if (is.null(levels)) {
    levels <- if (is.factor(labels)) {
      levels(droplevels(labels))
    } else {
      sort(unique(labels))
    }
  }
  if (length(levels) != 2 || anyNA(levels)) {
    cli::cli_abort(
      "{.arg group} must have exactly two levels to compare, not {length(levels)}.",
      i = "Choose two with {.arg levels}."
    )
  }
  extra <- list(...) # `...` cannot be used inside the function below
  rows <- seq_len(nrow(data))
  groups <- if (is.null(strata)) {
    list(rows)
  } else {
    split(rows, data[[strata]], drop = TRUE)
  }
  # mclapply cannot fork on Windows
  cores <- if (.Platform$OS.type == "windows") 1L else getOption("mc.cores", 1L)

  permuted <- parallel::mclapply(
    seq_len(n_perm),
    function(i) {
      # Each worker uses one core: functions such as psych::polychoric
      # would otherwise fork again (cores x cores processes)
      old <- options(mc.cores = 1L)
      on.exit(options(old))
      shuffled <- labels
      for (g in groups) {
        shuffled[g] <- shuffled[g][sample.int(length(g))]
      }
      halves <- list(
        data[shuffled %in% levels[1], , drop = FALSE],
        data[shuffled %in% levels[2], , drop = FALSE]
      )
      tryCatch(do.call(statistic, c(halves, extra)), error = function(e) NULL)
    },
    mc.cores = cores
  )
  failed <- vapply(permuted, is.null, NA)
  if (all(failed)) {
    cli::cli_abort("{.arg statistic} failed on every permutation.")
  }
  if (any(failed)) {
    cli::cli_warn(
      "{.arg statistic} failed on {sum(failed)} of {n_perm} permutations, which were dropped."
    )
  }
  do.call(rbind, permuted[!failed])
}

perm_p <- function(observed, permuted, lower = FALSE) {
  if (!is.numeric(observed) || length(observed) == 0) {
    cli::cli_abort("{.arg observed} must be a numeric vector.")
  }
  if (is.null(dim(permuted))) {
    permuted <- matrix(permuted, ncol = 1)
  }
  if (!is.numeric(permuted) || ncol(permuted) != length(observed)) {
    cli::cli_abort(
      "{.arg permuted} must have one numeric column per value of {.arg observed}."
    )
  }
  if (
    !is.logical(lower) ||
      anyNA(lower) ||
      !length(lower) %in% c(1, length(observed))
  ) {
    cli::cli_abort(
      "{.arg lower} must be `TRUE` or `FALSE`, once or once per statistic."
    )
  }
  by_statistic <- t(permuted) # one row per statistic
  below <- rowSums(by_statistic <= observed, na.rm = TRUE)
  beyond <- rowSums(abs(by_statistic) >= abs(observed), na.rm = TRUE)
  valid <- rowSums(!is.na(by_statistic)) # permutations that gave a value
  lower <- rep_len(lower, length(observed))
  extreme <- ifelse(lower, below, beyond)
  p <- (extreme + 1) / (valid + 1)
  names(p) <- names(observed)
  p
}

# nocov end
