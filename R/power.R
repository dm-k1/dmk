# Code: R/standalone-dmk-power.R (also copied into projects as a standalone
# file). Documentation only here.

#' Power by simulation
#'
#' @description
#' Estimates power by simulation: draw a data set of size `n` with
#' `generate(n)`, test it with `analyse(data)`, repeat `n_sims` times, and
#' count how often each effect is significant. Works for any design you can
#' simulate, such as a mediation model with several paths, where no analytic
#' formula exists.
#'
#' Each simulation gets its own random-number stream
#' ([parallel::nextRNGStream()]), so the results are the same on any number of
#' cores, and simulation `i` uses the same stream at every `n` (common random
#' numbers), which makes power curves smooth. Your own random-number state is
#' left as it was.
#'
#' @param generate A function of `n` that returns one simulated data set.
#'   Also a formula such as `~ rnorm(.x)`.
#' @param analyse A function of the data that returns a named logical vector:
#'   `TRUE` where an effect is significant, such as
#'   `c(a = p_a < .05, b = p_b < .05)`. The name `"all"` is reserved for
#'   joint power.
#' @param n One or more sample sizes.
#' @param n_sims Number of simulations per sample size. With 1000, the Monte
#'   Carlo standard error (MCSE) of a power near .80 is about .013; with
#'   10000, about .004.
#' @param seed A whole number. Defaults to one drawn from the current
#'   random-number state, so `set.seed()` before the call also works.
#' @param cores Number of cores, by default the option `mc.cores`, or 1. Runs in
#'   parallel with [parallel::mclapply()]; on Windows always on one core.
#' @return A data frame with one row per sample size and effect: `n`,
#'   `effect`, `power`, `mcse` and `n_sims` (the simulations that did not
#'   fail). The effect `"all"` is joint power: every effect significant in
#'   the same simulation. Simulations where `generate` or `analyse` fails are
#'   dropped with a warning. So are missing results: the power of an effect is
#'   over the simulations where it has a result, joint power over those where
#'   every effect has one. If missing means "not significant" to you, let
#'   `analyse` return `FALSE`.
#' @seealso [power_find_n()] to search for the sample size that reaches a
#'   target power; [boot_sig()] for bootstrap tests inside `analyse`;
#'   [path_model()] to simulate path and mediation models.
#' @family power analysis
#' @name power_sim
#' @usage
#' power_sim(
#'   generate,
#'   analyse,
#'   n,
#'   n_sims = 1000,
#'   seed = NULL,
#'   cores = getOption("mc.cores", 1L)
#' )
#' @export
#' @examples
#' # One-sample t-test, true effect d = 0.5
#' power_sim(
#'   generate = function(n) rnorm(n, mean = 0.5),
#'   analyse = function(x) c(t = t.test(x)$p.value < .05),
#'   n = c(20, 30),
#'   n_sims = 200,
#'   seed = 1
#' )
NULL

#' Smallest sample size for a target power
#'
#' @description
#' Searches the sample sizes `seq(lower, upper, by)` for the smallest one
#' whose simulated power reaches `target`, using [power_sim()] at each step.
#' The search halves the range each time (bisection), so it needs about
#' `log2((upper - lower) / by)` steps instead of one per sample size.
#'
#' Every step uses the same `seed`, so the power estimates at different `n`
#' are comparable. Simulated power is noisy, so check the answer: rerun
#' [power_sim()] at the chosen `n` with another seed and more simulations.
#'
#' @param generate A function of `n` that returns one simulated data set.
#' @param analyse A function of the data that returns a named logical vector,
#'   as in [power_sim()].
#' @param target Power to reach, between 0 and 1.
#' @param effect Which effect must reach `target`: a name that `analyse`
#'   returns, or `"all"` for joint power.
#' @param lower,upper Smallest and largest sample size to consider.
#' @param by Step between sample sizes; use for example 5 to only consider
#'   multiples of 5 above `lower`.
#' @param n_sims Number of simulations per sample size.
#' @param seed A whole number, used at every sample size.
#' @param cores Number of cores, by default the option `mc.cores`, or 1.
#' @param checkpoint Optional path to a CSV file. Results are written there
#'   after every step, and a rerun with the same `seed` and `n_sims` reuses
#'   them, so a long search can stop and resume. Delete the file when you
#'   change `generate` or `analyse`.
#' @return A list with `n` (the smallest sample size found), its `power` and
#'   `mcse`, and `tested`: every sample size tried, as [power_sim()] returns
#'   it plus the `seed` and the `n_sims_set` asked for.
#' @family power analysis
#' @name power_find_n
#' @usage
#' power_find_n(
#'   generate,
#'   analyse,
#'   target = 0.8,
#'   effect = "all",
#'   lower = 10,
#'   upper = 1000,
#'   by = 1,
#'   n_sims = 1000,
#'   seed = NULL,
#'   cores = getOption("mc.cores", 1L),
#'   checkpoint = NULL
#' )
#' @export
#' @examples
#' found <- power_find_n(
#'   generate = function(n) rnorm(n, mean = 0.5),
#'   analyse = function(x) c(t = t.test(x)$p.value < .05),
#'   target = 0.80,
#'   lower = 10,
#'   upper = 100,
#'   n_sims = 200,
#'   seed = 1
#' )
#' found$n
NULL

#' Percentile bootstrap test
#'
#' @description
#' Tests whether each statistic differs from zero with a percentile bootstrap
#' confidence interval, the default test for indirect effects (as in
#' PROCESS). Meant for use inside the `analyse` function of [power_sim()],
#' so it returns only whether each interval excludes zero.
#'
#' @param data A data frame or matrix; rows are resampled.
#' @param statistic A function of `data` and a vector of row numbers that
#'   returns a named numeric vector, such as
#'   `function(data, rows) c(ab = ...)`. The same form as for `boot::boot()`.
#' @param n_boot Number of bootstrap samples.
#' @param alpha Significance level; the interval covers `1 - alpha`.
#' @return A named logical vector: `TRUE` where the interval excludes zero.
#' @family power analysis
#' @name boot_sig
#' @usage
#' boot_sig(data, statistic, n_boot = 2000, alpha = 0.05)
#' @export
#' @examples
#' slope <- function(data, rows) {
#'   c(slope = unname(coef(lm(mpg ~ wt, data = data[rows, ]))[2]))
#' }
#' set.seed(1)
#' boot_sig(mtcars, slope, n_boot = 200)
NULL

#' Simulate a path model with standardised variables
#'
#' @description
#' `path_model()` sets up a recursive path model (such as a mediation model)
#' from its coefficients and works out the residual variances that give
#' every outcome a variance of 1, so the coefficients are standardised
#' effects. Correlations in `cor` are total correlations between the
#' variables, not between their residuals: the residual covariances that
#' produce them are solved for. `path_sim()` draws data from the model.
#'
#' @param paths A named list with one entry per outcome, in causal order:
#'   a named numeric vector of the coefficients of its predictors, such as
#'   `list(m = c(x = 0.3), y = c(x = 0.1, m = 0.3))`. Predictors that are
#'   never an outcome are exogenous.
#' @param var Named variances of variables in `paths` that should not have
#'   variance 1.
#'   For a 50/50 binary predictor use `c(x = 0.25)`. A coefficient is then the
#'   change in the outcome for one unit of `x`, here the difference between the
#'   two groups. The correlation is that times the SD of `x`: 0.5 gives 0.25.
#' @param cor Named total correlations, such as `c("m1 ~~ m2" = -0.3)`.
#' @return `path_model()` returns a list with `paths`, `vars` (all variables
#'   in causal order), `exogenous`, `residual_cov` (the covariance matrix of
#'   the residuals; for exogenous variables, of the variables themselves)
#'   and `cov` (the model-implied covariance matrix of the variables).
#' @family power analysis
#' @name path_model
#' @usage
#' path_model(paths, var = NULL, cor = NULL)
#' @export
#' @examples
#' # Parallel mediation: binary x, two correlated mediators
#' model <- path_model(
#'   paths = list(
#'     m1 = c(x = -0.3),
#'     m2 = c(x = 0.3),
#'     y = c(x = -0.3, m1 = 0.3, m2 = -0.3)
#'   ),
#'   var = c(x = 0.25),
#'   cor = c("m1 ~~ m2" = -0.3)
#' )
#' round(model$cov, 3)
#'
#' data <- path_sim(model, n = 200, exogenous = list(x = ~ rbinom(.x, 1, 0.5)))
#' head(data)
NULL

#' @rdname path_model
#' @name path_sim
#' @param model A model from `path_model()`.
#' @param n Number of rows to draw.
#' @param exogenous Optional named list of functions of `n` that draw an
#'   exogenous variable instead of a normal one, such as
#'   `list(x = ~ rbinom(.x, 1, 0.5))`. It cannot be in `cor`, and its variance
#'   must be the one in `var`. `path_sim()` checks that with 10,000 extra
#'   values, which do not change your random numbers. It cannot check a function
#'   that only works for `n`.
#' @return `path_sim()` returns a data frame with one column per variable.
#'   Residuals are normal and intercepts are 0.
#' @usage
#' path_sim(model, n, exogenous = list())
#' @export
NULL
