test_that("perm_p() counts the observed value as a permutation", {
  permuted <- c(-3, -2, -1, 1, 2, 3)
  # two-sided: |values| >= 2.5 are 3 and -3
  expect_equal(perm_p(2.5, permuted), (2 + 1) / (6 + 1))
  # one-sided: values <= -1.5 are -3 and -2
  expect_equal(perm_p(-1.5, permuted, lower = TRUE), (2 + 1) / (6 + 1))
  # never zero
  expect_equal(perm_p(100, permuted), 1 / 7)
})

test_that("perm_p() works per column, with names and NA", {
  permuted <- cbind(a = c(1, 2, 3, NA), b = c(-1, -2, -3, -4))
  p <- perm_p(c(a = 2, b = -3), permuted, lower = c(FALSE, TRUE))
  expect_named(p, c("a", "b"))
  expect_equal(p[["a"]], (2 + 1) / (3 + 1)) # NA leaves n = 3
  expect_equal(p[["b"]], (2 + 1) / (4 + 1))
})

test_that("perm_p() gives NA for a missing observed value", {
  expect_equal(perm_p(NA_real_, 1:99), NA_real_)
  permuted <- cbind(a = c(1, 2, 3), b = c(-1, -2, -3))
  p <- perm_p(c(a = NaN, b = -2), permuted, lower = c(FALSE, TRUE))
  expect_equal(p, c(a = NA, b = 3 / 4))
})

test_that("perm_p() counts a tie that differs in the last decimal", {
  # every split of 10 values, so the right p-values are known: on whole numbers
  # there is no rounding
  whole <- c(0, 2, 7, 3, 2, 10, 12, 5, 6, 4)
  gaps <- function(values) {
    first <- utils::combn(10, 5)
    apply(first, 2, function(i) mean(values[-i]) - mean(values[i]))
  }
  exact <- gaps(whole)
  for (values in list(whole / 10, whole / 10 * 1e-6, whole / 10 + 100)) {
    permuted <- gaps(values)
    for (lower in c(FALSE, TRUE)) {
      p <- vapply(permuted, perm_p, 0, permuted = permuted, lower = lower)
      expected <- vapply(exact, perm_p, 0, permuted = exact, lower = lower)
      expect_equal(p, expected)
    }
  }
  # a real difference still counts, however small next to the others
  expect_equal(perm_p(1 + 1e-6, c(1, 1, 1e6)), 2 / 4)
  # no difference at all, with a rounding error
  expect_equal(perm_p(1e-17, c(0, 1, -1)), 4 / 4)
  # a statistic that is infinite
  expect_equal(perm_p(Inf, c(1, 2, Inf)), 2 / 4)
  expect_equal(perm_p(1, c(1, 2, Inf)), 4 / 4)
})

test_that("perm_p() checks its arguments", {
  expect_error(perm_p("a", 1:3), "numeric vector")
  expect_error(perm_p(c(1, 2), 1:3), "one numeric column")
  expect_error(perm_p(1, 1:3, lower = NA), "TRUE")
})

test_that("permute_groups() returns one row per permutation", {
  gap <- function(first, second) {
    c(mpg = mean(second$mpg) - mean(first$mpg), n = nrow(first))
  }
  withr::local_seed(1)
  permuted <- permute_groups(mtcars, "am", gap, n_perm = 20)
  expect_equal(dim(permuted), c(20, 2))
  expect_equal(colnames(permuted), c("mpg", "n"))
  # every split keeps the group sizes
  expect_true(all(permuted[, "n"] == sum(mtcars$am == 0)))
})

test_that("permute_groups() passes ... and accepts formulas", {
  withr::local_seed(1)
  shifted <- permute_groups(
    mtcars,
    "am",
    function(a, b, shift) shift,
    shift = 5,
    n_perm = 3
  )
  expect_equal(as.vector(shifted), c(5, 5, 5))
  lambda <- permute_groups(mtcars, "am", ~ nrow(.x), n_perm = 3)
  expect_equal(as.vector(lambda), rep(sum(mtcars$am == 0), 3))
})

test_that("permute_groups() shuffles within strata", {
  d <- data.frame(
    g = rep(c("x", "y"), times = 6),
    s = rep(c("p", "q"), each = 6),
    v = 1:12
  )
  # per split, the number of first-group rows in stratum p stays 3
  in_p <- function(first, second) sum(first$s == "p")
  withr::local_seed(1)
  permuted <- permute_groups(d, "g", in_p, n_perm = 25, strata = "s")
  expect_true(all(permuted == 3))

  d$s[1] <- NA
  expect_error(permute_groups(d, "g", in_p, strata = "s"), "missing values")
  # only in the rows that are compared
  d$g[1] <- "z"
  permuted <- permute_groups(d, "g", in_p, strata = "s", levels = c("x", "y"))
  expect_equal(unique(as.vector(permuted)), 2)
})

test_that("permute_groups() compares only `levels`, in the order given", {
  # the values say which group a row is from, and the groups differ in size
  d <- data.frame(g = rep(c("a", "b", "c", "d"), times = c(4, 2, 3, 4)))
  d$v <- match(d$g, letters)
  used <- function(first, second) {
    values <- c(first$v, second$v)
    c(first = nrow(first), lowest = min(values), highest = max(values))
  }
  withr::local_seed(1)
  for (levels in list(c("b", "c"), c("c", "b"))) {
    out <- permute_groups(d, "g", used, n_perm = 50, levels = levels)
    expected <- c(first = sum(d$g == levels[1]), lowest = 2, highest = 3)
    expect_equal(unique(out)[1, ], expected)
    expect_equal(nrow(unique(out)), 1)
  }
})

test_that("permute_groups() gives the exact permutation distribution", {
  d <- data.frame(g = rep(c("x", "y"), each = 3), v = c(1, 2, 4, 8, 16, 32))
  sum_of_first <- function(first, second) sum(first$v)
  # every way to choose 3 of the 6 rows is equally likely
  possible <- sort(utils::combn(d$v, 3, sum))
  withr::local_seed(1)
  out <- permute_groups(d, "g", sum_of_first, n_perm = 4000)
  shares <- table(factor(out, levels = possible)) / 4000
  expect_equal(sum(shares), 1)
  mcse <- sqrt(1 / 20 * 19 / 20 / 4000)
  expect_lt(max(abs(shares - 1 / 20)), 4 * mcse)
})

test_that("permute_groups() drops failed permutations with a warning", {
  withr::local_seed(1)
  flaky <- function(first, second) {
    if (stats::runif(1) < 0.5) stop("no") else 1
  }
  expect_warning(
    out <- permute_groups(mtcars, "am", flaky, n_perm = 20),
    "dropped"
  )
  expect_lt(nrow(out), 20)
  expect_error(
    permute_groups(mtcars, "am", function(a, b) stop("no"), n_perm = 3),
    "every permutation"
  )
})

test_that("permute_groups() checks its arguments", {
  expect_error(permute_groups(1:3, "am", mean), "data frame")
  expect_error(permute_groups(mtcars, "nope", mean), "not in")
  expect_error(
    permute_groups(mtcars, "am", mean, n_perm = 0),
    "positive whole number"
  )
})

test_that("permute_groups() says which levels it can compare", {
  d <- data.frame(g = c("a", "b", "c"), v = 1:3)
  expect_snapshot(error = TRUE, {
    permute_groups(d, "g", mean)
    permute_groups(d, "g", mean, levels = c("a", "A"))
    permute_groups(d, "g", mean, levels = c("a", "a"))
  })
})

test_that("permute_groups() stops at a missing label, also with levels", {
  d <- data.frame(g = c("a", "a", "b", "b", NA), v = 1:5)
  gap <- function(first, second) mean(second$v) - mean(first$v)
  expect_snapshot(permute_groups(d, "g", gap), error = TRUE)
  expect_error(
    permute_groups(d, "g", gap, levels = c("a", "b")),
    "must not have missing values"
  )
})

test_that("permute_groups() runs in parallel and leaves mc.cores alone", {
  skip_on_os("windows")
  withr::local_options(mc.cores = 2)
  withr::local_seed(1)
  workers <- permute_groups(
    mtcars,
    "am",
    function(a, b) getOption("mc.cores"),
    n_perm = 4
  )
  expect_equal(as.vector(workers), rep(1, 4))
  expect_equal(getOption("mc.cores"), 2)

  withr::local_options(mc.cores = NULL)
  permute_groups(mtcars, "am", function(a, b) 1, n_perm = 2)
  expect_null(getOption("mc.cores"))

  # `cores` as an argument: each worker is a process of its own
  process <- function(a, b) Sys.getpid()
  workers <- permute_groups(mtcars, "am", process, n_perm = 4, cores = 2)
  expect_length(unique(as.vector(workers)), 2)
  expect_error(
    permute_groups(mtcars, "am", process, cores = 0),
    "`cores` must be a single positive whole number"
  )
})

test_that("permute_groups() gives the same on one core and on two", {
  skip_on_os("windows")
  # one statistic uses random numbers itself
  noisy <- function(first, second) {
    c(gap = mean(second$mpg) - mean(first$mpg), noise = stats::rnorm(1))
  }
  for (kind in c("Mersenne-Twister", "L'Ecuyer-CMRG")) {
    results <- lapply(1:2, function(cores) {
      withr::local_seed(1)
      withr::local_seed(1, .rng_kind = kind)
      out <- permute_groups(mtcars, "am", noisy, n_perm = 20, cores = cores)
      list(out, after = stats::runif(1))
    })
    expect_identical(results[[2]], results[[1]])
    expect_length(unique(results[[1]][[1]][, "noise"]), 20)
  }
})
