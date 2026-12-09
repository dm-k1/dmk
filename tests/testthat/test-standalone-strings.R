test_that("str_squish_base() trims and collapses whitespace", {
  expect_equal(str_squish_base("  a   b\t c \n"), "a b c")
  expect_equal(str_squish_base(c("x  y", "z")), c("x y", "z"))
})
