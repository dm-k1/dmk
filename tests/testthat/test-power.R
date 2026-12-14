t_generate <- function(n) rnorm(n, mean = 0.5)
t_analyse <- function(x) c(t = t.test(x)$p.value < .05)

test_that("power_sim() matches the analytic power of a t-test", {
  result <- power_sim(t_generate, t_analyse, n = 30, n_sims = 2000, seed = 1)
  exact <- power.t.test(n = 30, delta = 0.5, type = "one.sample")$power
  expect_equal(result$effect, c("t", "all"))
  expect_lt(abs(result$power[1] - exact), 4 * result$mcse[1])
  expect_equal(result$mcse, sqrt(result$power * (1 - result$power) / 2000))
})

test_that("power_sim() is reproducible and leaves the RNG state alone", {
  set.seed(9)
  before <- .Random.seed
  first <- power_sim(t_generate, t_analyse, n = 20, n_sims = 50, seed = 3)
  expect_identical(.Random.seed, before)
  second <- power_sim(t_generate, t_analyse, n = 20, n_sims = 50, seed = 3)
  expect_identical(first, second)
})

test_that("power_sim() gives the same results on more cores", {
  skip_on_os("windows")
  skip_on_cran()
  one <- power_sim(t_generate, t_analyse, n = 20, n_sims = 50, seed = 3)
  two <- power_sim(
    t_generate,
    t_analyse,
    n = 20,
    n_sims = 50,
    seed = 3,
    cores = 2
  )
  expect_identical(one, two)
})

test_that("power_sim() computes joint power over several effects", {
  # 2 x 2 design: both main effects and the interaction
  generate <- function(n) {
    data <- expand.grid(a = 0:1, b = 0:1)[rep(1:4, length.out = n), ]
    data$y <- 0.5 * data$a + 0.5 * data$b + 0.5 * data$a * data$b + rnorm(n)
    data
  }
  analyse <- function(data) {
    p <- summary(lm(y ~ a * b, data = data))$coefficients[-1, 4]
    stats::setNames(p < .05, c("a", "b", "ab"))
  }
  result <- power_sim(generate, analyse, n = 80, n_sims = 100, seed = 2)
  expect_equal(result$effect, c("a", "b", "ab", "all"))
  expect_true(all(result$power[4] <= result$power[1:3]))
})

test_that("power_sim() drops failed simulations with a warning", {
  analyse <- function(x) {
    if (x[1] > 1.5) {
      stop("boom")
    }
    c(t = t.test(x)$p.value < .05)
  }
  expect_warning(
    result <- power_sim(t_generate, analyse, n = 10, n_sims = 50, seed = 1),
    "failed"
  )
  expect_lt(result$n_sims[1], 50)
})

test_that("power_sim() checks what analyse() returns", {
  expect_error(
    power_sim(
      t_generate,
      function(x) t.test(x)$p.value < .05,
      n = 10,
      n_sims = 5,
      seed = 1
    ),
    "named logical"
  )
  expect_error(
    power_sim(
      t_generate,
      function(x) c(all = TRUE),
      n = 10,
      n_sims = 5,
      seed = 1
    ),
    "joint power"
  )
  expect_error(power_sim(t_generate, t_analyse, n = 0), "positive whole")
})

test_that("power_find_n() finds the smallest n on the grid", {
  found <- suppressMessages(power_find_n(
    t_generate,
    t_analyse,
    target = 0.80,
    lower = 5,
    upper = 100,
    n_sims = 300,
    seed = 1
  ))
  tested <- found$tested[found$tested$effect == "all", ]
  expect_gte(found$power, 0.80)
  below <- tested$n[tested$power < 0.80]
  expect_equal(max(below), found$n - 1)
  expect_lt(nrow(tested), 12) # bisection, not a full grid
})

test_that("power_find_n() resumes from a checkpoint", {
  path <- withr::local_tempfile(fileext = ".csv")
  calls <- 0
  analyse <- function(x) {
    calls <<- calls + 1
    t_analyse(x)
  }
  first <- suppressMessages(power_find_n(
    t_generate,
    analyse,
    lower = 5,
    upper = 60,
    n_sims = 50,
    seed = 1,
    checkpoint = path
  ))
  calls <- 0
  second <- suppressMessages(power_find_n(
    t_generate,
    analyse,
    lower = 5,
    upper = 60,
    n_sims = 50,
    seed = 1,
    checkpoint = path
  ))
  expect_equal(calls, 0)
  expect_equal(second$n, first$n)
  expect_error(
    power_find_n(t_generate, analyse, n_sims = 60, seed = 1, checkpoint = path),
    "another"
  )
})

test_that("power_find_n() stops when upper is too small", {
  expect_error(
    suppressMessages(power_find_n(
      t_generate,
      t_analyse,
      lower = 3,
      upper = 6,
      n_sims = 50,
      seed = 1
    )),
    "Raise"
  )
})

test_that("boot_sig() flags intervals that exclude zero", {
  data <- data.frame(x = 1:40, noise = rep(c(-1, 1), 20))
  means <- function(data, rows) {
    c(x = mean(data$x[rows]), noise = mean(data$noise[rows]))
  }
  set.seed(1)
  expect_equal(boot_sig(data, means, n_boot = 200), c(x = TRUE, noise = FALSE))
})

mediation <- function() {
  dmk::path_model(
    paths = list(
      abs = c(x = -0.3),
      vig = c(x = 0.3),
      att = c(x = -0.3, abs = 0.3, vig = -0.3)
    ),
    var = c(x = 0.25),
    cor = c("abs ~~ vig" = -0.3)
  )
}

test_that("path_model() solves the residual (co)variances", {
  model <- mediation()
  # closed form for the mediators
  expect_equal(model$residual_cov["abs", "abs"], 1 - 0.3^2 * 0.25)
  expect_equal(model$residual_cov["abs", "vig"], -0.3 - (-0.3 * 0.3 * 0.25))
  expect_equal(unname(diag(model$cov)), c(0.25, 1, 1, 1))
  expect_equal(model$cov["abs", "vig"], -0.3)
})

test_that("path_sim() draws data with the model's covariances", {
  set.seed(1)
  data <- path_sim(
    mediation(),
    n = 1e5,
    exogenous = list(x = ~ rbinom(.x, 1, 0.5))
  )
  expect_named(data, c("x", "abs", "vig", "att"))
  expect_equal(unname(cov(data)), unname(mediation()$cov), tolerance = 0.03)
})

test_that("path_model() and path_sim() reject bad input", {
  expect_error(path_model(list(y = c(m = 1), m = c(x = 1))), "causal order")
  expect_error(path_model(list(y = c(x = 1.2))), "variance")
  expect_error(
    path_model(list(y = c(x = 0.1)), cor = c("x ~~ z" = 0.2)),
    "two different"
  )
  expect_error(
    path_sim(mediation(), 10, exogenous = list(att = rnorm)),
    "not exogenous"
  )
})

test_that("the pieces work together for mediation power", {
  analyse <- function(data) {
    indirect <- function(data, rows) {
      d <- data[rows, ]
      a1 <- coef(lm(abs ~ x, d))[[2]]
      a2 <- coef(lm(vig ~ x, d))[[2]]
      b <- coef(lm(att ~ x + abs + vig, d))[3:4]
      c(ab1 = a1 * b[[1]], ab2 = a2 * b[[2]])
    }
    boot_sig(data, indirect, n_boot = 50)
  }
  model <- mediation()
  result <- power_sim(
    function(n) path_sim(model, n, list(x = ~ rbinom(.x, 1, 0.5))),
    analyse,
    n = 100,
    n_sims = 10,
    seed = 1
  )
  expect_equal(result$effect, c("ab1", "ab2", "all"))
  expect_true(all(result$power >= 0 & result$power <= 1))
})
