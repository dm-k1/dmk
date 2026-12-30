# The tests of the Bayes factor code that need no Stan. The others are in
# test-bayes-factor.R

test_that("bridgestan_density() only takes a model from brms", {
  expect_error(bridgestan_density(y ~ x1), "must be a model from")
})

test_that("bayes_factor() asks for the packages that it needs", {
  asked <- NULL
  local_mocked_bindings(
    check_installed = function(pkg, ...) {
      asked <<- pkg
      stop("not installed")
    },
    .package = "rlang"
  )
  expect_error(bayes_factor(1, 2), "not installed")
  expect_setequal(asked, c("bridgesampling", "brms"))
})
