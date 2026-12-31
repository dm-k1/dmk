# ---
# repo: dm-k1/dmk
# file: standalone-dmk-permutation.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://opensource.org/license/mit
# imports: [cli, parallel, rlang, stats]
# dependencies: [standalone-dmk-checks.R]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with
# usethis::use_standalone("dm-k1/dmk", "dmk-permutation"), or download the file
# into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-29:
# * permute_groups() leaves out rows of other groups. Before, their values ended
#   up in the two groups that were compared. A missing label is an error.
# * permute_groups() stops when a row has no stratum: it was never shuffled.
# * perm_p() gives NA for a missing observed value, not the smallest p-value.
# * permute_groups() has an argument `cores`, by default still the option
#   mc.cores.
# * permute_groups() gives the same for the same seed on any number of cores.
# * perm_p() counts a permutation that equals the observed value but for a
#   rounding error. Before, the p-value could be too low.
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
  levels = NULL,
  cores = getOption("mc.cores", 1L)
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
  check_count(cores, "cores")
  if (anyNA(data[[group]])) {
    cli::cli_abort(c(
      "The {.arg group} column must not have missing values: those rows could be in either group.",
      i = "Remove those rows first."
    ))
  }
  levels <- perm_choose_levels(data[[group]], levels)

  # only the two groups: a row of another group must not get one of their labels
  data <- data[data[[group]] %in% levels, , drop = FALSE]
  labels <- data[[group]]
  strata <- if (!is.null(strata)) data[[strata]]
  if (anyNA(strata)) {
    cli::cli_abort(
      "The {.arg strata} column must not have missing values: those rows cannot be shuffled."
    )
  }
  extra <- list(...) # `...` cannot be used inside the function below

  # Everything random is decided here, not in the workers, so the result does
  # not depend on the number of cores
  shuffles <- lapply(seq_len(n_perm), function(i) {
    perm_shuffle_labels(labels, strata)
  })
  seeds <- sample.int(.Machine$integer.max, n_perm) # for a random `statistic`
  random_state <- get(".Random.seed", envir = globalenv())
  on.exit(assign(".Random.seed", random_state, envir = globalenv())) # nolint: object_name_linter.

  one_permutation <- function(i) {
    # Each worker uses one core: functions such as psych::polychoric
    # would otherwise fork again (cores x cores processes)
    old <- options(mc.cores = 1L)
    on.exit(options(old))
    set.seed(seeds[i])
    shuffled <- shuffles[[i]]
    first <- data[shuffled %in% levels[1], , drop = FALSE]
    second <- data[shuffled %in% levels[2], , drop = FALSE]
    tryCatch(
      do.call(statistic, c(list(first, second), extra)),
      error = function(e) NULL
    )
  }
  permuted <- parallel::mclapply(
    seq_len(n_perm),
    one_permutation,
    # mclapply cannot fork on Windows
    mc.cores = if (.Platform$OS.type == "windows") 1L else cores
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

# The two labels to compare: those asked for, or the only two there are
perm_choose_levels <- function(
  labels,
  levels = NULL,
  call = rlang::caller_env()
) {
  present <- if (is.factor(labels)) {
    levels(droplevels(labels))
  } else {
    sort(unique(labels))
  }
  if (is.null(levels)) {
    if (length(present) != 2) {
      cli::cli_abort(
        c(
          "{.arg group} must have two groups to compare, not {length(present)}.",
          i = "Choose two with {.arg levels}."
        ),
        call = call
      )
    }
    return(present)
  }
  if (length(unique(levels)) != 2 || !all(levels %in% present)) {
    cli::cli_abort(
      c(
        "{.arg levels} must be two different groups in {.arg group}.",
        x = "You gave {.val {levels}}.",
        i = "The groups are {.val {present}}."
      ),
      call = call
    )
  }
  levels
}

# The labels in a random order; with strata, only within each stratum
perm_shuffle_labels <- function(labels, strata = NULL) {
  rows <- seq_along(labels)
  blocks <- if (is.null(strata)) {
    list(rows)
  } else {
    split(rows, strata, drop = TRUE)
  }
  for (block in blocks) {
    labels[block] <- labels[block][sample.int(length(block))]
  }
  labels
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
  margin <- perm_rounding_margin(observed, by_statistic)
  below <- rowSums(by_statistic <= observed + margin, na.rm = TRUE)
  beyond <- rowSums(abs(by_statistic) >= abs(observed) - margin, na.rm = TRUE)
  valid <- rowSums(!is.na(by_statistic)) # permutations that gave a value
  lower <- rep_len(lower, length(observed))
  extreme <- ifelse(lower, below, beyond)
  p <- (extreme + 1) / (valid + 1)
  p[is.na(observed)] <- NA
  names(p) <- names(observed)
  p
}

# How far two values can be apart and still be the same but for rounding, one
# per statistic. It follows the size of the values: the observed one, or the
# middle permuted one when the observed one is about zero.
perm_rounding_margin <- function(observed, by_statistic) {
  typical <- apply(abs(by_statistic), 1, stats::median, na.rm = TRUE)
  margin <- 1e-8 * pmax(abs(observed), typical, na.rm = TRUE)
  ifelse(is.finite(margin), margin, 0)
}

# nocov end
