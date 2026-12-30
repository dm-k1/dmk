test_that("parallel_analysis() matches psych::fa.parallel() on one core", {
  skip_if_not_installed("psych")
  withr::local_options(mc.cores = 1)
  x <- mtcars[, c("mpg", "cyl", "disp", "hp", "drat", "wt", "qsec")]
  withr::local_seed(1)
  ours <- parallel_analysis(x, n_iter = 20)
  withr::local_seed(1)
  utils::capture.output(
    theirs <- psych::fa.parallel(
      x,
      fa = "pc",
      sim = FALSE,
      cor = "cor",
      plot = FALSE
    )
  )
  expect_equal(ours$pc.values, theirs$pc.values)
  expect_equal(ours$pc.simr, unname(theirs$pc.simr))
  expect_equal(ours$ncomp, theirs$ncomp)
  expect_length(ours$pc.simr.ci, ncol(x))
})

test_that("parallel_analysis() counts all components when all are above", {
  # eigenvalues of 2 for the data, and 1 for every resample
  cor <- function(d) diag(ncol(d)) * if (identical(d, mtcars)) 2 else 1
  expect_equal(parallel_analysis(mtcars, cor, n_iter = 2)$ncomp, ncol(mtcars))
})

test_that("parallel_analysis() uses the correlation function it is given", {
  calls <- 0
  spearman <- function(d) {
    calls <<- calls + 1
    stats::cor(d, method = "spearman")
  }
  withr::local_options(mc.cores = 1)
  pa <- parallel_analysis(mtcars, spearman, n_iter = 5)
  expect_equal(calls, 1 + 5)
  expect_equal(
    pa$pc.values,
    eigen(stats::cor(mtcars, method = "spearman"))$values
  )
  expect_no_error(parallel_analysis(mtcars, ~ stats::cor(.x), n_iter = 2))
})

test_that("parallel_analysis() redraws resamples with missing correlations", {
  withr::local_options(mc.cores = 1)
  tries <- 0
  flaky <- function(d) {
    tries <<- tries + 1
    r <- stats::cor(d)
    if (tries == 2) {
      r[1, 2] <- NA
    } # the first resample
    r
  }
  pa <- parallel_analysis(mtcars, flaky, n_iter = 3)
  expect_equal(tries, 1 + 3 + 1)
  tries <- 0
  always_na <- function(d) {
    tries <<- tries + 1
    r <- stats::cor(d)
    if (!identical(d, mtcars)) {
      r[1, 2] <- NA
    }
    r
  }
  expect_error(
    parallel_analysis(mtcars, always_na, n_iter = 2, max_tries = 3),
    "missing values on 3 resampled data sets in a row"
  )
  expect_equal(tries, 1 + 2 * 3)
})

test_that("parallel_analysis() runs in parallel and leaves mc.cores alone", {
  skip_on_os("windows")
  withr::local_options(mc.cores = 2)
  inner <- function(d) {
    stopifnot(getOption("mc.cores") == 1 || identical(d, mtcars))
    stats::cor(d)
  }
  expect_no_error(parallel_analysis(mtcars, inner, n_iter = 4))
  expect_equal(getOption("mc.cores"), 2)
})

test_that("parallel_analysis() takes the quantile that is asked", {
  withr::local_options(mc.cores = 1)
  with_quant <- function(quant) {
    withr::local_seed(1)
    parallel_analysis(mtcars, n_iter = 2, quant = quant)
  }
  # halfway two values is their mean
  half <- with_quant(0.5)
  expect_equal(half$pc.simr.ci, half$pc.simr)
  expect_true(all(with_quant(0.9)$pc.simr.ci > half$pc.simr))
})

test_that("parallel_analysis() uses the `cores` it is given", {
  skip_on_os("windows")
  withr::local_options(mc.cores = 1)
  main <- Sys.getpid()
  in_worker <- function(d) {
    stopifnot(identical(d, mtcars) || Sys.getpid() != main)
    stats::cor(d)
  }
  expect_no_error(parallel_analysis(mtcars, in_worker, n_iter = 4, cores = 2))
  expect_error(parallel_analysis(mtcars, in_worker, n_iter = 4), "4 of 4")
  expect_error(parallel_analysis(mtcars, cores = 0), "cores")
})

test_that("parallel_analysis() gives the same on one core and on two", {
  skip_on_os("windows")
  # also when some resamples are drawn again
  sometimes_missing <- function(d) {
    r <- stats::cor(d)
    if (!identical(d, mtcars) && d$mpg[1] > 21) {
      r[1, 2] <- NA
    }
    r
  }
  results <- lapply(1:2, function(cores) {
    withr::local_seed(1)
    pa <- parallel_analysis(
      mtcars,
      sometimes_missing,
      n_iter = 20,
      cores = cores
    )
    list(pa, after = stats::runif(1))
  })
  expect_identical(results[[2]], results[[1]])
})

test_that("parallel_analysis() stops when a worker is lost", {
  skip_on_os("windows")
  main <- Sys.getpid()
  lost <- function(d) {
    if (Sys.getpid() != main) {
      tools::pskill(Sys.getpid(), tools::SIGKILL)
    }
    stats::cor(d)
  }
  expect_error(
    suppressWarnings(parallel_analysis(mtcars, lost, n_iter = 4, cores = 2)),
    "Resampling failed on 4 of 4"
  )
})

test_that("parallel_analysis() checks its arguments", {
  expect_error(parallel_analysis(1:3), "data frame or a matrix")
  expect_error(parallel_analysis(mtcars[1, ]), "two rows")
  expect_error(parallel_analysis(mtcars, quant = 1), "between 0 and 1")
  expect_error(parallel_analysis(mtcars, \(d) 1), "11 by 11")
  expect_error(
    parallel_analysis(mtcars, \(d) matrix(NA_real_, 11, 11)),
    "missing values for"
  )
})

test_that("scree_data() gives one row per component", {
  withr::local_seed(1)
  pa <- parallel_analysis(mtcars, n_iter = 10)
  d <- scree_data(pa)
  expect_s3_class(d, "data.frame")
  expect_named(d, c("k", "observed", "random"))
  expect_equal(d$k, seq_len(ncol(mtcars)))
  expect_equal(d$observed, pa$pc.values)
  expect_equal(d$random, pa$pc.simr.ci)
  expect_error(scree_data(list(a = 1)), "parallel_analysis")
  expect_error(scree_data(1:3), "parallel_analysis")
})
