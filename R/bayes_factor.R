# Code: R/standalone-bayes-factor.R (also copied into projects as a
# standalone file). Documentation only here.

#' Bayes factor for two brms fits
#'
#' @description
#' Calculates the marginal likelihood of both fits with
#' [add_marginal_likelihood()] and divides them with `brms::bayes_factor()`.
#' Nothing is compiled again with rstan. See [add_marginal_likelihood()] for
#' how many draws to take and what to install.
#'
#' A fit that already has its marginal likelihood keeps it. To compare one fit
#' with several others, add it to that fit first, so it is calculated once.
#'
#' @param fit_a,fit_b Models from `brms::brm()` for the same outcome.
#' @param log Return the log Bayes factor?
#' @param ... `method`, `seed` or `dir` for [add_marginal_likelihood()]. Only
#'   used for a fit that does not have its marginal likelihood yet.
#' @return The result of `brms::bayes_factor()`: `$bf` is the Bayes factor for
#'   `fit_a` over `fit_b`.
#' @family Bayes factors
#' @name bayes_factor_fits
#' @usage bayes_factor_fits(fit_a, fit_b, log = FALSE, ...)
#' @export
#' @examples
#' \dontrun{
#' prior <- brms::set_prior("normal(0, 5)", class = "b")
#' fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' bayes_factor_fits(fit_a, fit_b)
#' }
NULL

#' Add the marginal likelihood to a brms fit
#'
#' @description
#' A Bayes factor compares the marginal likelihoods of two models. Add it to
#' both fits, and `brms::bayes_factor()` and `brms::post_prob()` use it,
#' instead of compiling the models again with rstan. [bayes_factor_fits()] does
#' all of this in one call.
#'
#' It needs about ten times the draws of estimation, so fit with for example
#' `iter = 11000, warmup = 1000`. A model with group-level effects also
#' needs `save_pars = brms::save_pars(all = TRUE)`.
#'
#' The first time, it builds a file from the Stan code of the fit with
#' BridgeStan (about 15 seconds). Every fit with the same Stan code uses that
#' file, also in later R sessions and parallel workers. Default priors can put
#' numbers from the outcome in the Stan code, so with those another dataset
#' can need another file.
#'
#' [stats::update()] makes a new fit without the marginal likelihood, so add
#' it again after that.
#'
#' Needs brms, bridgesampling, callr, jsonlite, posterior and bridgestan,
#' which is not on CRAN: `install.packages("bridgestan", repos =
#' "https://r-multiverse.r-universe.dev")`.
#'
#' @param fit A model from `brms::brm()`.
#' @param method `"normal"` or `"warp3"`, the method of
#'   `bridgesampling::bridge_sampler()`. `"warp3"` takes longer and helps
#'   when the posterior is skewed.
#' @param seed Seed for bridge sampling. The draws have brms's own seed.
#' @param dir Folder for the built files. Parallel workers share them when
#'   they share this folder.
#' @return The fit, with the result of `bridgesampling::bridge_sampler()` in
#'   `fit$criteria$marglik`. `bridgesampling::error_measures()` gives its
#'   error.
#' @family Bayes factors
#' @name add_marginal_likelihood
#' @usage
#' add_marginal_likelihood(
#'   fit,
#'   method = c("normal", "warp3"),
#'   seed = sample.int(.Machine$integer.max, 1),
#'   dir = getOption("dmk.bridgestan_dir", tools::R_user_dir("dmk", "cache"))
#' )
#' @export
#' @examples
#' \dontrun{
#' prior <- brms::set_prior("normal(0, 5)", class = "b")
#' fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#'
#' fit_a <- add_marginal_likelihood(fit_a)
#' fit_b <- add_marginal_likelihood(fit_b)
#' brms::bayes_factor(fit_a, fit_b)
#' }
NULL

#' The density of a brms fit, from BridgeStan
#'
#' @description
#' Bridge sampling needs two things from a model: its log density and its
#' draws. This gives both for a brms fit, as an object that
#' `bridgesampling::bridge_sampler()` takes. [add_marginal_likelihood()] uses
#' it; call it yourself to choose more of the settings of bridge sampling,
#' such as `repetitions`.
#'
#' See [add_marginal_likelihood()] for what to install, how many draws to take
#' and the file it builds.
#'
#' @inheritParams add_marginal_likelihood
#' @return An object for `bridgesampling::bridge_sampler()`. That runs in an R
#'   process of its own, and takes a `seed` next to its usual arguments.
#' @family Bayes factors
#' @name bridgestan_density
#' @usage
#' bridgestan_density(
#'   fit,
#'   dir = getOption("dmk.bridgestan_dir", tools::R_user_dir("dmk", "cache"))
#' )
#' @export
#' @rawNamespace S3method(bridgesampling::bridge_sampler,dmk_bridgestan_density)
#' @examples
#' \dontrun{
#' fit <- brms::brm(mpg ~ wt, data = mtcars, backend = "cmdstanr",
#'                  iter = 11000, warmup = 1000)
#' bridgesampling::bridge_sampler(bridgestan_density(fit), repetitions = 5)
#' }
NULL
