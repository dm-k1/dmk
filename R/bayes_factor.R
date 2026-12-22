# Code: R/standalone-bayes-factor.R (also copied into projects as a
# standalone file). Documentation only here.

#' Bayes factor for two brms fits
#'
#' @description
#' `brms::bayes_factor()`, with one argument more: `density` chooses what gives
#' bridge sampling the log density of the models. brms always uses rstan, which
#' compiles the models again. Here the default is BridgeStan, with
#' [bridgestan_density()], which builds once per Stan code. See there for what
#' to install.
#'
#' It needs about ten times the draws of estimation, so fit with for example
#' `iter = 11000, warmup = 1000`. A model with group-level effects also
#' needs `save_pars = brms::save_pars(all = TRUE)`.
#'
#' As in brms, a fit that already has its marginal likelihood (from
#' `brms::add_criterion(fit, "marglik")`) keeps it, and `density` and `...` do
#' nothing for that fit.
#'
#' @param x1,x2 Models from `brms::brm()` for the same outcome.
#' @param log Return the log Bayes factor?
#' @param density A function that takes a fit and returns an object that
#'   `bridgesampling::bridge_sampler()` has a method for. `NULL` uses rstan, as
#'   brms does.
#' @param ... Settings for `bridgesampling::bridge_sampler()`, such as
#'   `method = "warp3"` (takes longer, helps when the posterior is skewed) or
#'   `repetitions`. With [bridgestan_density()] also `seed`.
#' @return The result of `bridgesampling::bayes_factor()`: `$bf` is the Bayes
#'   factor for `x1` over `x2`.
#' @source Adapted from `bayes_factor()` and `bridge_sampler()` in
#'   [brms](https://CRAN.R-project.org/package=brms) by Paul-Christian Buerkner
#'   (GPL-2).
#' @family Bayes factors
#' @name bayes_factor_fits
#' @usage
#' bayes_factor_fits(x1, x2, log = FALSE, density = bridgestan_density, ...)
#' @export
#' @examples
#' \dontrun{
#' prior <- brms::set_prior("normal(0, 5)", class = "b")
#' fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' bayes_factor_fits(fit_a, fit_b)
#' bayes_factor_fits(fit_a, fit_b, repetitions = 5, method = "warp3")
#' }
NULL

#' The density of a brms fit, from BridgeStan
#'
#' @description
#' Bridge sampling needs two things from a model: its log density and its
#' draws. This gives both for a brms fit, as an object that
#' `bridgesampling::bridge_sampler()` takes. [bayes_factor_fits()] uses it; call
#' it yourself to compare one fit with several others, so its part is
#' calculated once.
#'
#' The first time, it builds a file from the Stan code of the fit with
#' BridgeStan (about 15 seconds). Every fit with the same Stan code uses that
#' file, also in later R sessions and parallel workers. Default priors can put
#' numbers from the outcome in the Stan code, so with those another dataset
#' can need another file.
#'
#' Needs brms, bridgesampling, callr, jsonlite, posterior and bridgestan,
#' which is not on CRAN: `install.packages("bridgestan", repos =
#' "https://r-multiverse.r-universe.dev")`.
#'
#' @param fit A model from `brms::brm()`.
#' @param dir Folder for the built files. Parallel workers share them when
#'   they share this folder.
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
#' prior <- brms::set_prior("normal(0, 5)", class = "b")
#' fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#' fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
#'                    backend = "cmdstanr", iter = 11000, warmup = 1000)
#'
#' bridge_a <- bridgesampling::bridge_sampler(bridgestan_density(fit_a))
#' bridge_b <- bridgesampling::bridge_sampler(bridgestan_density(fit_b))
#' bridgesampling::bayes_factor(bridge_a, bridge_b)
#' bridgesampling::post_prob(bridge_a, bridge_b)
#' }
NULL
