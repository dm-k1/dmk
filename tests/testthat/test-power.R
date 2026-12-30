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
  withr::local_seed(9)
  before <- .Random.seed
  first <- power_sim(t_generate, t_analyse, n = 20, n_sims = 50, seed = 3)
  expect_identical(.Random.seed, before)
  second <- power_sim(t_generate, t_analyse, n = 20, n_sims = 50, seed = 3)
  expect_identical(first, second)
})

test_that("power_sim() leaves no trace when no random number was used yet", {
  withr::with_preserve_seed({
    RNGkind("default", "default", "default")
    kind <- RNGkind()
    rm(".Random.seed", envir = globalenv())
    power_sim(t_generate, t_analyse, n = 20, n_sims = 5, seed = 3)
    expect_false(exists(".Random.seed", envir = globalenv(), inherits = FALSE))
    expect_equal(RNGkind(), kind)
  })
})

test_that("power_sim() gives the same results on more cores", {
  skip_on_os("windows")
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

test_that("a missing result counts for no effect it is missing in", {
  hits <- rbind(
    c(a = TRUE, b = TRUE),
    c(a = TRUE, b = NA),
    c(a = FALSE, b = NA),
    c(a = FALSE, b = TRUE)
  )
  result <- power_summarise(hits)
  expect_equal(result$effect, c("a", "b", "all"))
  expect_equal(result$power, c(2 / 4, 2 / 2, 1 / 2))
  expect_equal(result$n_sims, c(4, 2, 2))
  expect_equal(result$mcse, c(sqrt(0.25 / 4), 0, sqrt(0.25 / 2)))
})

test_that("joint power is right when results are missing at random", {
  # two independent effects with power .5 and .8, so together .4
  analyse <- function(u) {
    c(a = u[1] < 0.5, b = if (u[3] < 0.3) NA else u[2] < 0.8)
  }
  expect_warning(
    result <- power_sim(~ runif(3), analyse, n = 5, n_sims = 2000, seed = 1),
    "missing result for \"b\""
  )
  expect_lt(max(abs(result$power - c(0.5, 0.8, 0.4)) / result$mcse), 4)
})

test_that("power_sim() checks what analyse() returns", {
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

test_that("power_next_step() finds the first n that is enough", {
  grid <- seq(10, 50, by = 5)
  # simulates nothing: `power` says how much each n in the grid has
  search <- function(
    power,
    known = data.frame(n = numeric(), power = numeric())
  ) {
    repeat {
      step <- power_next_step(grid, known, target = 0.8)
      if (step$done) {
        return(list(n = step$n, tried = known$n))
      }
      known <- rbind(
        known,
        data.frame(n = step$n, power = power[grid == step$n])
      )
    }
  }
  # every possible answer, and none
  for (answer in seq_along(grid)) {
    power <- ifelse(seq_along(grid) >= answer, 0.8, 0.79)
    found <- search(power)
    expect_equal(found$n, grid[answer])
    expect_equal(anyDuplicated(found$tried), 0)
    expect_lte(length(found$tried), 5)
  }
  expect_equal(search(rep(0.79, 9))$n, NA)

  # noisy powers: n known from before do not change the answer
  noisy <- c(0.2, 0.5, 0.81, 0.7, 0.75, 0.82, 0.79, 0.9, 0.95)
  all_known <- data.frame(n = grid, power = noisy)
  expect_equal(search(noisy, all_known)$n, search(noisy)$n)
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

test_that("power_find_n() searches for one effect, and says when it cannot", {
  # `big` needs far fewer people than `small`
  generate <- function(n) list(big = rnorm(n, 1), small = rnorm(n, 0.5))
  analyse <- function(x) vapply(x, function(v) t.test(v)$p.value < 0.05, NA)
  path <- withr::local_tempfile(fileext = ".csv")
  find <- function(effect, analyse_with = analyse) {
    suppressMessages(power_find_n(
      generate,
      analyse_with,
      effect = effect,
      lower = 5,
      upper = 80,
      by = 5,
      n_sims = 100,
      seed = 1,
      checkpoint = path
    ))
  }
  expect_error(find("medium"), "must be one of")
  saved <- readLines(path)
  expect_error(find("medium"), "must be one of")
  expect_equal(readLines(path), saved) # from the file, without simulating again
  expect_lt(find("big")$n, find("small")$n)
  expect_equal(find("big")$n %% 5, 0)

  unlink(path)
  never <- function(x) c(big = NA, small = TRUE)
  expect_error(suppressWarnings(find("big", never)), "no result")
})

test_that("errors name the function that was called", {
  expect_snapshot(error = TRUE, {
    power_sim(t_generate, t_analyse, n = 10, seed = 1.5)
    power_sim(t_generate, function(x) TRUE, n = 10, n_sims = 2)
    power_find_n(t_generate, t_analyse, target = 80)
  })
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
  withr::local_seed(1)
  expect_equal(boot_sig(data, means, n_boot = 200), c(x = TRUE, noise = FALSE))
})

mediation <- function() {
  path_model(
    paths = list(
      abs = c(x = -0.3),
      vig = c(x = 0.3),
      att = c(x = -0.3, abs = 0.3, vig = -0.3)
    ),
    var = c(x = 0.25),
    cor = c("abs ~~ vig" = -0.3)
  )
}

test_that("path_sim() draws data with the model's covariances", {
  withr::local_seed(1)
  data <- path_sim(
    mediation(),
    n = 1e5,
    exogenous = list(x = ~ rbinom(.x, 1, 0.5))
  )
  expect_named(data, c("x", "abs", "vig", "att"))
  expect_equal(unname(cov(data)), unname(mediation()$cov), tolerance = 0.03)
})

test_that("path_model() gives the variances and correlations that were asked", {
  # x and m are related through the path and through their residuals
  paths <- list(m = c(x = 0.3), y = c(x = 0.2, m = 0.4))
  model <- path_model(
    paths,
    var = c(x = 0.25, m = 4, y = 9),
    cor = c("x ~~ m" = 0.5, "m ~~ y" = 0.6)
  )
  # what the paths and residuals give, worked out in one step
  slopes <- matrix(0, 3, 3, dimnames = list(model$vars, model$vars))
  slopes["m", "x"] <- 0.3
  slopes["y", c("x", "m")] <- c(0.2, 0.4)
  total <- solve(diag(3) - slopes)
  implied <- total %*% model$residual_cov %*% t(total)
  expect_equal(unname(implied), unname(model$cov))
  expect_equal(diag(implied), c(x = 0.25, m = 4, y = 9))
  expect_equal(stats::cov2cor(implied)["x", "m"], 0.5)
  expect_equal(stats::cov2cor(implied)["m", "y"], 0.6)
})

test_that("path_model() stops at a name that is not in the model", {
  paths <- list(m = c(x = 0.3), y = c(m = 0.3))
  expect_snapshot(error = TRUE, {
    path_model(paths, var = c(X = 0.25))
    path_model(paths, cor = c("m ~~ X" = 0.2))
    path_model(list(y = c(m = 0.3), m = c(x = 0.3)))
    path_model(list(y = c(y = 0.3)))
  })
  expect_error(path_model(list(y = c(x = 0.1, x = 0.2))), "its own name")
})

test_that("path_model() and path_sim() reject bad input", {
  expect_error(path_model(list(y = c(x = 1.2))), "variance")
  expect_error(
    path_sim(mediation(), 10, exogenous = list(att = rnorm)),
    "not exogenous"
  )
})

test_that("path_sim() stops when a generator has another variance", {
  paths <- list(y = c(x = 0.5))
  coin <- list(x = ~ rbinom(.x, 1, 0.5))
  withr::local_seed(1)
  expect_snapshot(path_sim(path_model(paths), 20, coin), error = TRUE)
  # too large a variance too
  expect_error(
    path_sim(path_model(paths), 20, list(x = ~ rnorm(.x, sd = 1.2))),
    "variance"
  )

  # the right variance: no error in many small samples. The path is per unit of
  # x, so the correlation is 0.5 * sd(x)
  model <- path_model(paths, var = c(x = 0.25))
  expect_no_error(
    for (i in 1:200) {
      path_sim(model, 5, coin)
    }
  )
  expect_equal(
    with(path_sim(model, 1e5, coin), cor(x, y)),
    0.25,
    tolerance = 0.05
  )

  # looking at the variance uses none of your random numbers
  withr::local_seed(2)
  data <- path_sim(model, 20, coin)
  after <- runif(1)
  withr::local_seed(2)
  rnorm(40)
  expect_equal(data$x, rbinom(20, 1, 0.5))
  expect_equal(after, runif(1))

  # a generator that only works for this n cannot be looked at
  values <- c(0, 1, 0, 1)
  for (fixed in list(~values, ~ values[seq_len(.x)], ~ sample(values, .x))) {
    data <- path_sim(model, 4, list(x = fixed))
    expect_setequal(data$x, values)
  }
  expect_error(path_sim(model, 6, list(x = ~ c(0, 1))), "2 values")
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

test_that("power_sim() and power_find_n() follow the option mc.cores", {
  skip_on_os("windows")
  # significant only when it runs in another process than the test itself
  main <- Sys.getpid()
  in_worker <- function(data) c(worker = Sys.getpid() != main)
  sim <- function(...) {
    power_sim(identity, in_worker, n = 10, n_sims = 4, ...)$power[1]
  }
  find <- function(...) {
    suppressMessages(power_find_n(identity, in_worker, n_sims = 4, ...))$n
  }
  withr::local_options(mc.cores = 2)
  expect_equal(sim(), 1)
  expect_equal(find(), 10)
  expect_equal(sim(cores = 1), 0)
  expect_error(find(cores = 1), "below 0.8 even at n = 1000")
})
