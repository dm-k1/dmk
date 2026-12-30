# Code: R/standalone-dmk-parallel-analysis.R (also copied into projects as a
# standalone file). Documentation only here.

#' Parallel analysis with any correlation function
#'
#' @description
#' Horn's (1965) parallel analysis for the number of principal components,
#' as [psych::fa.parallel()] does it with `fa = "pc"` and `sim = FALSE`, but
#' with the correlations computed by a function you pass in. Use
#' [stats::cor()] for Pearson correlations, or something like
#' `function(x) psych::polychoric(x)$rho` for ordinal items.
#'
#' The observed eigenvalues are compared with those of `n_iter` resampled
#' data sets, in which each column is drawn with replacement on its own, so
#' the columns are unrelated but keep their own distribution. A resampled
#' data set whose correlations have missing values is drawn again.
#'
#' With [set.seed()] before the call, the result is the same on any number of
#' cores, and equals that of `psych::fa.parallel()` when no data set is drawn
#' again. That is for a `cor` that does not use random numbers itself. The
#' option `mc.cores` is 1 inside the workers, so a correlation function that
#' forks itself does not fork again.
#'
#' Adapted from psych 2.6.5 (William Revelle), so this function and its
#' standalone file are GPL (>= 2).
#'
#' @param x A data frame or matrix with one column per item.
#' @param cor A function (or a formula, see [rlang::as_function()]) that
#'   takes data like `x` and returns its correlation matrix.
#' @param n_iter Number of resampled data sets.
#' @param quant The quantile of the resampled eigenvalues that an observed
#'   eigenvalue must exceed.
#' @param max_tries How often a resampled data set is drawn again when its
#'   correlations have missing values, before giving up.
#' @param cores Number of cores. Runs in parallel with
#'   [parallel::mclapply()]; on Windows always on one core.
#' @return A list, with names as in [psych::fa.parallel()]:
#'   * `pc.values`: the observed eigenvalues.
#'   * `pc.simr`: the mean resampled eigenvalues.
#'   * `pc.simr.ci`: the `quant` quantile of the resampled eigenvalues, the
#'     cut-off line (computed but not returned by `fa.parallel()`).
#'   * `ncomp`: the number of components before the first observed
#'     eigenvalue that does not exceed its cut-off (all of them if every
#'     eigenvalue does, where `fa.parallel()` gives `NA`).
#' @references Horn, J. L. (1965). A rationale and test for the number of
#'   factors in factor analysis. *Psychometrika, 30*(2), 179–185.
#'   \doi{10.1007/BF02289447}
#'
#'   Revelle, W. (2026). *psych: Procedures for psychological, psychometric,
#'   and personality research* (Version 2.6.5). Northwestern University.
#'   <https://CRAN.R-project.org/package=psych>
#' @family factor analysis
#' @name parallel_analysis
#' @usage
#' parallel_analysis(
#'   x,
#'   cor = stats::cor,
#'   n_iter = 20,
#'   quant = 0.95,
#'   max_tries = 100,
#'   cores = getOption("mc.cores", 1L)
#' )
#' @export
#' @examples
#' set.seed(1)
#' pa <- parallel_analysis(mtcars, n_iter = 50)
#' pa$ncomp
#'
#' # Spearman correlations
#' pa <- parallel_analysis(mtcars, \(x) cor(x, method = "spearman"))
#'
#' \dontrun{
#' # Polychoric correlations for ordinal items
#' parallel_analysis(items, \(x) psych::polychoric(x)$rho, n_iter = 500)
#' }
NULL

#' Parallel analysis as data for a scree plot
#'
#' Turns the result of [parallel_analysis()] into a data frame with one row
#' per component, ready for [scree_layers()].
#'
#' @param pa The result of [parallel_analysis()].
#' @return A data frame with columns `k` (the component), `observed` (the
#'   observed eigenvalue) and `random` (the cut-off from the resampled data).
#' @family factor analysis
#' @name scree_data
#' @usage scree_data(pa)
#' @export
#' @examples
#' set.seed(1)
#' pa <- parallel_analysis(mtcars, n_iter = 50)
#' scree_data(pa)
NULL
