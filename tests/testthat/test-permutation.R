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
})

test_that("permute_groups() uses levels and their order", {
  d <- data.frame(g = factor(c("b", "a", "b", "a", "c")), v = 1:5)
  first_levels <- function(first, second) nrow(first) * 10 + nrow(second)
  withr::local_seed(1)
  expect_error(
    permute_groups(d, "g", first_levels, n_perm = 2),
    "exactly two levels"
  )
  out <- permute_groups(d, "g", first_levels, n_perm = 2, levels = c("b", "c"))
  expect_true(all(out <= 21)) # labels a, b, b, c, a shuffled: at most 2 b's and 1 c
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

test_that("permute_groups() runs in parallel and leaves mc.cores alone", {
  skip_on_os("windows")
  skip_on_cran()
  withr::local_options(mc.cores = 2)
  withr::local_seed(1, .rng_kind = "L'Ecuyer-CMRG")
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
})
