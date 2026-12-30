# Code: R/standalone-dmk-permutation.R (also copied into projects as a
# standalone file). Documentation only here.

#' Shuffle group labels and compute a statistic on each split
#'
#' @description
#' Builds a permutation distribution for a two-group comparison. The labels
#' in `group` are shuffled `n_perm` times, and each time the data are split
#' into the rows labelled with the first and the second level, and
#' `statistic(first, second, ...)` is computed on the two parts.
#'
#' The permutations run in parallel over `cores` cores with
#' [parallel::mclapply()] (one core on Windows). With [set.seed()] before the
#' call, the results are the same on any number of cores.
#'
#' @param data A data frame.
#' @param group Name of the column with the group labels. It must not have
#'   missing values.
#' @param statistic A function that takes the two groups' rows as its first
#'   two arguments and returns a number or a named numeric vector (one
#'   value per statistic).
#' @param ... Further arguments passed to `statistic`.
#' @param n_perm Number of permutations.
#' @param strata Optional name of a column. If given, labels are shuffled
#'   only within each of its groups, so every split keeps the observed
#'   number of rows per label in each stratum. It must not have missing values.
#' @param levels The two labels to compare, in order. Defaults to the levels
#'   of `group` if it is a factor, otherwise its sorted unique values. Rows
#'   of other groups are left out.
#' @param cores Number of cores. Defaults to the `mc.cores` option, or 1.
#' @return A matrix with one row per permutation and one column per value
#'   that `statistic` returns. Permutations where `statistic` fails are
#'   dropped, with a warning saying how many.
#' @seealso [perm_p()] to turn the result into p-values.
#' @family permutation tests
#' @name permute_groups
#' @usage
#' permute_groups(
#'   data,
#'   group,
#'   statistic,
#'   ...,
#'   n_perm = 1000,
#'   strata = NULL,
#'   levels = NULL,
#'   cores = getOption("mc.cores", 1L)
#' )
#' @export
#' @examples
#' mean_gap <- function(first, second) mean(second$mpg) - mean(first$mpg)
#' observed <- mean_gap(mtcars[mtcars$am == 0, ], mtcars[mtcars$am == 1, ])
#'
#' set.seed(1)
#' permuted <- permute_groups(mtcars, "am", mean_gap, n_perm = 200)
#' perm_p(observed, permuted)
NULL

#' Permutation p-values
#'
#' @description
#' Computes p-values from a permutation distribution as
#' \eqn{(k + 1) / (n + 1)}, where \eqn{k} is the number of permuted values at
#' least as extreme as the observed one and \eqn{n} the number of
#' permutations (Phipson & Smyth, 2010). Counting the observed data as one
#' of the permutations keeps the p-value above zero. Values that differ only
#' by a rounding error count as equal.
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
#' @return A numeric vector of p-values, named like `observed`; `NA` where
#'   `observed` is missing.
#' @references Phipson, B., & Smyth, G. K. (2010). Permutation p-values
#'   should never be zero: Calculating exact p-values when permutations are
#'   randomly drawn. *Statistical Applications in Genetics and Molecular
#'   Biology, 9*(1). \doi{10.2202/1544-6115.1585}
#' @seealso [permute_groups()] to build the permutation distribution.
#' @family permutation tests
#' @name perm_p
#' @usage perm_p(observed, permuted, lower = FALSE)
#' @export
#' @examples
#' set.seed(1)
#' permuted <- matrix(rnorm(2000), ncol = 2, dimnames = list(NULL, c("a", "b")))
#' perm_p(c(a = 0.1, b = 2.5), permuted)
#' perm_p(c(a = 0.1, b = -2.5), permuted, lower = TRUE)
NULL
