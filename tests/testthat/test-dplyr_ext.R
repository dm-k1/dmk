test_that("count_share() counts and computes shares", {
  skip_if_not_installed("dplyr")
  out <- count_share(mtcars, cyl)
  expect_equal(sum(out$share), 1)
  expect_equal(out$n[out$cyl == 4], 11L)
  expect_equal(out$n[out$cyl == 6], 7L)
  expect_equal(out$n[out$cyl == 8], 14L)
  expect_named(out, c("cyl", "n", "share"))
})
