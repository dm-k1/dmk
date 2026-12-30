minus <- "\u2212"

test_that("apa_number() rounds, signs and separates thousands", {
  expect_equal(
    apa_number(c(-0.456, 1234.5, 0.5)),
    c(paste0(minus, "0.46"), "1,234.50", "0.50")
  )
  expect_equal(apa_number(-0.456, minus = "-"), "-0.46")
  expect_equal(apa_number(2, digits = 0), "2")
})

test_that("apa_number() prints values that round to zero without a sign", {
  expect_equal(apa_number(-0.001), "0.00")
})

test_that("apa_number() drops the leading zero on request and keeps the sign", {
  expect_equal(
    apa_number(c(-0.456, 0.3), leading_zero = FALSE),
    c(paste0(minus, ".46"), ".30")
  )
  expect_equal(apa_number(1.5, leading_zero = FALSE), "1.50")
})

test_that("apa_number() returns `na` for missing values", {
  expect_equal(apa_number(c(1, NA)), c("1.00", ""))
  expect_equal(apa_number(NA, na = "\u2014"), "\u2014")
})

test_that("apa_number() checks its input", {
  expect_error(apa_number("a"), "numeric")
  expect_error(apa_number(1, digits = 1.5), "whole number")
  expect_error(apa_number(1, digits = -1), "whole number")
  expect_error(apa_number(1, digits = Inf), "whole number")
})

test_that("apa_p() follows APA cut-offs", {
  expect_equal(
    apa_p(c(0, 0.0004, 0.034, 0.5, 0.9996, 1)),
    c("< .001", "< .001", ".034", ".500", "> .999", "> .999")
  )
  expect_equal(apa_p(c(0.004, 0.034), digits = 2), c("< .01", ".03"))
})

test_that("apa_p(with_sign = TRUE) gives text to follow 'p'", {
  expect_equal(apa_p(c(0.0004, 0.034), with_sign = TRUE), c("< .001", "= .034"))
})

test_that("apa_p() handles missing values and rejects impossible ones", {
  expect_equal(apa_p(c(NA, 0.2)), c("", ".200"))
  expect_error(apa_p(1.2), "between 0 and 1")
  expect_error(apa_p(-0.1), "between 0 and 1")
})

test_that("apa_ci() formats bounds in brackets", {
  expect_equal(
    apa_ci(c(-0.54, 0.12), c(-0.11, 0.34)),
    c(paste0("[", minus, "0.54, ", minus, "0.11]"), "[0.12, 0.34]")
  )
  expect_equal(apa_ci(0.12, 0.34, leading_zero = FALSE), "[.12, .34]")
  expect_equal(apa_ci(c(0.1, NA), c(NA, 0.2)), c("", ""))
  expect_error(apa_ci(1:2, 1), "same length")
})

test_that("apa_df() keeps decimals only for fractional df", {
  expect_equal(apa_df(c(58, 57.344, 1200, NA)), c("58", "57.34", "1200", ""))
})

test_that("apa_test() builds the result text for each statistic", {
  expect_equal(
    apa_test("t", 2.314, 0.025, df1 = 58),
    "*t*(58) = 2.31, *p* = .025"
  )
  expect_equal(
    apa_test("F", 5.97, 0.0002, df1 = 4, df2 = 124),
    "*F*(4, 124) = 5.97, *p* < .001"
  )
  expect_equal(
    apa_test("chi2", 555, 0.00001, df1 = 45, markdown = FALSE),
    "\u03c7\u00b2(45) = 555.00, p < .001"
  )
  expect_equal(
    apa_test("r", -0.234, 0.03, df1 = 98),
    paste0("*r*(98) = ", minus, ".23, *p* = .030")
  )
  expect_equal(apa_test("z", 1.96, 0.05), "*z* = 1.96, *p* = .050")
})

test_that("apa_test() is vectorised and returns `na` for missing results", {
  expect_equal(
    apa_test("t", c(2, NA), c(0.04, 0.5), df1 = c(10, 12.5), markdown = FALSE),
    c("t(10) = 2.00, p = .040", "")
  )
})

test_that("no values give no text", {
  none <- numeric()
  expect_equal(apa_number(none), character())
  expect_equal(apa_p(none, with_sign = TRUE), character())
  expect_equal(apa_ci(none, none), character())
  expect_equal(apa_df(none), character())
  expect_equal(apa_test("t", none, none, df1 = none), character())
  expect_equal(apa_test("t", none, none, df1 = 5), character())
})

test_that("apa_df() accepts infinite degrees of freedom", {
  expect_equal(apa_df(c(Inf, 5, 6.5)), c("Inf", "5", "6.50"))
})

test_that("apa_test() returns `na` when the degrees of freedom are missing", {
  out <- apa_test("t", c(2, 3), 0.04, df1 = c(NA, 9), na = "-")
  expect_equal(out, c("-", "*t*(9) = 3.00, *p* = .040"))
  expect_equal(apa_test("F", 2, 0.04, df1 = 1, df2 = NA, na = "-"), "-")
})

test_that("apa_test() does not mix values of different lengths", {
  expect_error(apa_test("z", c(1, 2, 3, 4), c(0.1, 0.2)), "same length")
  expect_error(apa_test("t", c(1, 2), 0.1, df1 = 1:3), "same length")
  expect_length(apa_test("F", c(1, 2), 0.1, df1 = 1, df2 = 1:2), 2)
})

test_that("apa_test() asks for the degrees of freedom it needs", {
  expect_error(apa_test("t", 2, 0.04), "df1")
  expect_error(apa_test("F", 2, 0.04, df1 = 1), "df2")
  expect_error(apa_test("q", 2, 0.04), "statistic")
})

test_that("apa_test() works on a fitted t-test", {
  res <- t.test(extra ~ group, data = sleep)
  out <- apa_test("t", res$statistic, res$p.value, df1 = res$parameter)
  expect_match(out, "^\\*t\\*\\(17\\.78\\) = ")
})
