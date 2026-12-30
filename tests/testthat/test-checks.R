test_that("check_count() accepts only a single positive whole number", {
  expect_no_error(check_count(1, "n"))
  expect_no_error(check_count(3, "n"))
  for (x in list(0, -1, 1.5, NA, Inf, 1:2, "1", NULL)) {
    expect_error(check_count(x, "n"), "`n` must be a single positive whole")
  }
})

test_that("check_between_0_and_1() leaves out 0 and 1 themselves", {
  expect_no_error(check_between_0_and_1(0.5, "alpha"))
  for (x in list(0, 1, 2, NA, c(0.1, 0.2), "0.5", NULL)) {
    expect_error(check_between_0_and_1(x, "alpha"), "`alpha` must be a single")
  }
})

test_that("check_column() names the argument and the column", {
  expect_no_error(check_column(mtcars, "mpg", "value"))
  expect_error(check_column(mtcars, "MPG", "value"), "MPG.*from `value`")
  expect_error(check_column(mtcars, "", "value"), "non-empty string")
})
