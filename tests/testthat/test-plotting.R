test_that("okabe_ito has eight named hex colours", {
  expect_length(okabe_ito, 8)
  expect_true(all(grepl("^#[0-9A-F]{6}$", okabe_ito)))
  expect_false(anyNA(names(okabe_ito)))
})

skip_if_not_installed("ggplot2")

test_that("theme_dmk() is a complete theme with bold titles", {
  theme <- theme_dmk(base_size = 11)
  expect_true(ggplot2::is_theme(theme))
  expect_true(attr(theme, "complete"))
  expect_equal(theme$text$size, 11)
  expect_equal(theme$plot.title$face, "bold")
})

test_that("set_theme_dmk() sets the defaults and returns the old ones", {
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

test_that("set_theme_dmk(geoms = TRUE) sets geom defaults and can undo", {
  withr::defer(ggplot2::theme_set(ggplot2::theme_grey()))
  withr::local_options(
    ggplot2.discrete.colour = NULL,
    ggplot2.discrete.fill = NULL
  )
  old <- set_theme_dmk()
  expect_null(old$geoms)
  options(old$options)

  old <- set_theme_dmk(geoms = TRUE)
  withr::defer(Map(ggplot2::update_geom_defaults, names(old$geoms), old$geoms))
  expect_named(old$geoms, c("point", "line", "bar", "density", "tile"))
  expect_equal(ggplot2::GeomPoint$default_aes$size, 2.5)
  expect_equal(ggplot2::GeomBar$default_aes$colour, "white")

  Map(ggplot2::update_geom_defaults, names(old$geoms), old$geoms)
  expect_false(identical(ggplot2::GeomPoint$default_aes$size, 2.5))
  options(old$options)
})

# Build a plot and return its layer data, to check what the layers draw.
built <- function(plot) ggplot2::ggplot_build(plot)$data

test_that("plot elements build", {
  expect_equal(group_dividers(c("a", "a", "b", "b", "c")), c(1.5, 3.5))
  expect_equal(group_dividers(c("a", "a")), numeric(0))
  expect_null(divider_lines(numeric(0)))
  expect_equal(label_room(0.5, 0.1), ggplot2::expansion(mult = c(0.1, 0.5)))
  expect_equal(scale_fill_cor(0.5)$limits, c(-0.5, 0.5))
  expect_error(scale_likert("z"), "aesthetics")

  p <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) +
    ggplot2::geom_histogram(bins = 10) +
    y_from_zero() +
    ref_line(0) +
    highlight_line(20)
  data <- built(p)
  expect_equal(data[[3]]$xintercept, 20)
  expect_equal(data[[3]]$colour, okabe_ito[["vermillion"]])
})

test_that("scale_likert() keeps the bars at the ends", {
  plot_items <- function(item) {
    ggplot2::ggplot(data.frame(item = item), ggplot2::aes(item))
  }
  p <- plot_items(rep(1:5, times = 1:5))
  for (bars in list(
    ggplot2::geom_bar(),
    ggplot2::geom_histogram(binwidth = 1)
  )) {
    expect_no_warning(data <- built(p + bars + scale_likert(points = 5))[[1]])
    data <- data[data$count > 0, ]
    expect_equal(data$x, 1:5)
    expect_equal(data$count, 1:5)
    expect_false(anyNA(data[c("xmin", "xmax")]))
  }
  expect_equal(scale_likert("y", points = 5)$breaks, 1:5)
  # a value that is not on the scale is still left out, with ggplot2's warning
  off <- plot_items(c(1:5, 9)) + ggplot2::geom_bar() + scale_likert(points = 5)
  expect_warning(built(off), "Removed 1 row")
})

test_that("plot types build", {
  ggplot <- ggplot2::ggplot
  aes <- ggplot2::aes

  expect_length(built(ggplot(mtcars, aes(mpg)) + hist_layers(bins = 5)), 1)
  expect_length(built(ggplot(mtcars, aes(mpg)) + density_layers()), 1)

  cors <- data.frame(x = c("a", "b"), y = c("a", "b"), r = c(1, -0.2))
  p <- ggplot(cors, aes(x, y, fill = r, label = r)) + cor_layers()
  expect_length(built(p), 2)

  d <- data.frame(a = 1:3, b = 2:4, y = c("p", "q", "r"))
  expect_length(
    built(ggplot(d, aes(y = y)) + dumbbell_layers("a", "b", "y")),
    3
  )

  fits <- data.frame(
    term = c("a", "b"),
    est = 1:2,
    lo = 0:1,
    hi = 2:3,
    g = c("m", "n"),
    label = "x"
  )
  p <- ggplot(fits, aes(est, term, xmin = lo, xmax = hi, label = label)) +
    estimate_layers(divider = 1.5)
  expect_length(built(p), 4)
  p <- ggplot(fits, aes(est, term, xmin = lo, xmax = hi, colour = g)) +
    dodged_estimate_layers(c(m = "red", n = "blue"))
  expect_setequal(built(p)[[2]]$colour, c("red", "blue"))
  p <- ggplot(fits, aes(est, term, colour = g)) + dodged_point_layers()
  expect_length(built(p), 1)

  p <- ggplot(
    mtcars,
    aes(factor(gear), fill = factor(am), group = factor(am))
  ) +
    share_bar_layers()
  shares <- built(p)[[1]]
  expect_equal(sum(shares$y[shares$group == 1]), 1)

  p <- ggplot(mtcars, aes(wt, mpg)) + line_point_layers()
  expect_length(built(p), 2)
})

test_that("statistic plots build", {
  ggplot <- ggplot2::ggplot
  aes <- ggplot2::aes
  withr::local_seed(1)
  pa <- parallel_analysis(mtcars, n_iter = 10)

  p <- ggplot(scree_data(pa), aes(k)) + scree_layers(top = 10)
  data <- built(p)
  expect_equal(data[[1]]$y, pa$pc.simr.ci)
  expect_equal(data[[3]]$y, pa$pc.values)
  expect_equal(p$labels$y, "Eigenvalue")

  single <- scree_plot(pa, title = "mtcars")
  expect_s3_class(single, "ggplot")
  expect_equal(single$labels$title, "mtcars")

  x <- data.frame(x = stats::rnorm(50))
  p <- ggplot(x, aes(x)) + perm_layers(1.5, 0.02)
  expect_equal(p$labels$subtitle, "observed = 1.50, p = 0.020")
  expect_length(built(p), 2)

  p <- ggplot(x, aes(x)) +
    posterior_difference_layers(c(-1, 1), rope = c(-0.1, 0.1))
  expect_length(built(p), 4)
  p <- ggplot(x, aes(x)) + posterior_difference_layers(c(-1, 1))
  expect_length(built(p), 3)

  bf <- data.frame(bf = c(0.2, 5), y = c("a", "b"), label = c("0.2", "5"))
  p <- ggplot(bf, aes(bf, y, label = label)) + bayes_factor_layers()
  expect_length(built(p), 4)
})

test_that("a correlation beyond the limit does not look like none", {
  cors <- data.frame(x = letters[1:5], y = "y", r = c(0.6, 0.5, -0.9, 0, NA))
  p <- ggplot2::ggplot(cors, ggplot2::aes(x, y, fill = r, label = r)) +
    cor_layers(limit = 0.5)
  fill <- built(p)[[1]]$fill
  expect_equal(fill[1], fill[2])
  expect_false(fill[3] == fill[4])
  expect_equal(fill[4:5], c("#FFFFFF", "white"))
})

test_that("perm_layers() does not show a p value of zero", {
  subtitle <- function(p) {
    plot <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg)) + perm_layers(1, p)
    plot$labels$subtitle
  }
  expect_equal(subtitle(0.0002), "observed = 1.00, p < 0.001")
  expect_equal(subtitle(0.001), "observed = 1.00, p = 0.001")
})

test_that("scree_plot() stops at something else than a parallel analysis", {
  expect_error(scree_plot(list(a = 1)), "parallel_analysis")
  expect_error(scree_plot(list()), "parallel_analysis")
})

test_that("scree_plot() and wrap_panels() combine panels", {
  skip_if_not_installed("patchwork")
  withr::local_seed(1)
  pa <- parallel_analysis(mtcars, n_iter = 10)
  panels <- scree_plot(list(A = pa, B = pa), colours = "red", title = "Both")
  expect_s3_class(panels, "patchwork")
  expect_equal(panels$patches$annotation$title, "Both")
  expect_equal(panels[[1]]$labels$title, "A")
})
