example_data <- local({
  set.seed(42)
  data <- data.frame(x1 = rnorm(40), x2 = rnorm(40), group = rep(1:8, 5))
  data$y <- 0.4 * data$x1 + 0.2 * data$x2 + rnorm(40)
  data$count <- rep(c(0, 1, 1, 2, 3), 8)
  data
})

# The other tests sample with CmdStan and build with BridgeStan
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
  bridge <- add_marginal_likelihood(fit, seed = 1)$criteria$marglik
  error <- bridgesampling::error_measures(bridge)$cv
  expect_lt(abs(bridge$logml - reference), max(5 * error, 0.02))
}

test_that("add_marginal_likelihood() refuses fits that have none", {
  skip_if_not_installed("brms")
  expect_error(bayes_factor_fits(y ~ x1, y ~ x2), "must be a model from")
  expect_error(add_marginal_likelihood(y ~ x1), "must be a model from")
  skip_without_stan()
  # empty = TRUE: everything but the compiled model and the draws
  prior_only <- brms::brm(
    y ~ 1,
    example_data,
    sample_prior = "only",
    empty = TRUE
  )
  expect_error(add_marginal_likelihood(prior_only), "has not seen the data")
  not_normalized <- brms::brm(
    y ~ 1,
    example_data,
    normalize = FALSE,
    empty = TRUE
  )
  expect_error(add_marginal_likelihood(not_normalized), "normalize = FALSE")
})

test_that("add_marginal_likelihood() matches a closed form", {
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

test_that("add_marginal_likelihood() matches numerical integration", {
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

test_that("add_marginal_likelihood() works for a multilevel model", {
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
  expect_error(add_marginal_likelihood(not_kept), "save_pars\\(all = TRUE\\)")
})

test_that("bridge_sampler() takes a bridgestan_density()", {
  skip_if_not_installed("brms")
  expect_error(bridgestan_density(y ~ x1), "must be a model from")
  skip_without_stan()
  fit <- sample_model(y ~ 1)
  density <- bridgestan_density(fit)
  bridge <- bridgesampling::bridge_sampler(density, seed = 1)
  added <- add_marginal_likelihood(fit, seed = 1)$criteria$marglik
  expect_identical(bridge$logml, added$logml)

  # the settings of bridge sampling get through
  repeated <- bridgesampling::bridge_sampler(
    density,
    seed = 1,
    repetitions = 2,
    method = "warp3"
  )
  expect_length(repeated$logml, 2)
  expect_equal(repeated$method, "warp3")
  expect_equal(mean(repeated$logml), bridge$logml, tolerance = 0.001)
})

test_that("brms uses the marginal likelihood, until the fit is updated", {
  skip_without_stan()
  refit <- function(fit, ...) {
    update(fit, newdata = example_data, ..., seed = 1, refresh = 0, silent = 2)
  }
  prior <- brms::set_prior("normal(0, 1)", class = "b")
  full <- sample_model(y ~ x1 + x2, prior = prior)
  small <- add_marginal_likelihood(refit(full, formula. = y ~ x2))
  full <- add_marginal_likelihood(full, seed = 1)
  expect_identical(brms::bridge_sampler(full), full$criteria$marglik)
  expect_identical(
    brms::bayes_factor(full, small, log = TRUE)$bf,
    full$criteria$marglik$logml - small$criteria$marglik$logml
  )
  expect_null(refit(full)$criteria$marglik)

  # bayes_factor_fits() gives the same in one call, and keeps what is there
  full_without <- refit(full)
  small_without <- refit(small)
  one_call <- bayes_factor_fits(full_without, small_without, seed = 1)
  full_with <- add_marginal_likelihood(full_without, seed = 1)
  small_with <- add_marginal_likelihood(small_without, seed = 1)
  expect_identical(one_call$bf, brms::bayes_factor(full_with, small_with)$bf)
  expect_output(print(one_call), "full_without over small_without")
  expect_identical(
    bayes_factor_fits(full_with, small_with, log = TRUE, seed = 2)$bf,
    full_with$criteria$marglik$logml - small_with$criteria$marglik$logml
  )

  # a seed, or set.seed() beforehand, makes it reproducible
  again <- add_marginal_likelihood(full, seed = 1)
  expect_identical(again$criteria$marglik, full$criteria$marglik)
  set.seed(7)
  first <- add_marginal_likelihood(full)$criteria$marglik$logml
  set.seed(7)
  second <- add_marginal_likelihood(full)$criteria$marglik$logml
  expect_identical(first, second)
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
        density_library(code, dir),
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
