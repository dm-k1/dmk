# ci: slow, brms, bridgesampling, bridgestan, cmdstanr, posterior

example_data <- withr::with_seed(42, {
  data <- data.frame(x1 = rnorm(40), x2 = rnorm(40), group = rep(1:8, 5))
  data$y <- 0.4 * data$x1 + 0.2 * data$x2 + rnorm(40)
  data$count <- rep(c(0, 1, 1, 2, 3), 8)
  data
})

# The tests sample with CmdStan and build with BridgeStan. The fast ones are in
# test-bayes-factor-input.R
skip_without_stan <- function() {
  skip_on_cran()
  for (package in c(
    "brms",
    "bridgesampling",
    "bridgestan",
    "callr",
    "cmdstanr",
    "jsonlite",
    "posterior"
  )) {
    skip_if_not_installed(package)
  }
  skip_if(
    is.null(cmdstanr::cmdstan_version(error_on_NA = FALSE)),
    "needs CmdStan"
  )
}

sample_model <- function(formula, ...) {
  brms::brm(
    formula,
    data = example_data,
    ...,
    backend = "cmdstanr",
    chains = 4,
    iter = 6000,
    warmup = 1000,
    seed = 1,
    refresh = 0,
    silent = 2
  )
}

# The estimate agrees with a reference within its Monte Carlo error: 5 times
# bridgesampling's approximate error, and at least 0.02 on the log scale
expect_marginal_likelihood <- function(fit, reference) {
  bridge <- bridgesampling::bridge_sampler(bridgestan_density(fit), seed = 1)
  error <- bridgesampling::error_measures(bridge)$cv
  expect_lt(abs(bridge$logml - reference), max(5 * error, 0.02))
}

test_that("bridgestan_density() refuses fits that have none", {
  skip_without_stan()
  # empty = TRUE: everything but the compiled model and the draws
  prior_only <- brms::brm(
    y ~ 1,
    example_data,
    sample_prior = "only",
    empty = TRUE
  )
  expect_error(bridgestan_density(prior_only), "has not seen the data")
  not_normalized <- brms::brm(
    y ~ 1,
    example_data,
    normalize = FALSE,
    empty = TRUE
  )
  expect_error(bridgestan_density(not_normalized), "normalize = FALSE")
})

test_that("bridgestan_density() matches a closed form", {
  skip_without_stan()
  # a flat intercept and 1/sigma, without predictors
  fit <- sample_model(
    y ~ 1,
    prior = brms::set_prior("", class = "Intercept") +
      brms::set_prior("", class = "sigma") +
      brms::set_prior("target += -log(sigma)", check = FALSE)
  )
  y <- example_data$y
  n <- length(y)
  sst <- sum((y - mean(y))^2)
  closed_form <- -0.5 *
    log(n) -
    (n - 1) / 2 * log(2 * pi) +
    lgamma((n - 1) / 2) -
    log(2) -
    (n - 1) / 2 * log(sst / 2)
  expect_marginal_likelihood(fit, closed_form)
})

test_that("bridgestan_density() matches numerical integration", {
  skip_without_stan()
  # one parameter, so integrate() gives the marginal likelihood
  fit <- sample_model(
    count ~ 1,
    family = poisson(),
    prior = brms::set_prior("normal(0, 1)", class = "Intercept")
  )
  joint <- function(intercept) {
    vapply(
      intercept,
      function(a) {
        log_likelihood <- dpois(example_data$count, exp(a), log = TRUE)
        exp(sum(log_likelihood) + dnorm(a, log = TRUE))
      },
      numeric(1)
    )
  }
  integral <- integrate(joint, -5, 5, rel.tol = 1e-10, abs.tol = 0)$value
  expect_marginal_likelihood(fit, log(integral))
})

test_that("bridgestan_density() works for a multilevel model", {
  skip_without_stan()
  # the groups and the intercept integrate out by hand when the standard
  # deviations are fixed: y is then multivariate normal
  fit <- sample_model(
    y ~ 1 + (1 | group),
    prior = brms::set_prior("normal(0, 1)", class = "Intercept") +
      brms::set_prior("constant(0.5)", class = "sd") +
      brms::set_prior("constant(1)", class = "sigma"),
    save_pars = brms::save_pars(all = TRUE)
  )
  y <- example_data$y
  same_group <- outer(example_data$group, example_data$group, "==")
  root <- chol(diag(length(y)) + 0.5^2 * same_group + 1)
  standardized <- backsolve(root, y, transpose = TRUE)
  log_density <- sum(dnorm(standardized, log = TRUE)) - sum(log(diag(root)))
  expect_marginal_likelihood(fit, log_density)

  not_kept <- suppressWarnings(sample_model(y ~ x1 + (1 | group)))
  expect_error(
    bayes_factor(not_kept, fit, density = bridgestan_density),
    "save_pars\\(all = TRUE\\)"
  )
})

test_that("bayes_factor() works like brms, with a density to choose", {
  skip_without_stan()
  prior <- brms::set_prior("normal(0, 1)", class = "b")
  full <- sample_model(y ~ x1 + x2, prior = prior)
  small <- update(
    full,
    formula. = y ~ x2,
    newdata = example_data,
    seed = 1,
    refresh = 0,
    silent = 2
  )
  bridge <- function(fit, ...) {
    bridgesampling::bridge_sampler(bridgestan_density(fit), ...)
  }
  bridge_full <- bridge(full, seed = 1)
  bridge_small <- bridge(small, seed = 1)
  log_bf <- bridge_full$logml - bridge_small$logml

  result <- bayes_factor(
    full,
    small,
    log = TRUE,
    density = bridgestan_density,
    seed = 1
  )
  expect_equal(result$bf, log_bf)
  expect_output(print(result), "full over small")

  # the default is brms itself, with rstan
  with_rstan <- suppressMessages(
    bayes_factor(full, small, log = TRUE, silent = TRUE)
  )
  expect_equal(with_rstan$bf, log_bf, tolerance = 0.05)

  # any function that returns something bridge_sampler() takes. A stand-in
  # shows it is used for both fits
  asked <- 0
  own <- function(fit) {
    asked <<- asked + 1
    bridgestan_density(fit)
  }
  own_result <- bayes_factor(full, small, TRUE, density = own, seed = 1)
  expect_equal(own_result$bf, log_bf)
  expect_equal(asked, 2)

  # the settings of bridge sampling get through
  repeated <- bridge(full, seed = 1, repetitions = 2, method = "warp3")
  expect_length(repeated$logml, 2)
  expect_equal(repeated$method, "warp3")
  expect_equal(mean(repeated$logml), bridge_full$logml, tolerance = 0.001)

  # results of bridge sampling go in too
  from_bridges <- bayes_factor(bridge_full, bridge_small, log = TRUE)
  expect_equal(from_bridges$bf, log_bf)
  expect_output(print(from_bridges), "bridge_full over bridge_small")

  # a fit that has its marginal likelihood keeps it
  full$criteria$marglik <- bridge_full
  small$criteria$marglik <- bridge_small
  nothing <- function(fit) stop("not needed")
  kept <- bayes_factor(full, small, log = TRUE, density = nothing)
  expect_equal(kept$bf, log_bf)

  # a seed, or set.seed() beforehand, makes it reproducible
  expect_identical(bridge(full, seed = 1)$logml, bridge_full$logml)
  with_seed_7 <- function() withr::with_seed(7, bridge(full)$logml)
  expect_identical(with_seed_7(), with_seed_7())
})

test_that("bayes_factor() stops where brms does, with the same message", {
  skip_without_stan()
  expect_same_error <- function(x1, x2, text) {
    message_of <- function(bayes_factor) {
      error <- NULL
      capture.output(
        error <- suppressWarnings(rlang::catch_cnd(bayes_factor(x1, x2))),
        type = "message"
      )
      conditionMessage(error)
    }
    ours <- message_of(bayes_factor)
    expect_match(ours, text)
    expect_identical(ours, message_of(brms::bayes_factor))
  }
  # empty = TRUE: everything but the compiled model and the draws
  fit <- brms::brm(y ~ 1, example_data, empty = TRUE)

  not_normalized <- brms::brm(
    y ~ 1,
    example_data,
    normalize = FALSE,
    empty = TRUE
  )
  expect_same_error(not_normalized, fit, "has to be normalized")

  old <- fit
  old$version$brms <- package_version("1.8.0")
  local_mocked_bindings(restructure = function(x, ...) x, .package = "brms")
  expect_same_error(old, fit, "1.8.0 or lower")

  # without draws, bridge sampling itself fails
  local_mocked_bindings(
    update_misc_env = function(x, ...) x,
    .package = "brms"
  )
  expect_same_error(fit, fit, "Bridgesampling failed")
})

# From brms 2.23.0 (GPL-2), tests/local/tests.models-1.R, "bridgesampling
# methods work correctly", with its code, order and comments. It is the only
# test that brms has for this. What is new is marked with "new:"
test_that("bayes_factor() passes the test of brms, and gives the same", {
  skip_without_stan()
  # new: brms is not attached, there is a seed, and nothing is printed
  brm <- function(...) suppressWarnings(brms::brm(..., seed = 1))
  prior <- brms::prior
  save_pars <- brms::save_pars
  post_prob <- brms::post_prob
  epilepsy <- brms::epilepsy
  negbinomial <- brms::negbinomial

  # model with the treatment effect
  fit1 <- brm(
    count ~ zAge + zBase + Trt,
    data = epilepsy,
    family = negbinomial(),
    prior = prior(normal(0, 1), class = b),
    save_pars = save_pars(all = TRUE),
    refresh = 0,
    backend = "rstan"
  )
  # model without the treatment effect
  fit2 <- brm(
    count ~ zAge + zBase,
    data = epilepsy,
    family = negbinomial(),
    prior = prior(normal(0, 1), class = b),
    save_pars = save_pars(all = TRUE),
    refresh = 0,
    backend = "rstan"
  )

  # new: without `density`, exactly the result of brms
  same_seed <- function(code) withr::with_seed(1, code)
  expect_identical(
    same_seed(bayes_factor(fit2, fit1, silent = TRUE)),
    same_seed(brms::bayes_factor(fit2, fit1, silent = TRUE))
  )

  # new: the test of brms for both densities
  for (density in list(NULL, bridgestan_density)) {
    # compute the bayes factor
    expect_gt(bayes_factor(fit2, fit1, density = density, silent = TRUE)$bf, 1)
    # new: post_prob() has no `density`, but uses the result that a fit has
    bridge <- function(fit) {
      bridge_sampler_fit(fit, density = density, silent = TRUE)
    }
    with1 <- fit1
    with2 <- fit2
    with1$criteria$marglik <- bridge(fit1)
    with2$criteria$marglik <- bridge(fit2)
    # compute the posterior model probabilities
    pp1 <- post_prob(with2, with1)
    expect_gt(pp1[1], pp1[2])
    # specify prior model probabilities
    pp2 <- post_prob(with2, with1, prior_prob = c(0.8, 0.2))
    expect_gt(pp2[1], pp1[1])
  }
})

test_that("processes that start together build a file once", {
  skip_without_stan()
  skip_on_os("windows") # mclapply() needs forking
  fit <- brms::brm(y ~ 1, example_data, empty = TRUE)
  code <- as.character(brms::stancode(fit))
  dir <- withr::local_tempdir()
  results <- parallel::mclapply(
    1:2, # R CMD check allows two processes
    function(i) {
      built <- FALSE
      library <- withCallingHandlers(
        bridgestan_build_library(code, dir),
        message = function(m) built <<- TRUE
      )
      list(library = library, built = built)
    },
    mc.cores = 2
  )
  libraries <- vapply(results, function(result) result$library, character(1))
  built <- vapply(results, function(result) result$built, NA)
  expect_length(unique(libraries), 1)
  expect_true(file.exists(libraries[[1]]))
  expect_equal(sum(built), 1)
})
