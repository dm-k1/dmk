#' Shuffle group labels and compute a statistic on each split
#'
#' @description
#' Builds a permutation distribution for a two-group comparison. The labels
#' in `group` are shuffled `n_perm` times, and each time the data are split
#' into the rows labelled with the first and the second level, and
#' `statistic(first, second, ...)` is computed on the two parts.
#'
#' The permutations run in parallel over `getOption("mc.cores")` cores with
#' [parallel::mclapply()] (one core on Windows). For reproducible results
#' in parallel, use `RNGkind("L'Ecuyer-CMRG")` and [set.seed()] before the
#' call.
#'
#' @param data A data frame.
#' @param group Name of the column with the group labels.
#' @param statistic A function that takes the two groups' rows as its first
#'   two arguments and returns a number or a named numeric vector (one
#'   value per statistic).
#' @param ... Further arguments passed to `statistic`.
#' @param n_perm Number of permutations.
#' @param strata Optional name of a column. If given, labels are shuffled
#'   only within each of its groups, so every split keeps the observed
#'   number of rows per label in each stratum.
#' @param levels The two labels to compare, in order. Defaults to the levels
#'   of `group` if it is a factor, otherwise its sorted unique values.
#' @return A matrix with one row per permutation and one column per value
#'   that `statistic` returns. Permutations where `statistic` fails are
#'   dropped, with a warning saying how many.
#' @seealso [perm_p()] to turn the result into p-values.
#' @family permutation tests
#' @export
#' @examples
#' mean_gap <- function(first, second) mean(second$mpg) - mean(first$mpg)
#' observed <- mean_gap(mtcars[mtcars$am == 0, ], mtcars[mtcars$am == 1, ])
#'
#' set.seed(1)
#' permuted <- permute_groups(mtcars, "am", mean_gap, n_perm = 200)
#' perm_p(observed, permuted)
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

#' Permutation p-values
#'
#' @description
#' Computes p-values from a permutation distribution as
#' \eqn{(k + 1) / (n + 1)}, where \eqn{k} is the number of permuted values at
#' least as extreme as the observed one and \eqn{n} the number of
#' permutations (Phipson & Smyth, 2010). Counting the observed data as one
#' of the permutations keeps the p-value above zero.
#'
#' @param observed The observed statistic: a number, or a named numeric
#'   vector with one value per statistic.
#' @param permuted The permuted statistics: a numeric vector (one
#'   statistic), or a matrix with one row per permutation and one column
#'   per statistic, such as [permute_groups()] returns. Missing values are
#'   left out of that statistic's \eqn{n}.
#' @param lower `FALSE` (the default) for a two-sided test that counts
#'   permuted values whose absolute value is at or above the observed
#'   absolute value; this assumes the statistic is centred on zero under
#'   the null hypothesis, such as a difference between groups. `TRUE` for a
#'   one-sided test that counts permuted values at or below the observed
#'   one. One value for all statistics, or one per statistic.
#' @return A numeric vector of p-values, named like `observed`.
#' @references Phipson, B., & Smyth, G. K. (2010). Permutation p-values
#'   should never be zero: Calculating exact p-values when permutations are
#'   randomly drawn. *Statistical Applications in Genetics and Molecular
#'   Biology, 9*(1). \doi{10.2202/1544-6115.1585}
#' @seealso [permute_groups()] to build the permutation distribution.
#' @family permutation tests
#' @export
#' @examples
#' set.seed(1)
#' permuted <- matrix(rnorm(2000), ncol = 2, dimnames = list(NULL, c("a", "b")))
#' perm_p(c(a = 0.1, b = 2.5), permuted)
#' perm_p(c(a = 0.1, b = -2.5), permuted, lower = TRUE)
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

check_column <- function(data, column, arg, call = rlang::caller_env()) {
  check_string(column, arg, call = call)
  if (!column %in% names(data)) {
    cli::cli_abort(
      "Column {.val {column}} (from {.arg {arg}}) is not in {.arg data}.",
      call = call
    )
  }
}
