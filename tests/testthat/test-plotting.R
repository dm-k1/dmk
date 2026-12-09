test_that("okabe_ito has eight named hex colours", {
  expect_length(okabe_ito, 8)
  expect_true(all(grepl("^#[0-9A-F]{6}$", okabe_ito)))
  expect_false(anyNA(names(okabe_ito)))
})

test_that("theme_dmk() is a complete theme with bold titles", {
  skip_if_not_installed("ggplot2")
  theme <- theme_dmk(base_size = 11)
  expect_true(ggplot2::is_theme(theme))
  expect_true(attr(theme, "complete"))
  expect_equal(theme$text$size, 11)
  expect_equal(theme$plot.title$face, "bold")
})

test_that("set_theme_dmk() sets the defaults and returns the old ones", {
  skip_if_not_installed("ggplot2")
  withr::defer(ggplot2::theme_set(ggplot2::theme_grey()))
  withr::local_options(
    ggplot2.discrete.colour = NULL,
    ggplot2.discrete.fill = NULL
  )
  ggplot2::theme_set(ggplot2::theme_grey())

  old <- set_theme_dmk()
  expect_equal(getOption("ggplot2.discrete.colour"), unname(okabe_ito))
  expect_equal(ggplot2::theme_get()$plot.title$face, "bold")

  ggplot2::theme_set(old$theme)
  options(old$options)
  expect_null(getOption("ggplot2.discrete.colour"))
  expect_null(ggplot2::theme_get()$plot.title$face)
})
