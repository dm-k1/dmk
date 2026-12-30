# Code: R/standalone-dmk-theme.R (also copied into projects as a
# standalone file). Documentation only here.

#' Okabe-Ito colour palette
#'
#' Eight colours that stay distinguishable with the common forms of colour
#' blindness (Okabe & Ito, 2008), in the order used for groups: blue,
#' vermillion, bluish green, orange, sky blue, reddish purple, yellow and
#' grey. Black, the palette's first colour in the original, is left out
#' because it reads as a default rather than a group.
#'
#' @format A named character vector of eight hex colours.
#' @references Okabe, M., & Ito, K. (2008). *Color universal design (CUD):
#'   How to make figures and presentations that are friendly to colorblind
#'   people.* <https://jfly.uni-koeln.de/color/>
#' @family plotting
#' @name okabe_ito
#' @usage okabe_ito
#' @export
#' @examples
#' okabe_ito
#' okabe_ito[c("blue", "vermillion")]
NULL

#' A clean ggplot2 theme for papers
#'
#' [ggplot2::theme_classic()] with a larger base size, bold titles, grey
#' subtitles and facet labels that look like panel titles.
#'
#' @param base_size Base font size, in points.
#' @param base_family Base font family.
#' @param ... Further arguments passed to [ggplot2::theme_classic()].
#' @return A ggplot2 theme.
#' @family plotting
#' @name theme_dmk
#' @usage theme_dmk(base_size = 14, base_family = "", ...)
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
#'   geom_point() +
#'   labs(title = "Heavier cars use more fuel", subtitle = "mtcars") +
#'   scale_colour_manual(values = unname(okabe_ito)) +
#'   theme_dmk()
NULL

#' Use theme_dmk() and the Okabe-Ito colours for every plot
#'
#' Sets [theme_dmk()] as the default ggplot2 theme and [okabe_ito] as the
#' default discrete colour and fill palette, for the rest of the session.
#' Call it once at the top of a script or notebook. Loading dmk does not do
#' this by itself.
#'
#' @param base_size Base font size, in points.
#' @param base_family Base font family.
#' @param geoms If `TRUE`, also set the geom defaults the layers in
#'   [plot_elements()] were made with: blue points of size 2.5, lines of
#'   width 1, blue bars with white borders, see-through densities and tiles
#'   with white borders.
#' @param ... Further arguments passed to [ggplot2::theme_classic()].
#' @return The previous theme, options and geom defaults, invisibly, as a
#'   list with `theme`, `options` and `geoms` (`NULL` unless
#'   `geoms = TRUE`). Pass them to [ggplot2::theme_set()], [options()] and
#'   [ggplot2::update_geom_defaults()] to undo the change.
#' @family plotting
#' @name set_theme_dmk
#' @usage set_theme_dmk(base_size = 14, base_family = "", geoms = FALSE, ...)
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' old <- set_theme_dmk()
#' library(ggplot2)
#' ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
#'   geom_point()
#'
#' # undo
#' ggplot2::theme_set(old$theme)
#' options(old$options)
#'
#' # with geom defaults, and undo them too
#' old <- set_theme_dmk(geoms = TRUE)
#' ggplot2::theme_set(old$theme)
#' options(old$options)
#' Map(ggplot2::update_geom_defaults, names(old$geoms), old$geoms)
NULL

# Code: R/standalone-dmk-plot-layers.R (also copied into projects as a
# standalone file). Documentation only here.

#' Plot elements: reference lines, dividers and labels
#'
#' @description
#' Small ggplot2 pieces that the plot types in [plot_types()] are built from.
#' Each returns a layer, scale or position to add to a plot.
#'
#' * `ref_line()`: a light vertical reference line, such as zero.
#' * `highlight_line()`: a thick vertical line in colour, such as an
#'   observed value.
#' * `y_from_zero()`: a y scale whose bars and densities start at the axis.
#' * `group_dividers()`: the y positions between groups of rows on a
#'   discrete y axis, for `divider_lines()`.
#' * `divider_lines()`: horizontal lines at those positions.
#' * `right_labels()`: text at the right edge of the panel; map `label` and
#'   `y`, and make room with `label_room()`.
#' * `label_room()`: an x expansion with room on the right for labels.
#' * `scale_fill_cor()`: a purple-white-green fill scale from `-limit` to
#'   `limit`, for correlations and differences.
#' * `scale_likert()`: an x or y scale with a break at every scale point, and
#'   room for a bar at the first and the last one.
#'
#' @param xintercept Where to draw the vertical line(s).
#' @param linetype,colour Line type and colour.
#' @param top Room above the highest value, as a share of the range.
#' @param groups The group of each row, top to bottom.
#' @param at Y positions of the lines. With none, no layer.
#' @param size Text size, in mm.
#' @param room,left Room on the right and the left, as a share of the range.
#' @param limit The largest absolute value on the scale. Larger ones get the
#'   same colour.
#' @param aesthetics `"x"` or `"y"`.
#' @param points The number of scale points.
#' @param ... Further arguments passed to the underlying ggplot2 function.
#' @return A ggplot2 layer, scale or expansion; `group_dividers()` returns a
#'   numeric vector and `divider_lines()` `NULL` when `at` is empty.
#' @family plotting
#' @name plot_elements
#' @aliases ref_line highlight_line y_from_zero group_dividers divider_lines
#'   right_labels label_room scale_fill_cor scale_likert
#' @usage
#' ref_line(xintercept, linetype = "solid", colour = "grey70")
#' highlight_line(xintercept, colour = okabe_ito[["vermillion"]],
#'   linetype = "solid")
#' y_from_zero(top = 0.05)
#' group_dividers(groups)
#' divider_lines(at, colour = "grey80")
#' right_labels(size = 3.5, colour = "grey30", ...)
#' label_room(room = 0.6, left = 0.05)
#' scale_fill_cor(limit = 1, ...)
#' scale_likert(aesthetics = c("x", "y"), points = 7, ...)
#' @export ref_line highlight_line y_from_zero group_dividers divider_lines
#' @export right_labels label_room scale_fill_cor scale_likert
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' ggplot(mtcars, aes(mpg)) +
#'   geom_histogram(bins = 15) +
#'   y_from_zero() +
#'   highlight_line(mean(mtcars$mpg))
#'
#' group_dividers(c("a", "a", "b", "b", "c"))
NULL

#' Plot types: layers for a kind of plot
#'
#' @description
#' Lists of layers for a kind of plot, for any data: add one to a
#' [ggplot2::ggplot()] call, which holds the data and the mapping.
#'
#' * `hist_layers()`, `density_layers()`: a histogram or density from the
#'   axis up.
#' * `heatmap_layers()`: square tiles with their values as text; map `x`,
#'   `y`, `fill` and `label`.
#' * `line_point_layers()`: a line with points.
#' * `dumbbell_layers()`: two values per row joined by a line; the colour
#'   legend shows the two column names.
#' * `dodged_point_layers()`, `dodged_estimate_layers()`: points or
#'   estimates with intervals per row (y), dodged by colour; map `x` (and
#'   `xmin`, `xmax`), `y` and `colour`.
#' * `estimate_layers()`: one estimate with its interval per row, with its
#'   label at the right; map `x`, `xmin`, `xmax`, `y` and `label`.
#' * `share_bar_layers()`: dodged bars of the share of each value within
#'   its group; map `x`, `fill` and `group`.
#'
#' @param ... Further arguments passed to the geom.
#' @param label_size Text size, in mm.
#' @param mapping Aesthetic mapping, see [ggplot2::aes()].
#' @param from,to,y Column names, as strings.
#' @param line_colour Colour of the joining line.
#' @param width Dodging width.
#' @param size Point size.
#' @param colours A named vector of colours for the groups, or `NULL` for
#'   the default palette.
#' @param divider Y positions of divider lines, see [group_dividers()].
#' @param room Room on the right for the labels, as a share of the range.
#' @param colour Point and interval colour.
#' @return A list of ggplot2 layers.
#' @family plotting
#' @name plot_types
#' @aliases hist_layers density_layers heatmap_layers line_point_layers
#'   dumbbell_layers dodged_point_layers dodged_estimate_layers estimate_layers
#'   share_bar_layers
#' @usage
#' hist_layers(...)
#' density_layers(...)
#' heatmap_layers(label_size = 3.5)
#' line_point_layers(mapping = NULL, ...)
#' dumbbell_layers(from, to, y, line_colour = "grey60")
#' dodged_point_layers(width = 0.5, size = 3)
#' dodged_estimate_layers(colours = NULL, width = 0.6)
#' estimate_layers(divider = NULL, room = 0.6,
#'   colour = okabe_ito[["blue"]])
#' share_bar_layers()
#' @export hist_layers density_layers heatmap_layers line_point_layers
#' @export dumbbell_layers dodged_point_layers dodged_estimate_layers
#' @export estimate_layers share_bar_layers
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' ggplot(mtcars, aes(mpg)) + hist_layers(bins = 15)
#'
#' fits <- data.frame(
#'   term = c("wt", "hp", "qsec"),
#'   est = c(-3.9, -0.03, 0.9),
#'   lo = c(-5.4, -0.05, 0.3),
#'   hi = c(-2.4, -0.01, 1.5)
#' )
#' fits$label <- sprintf("%.2f [%.2f, %.2f]", fits$est, fits$lo, fits$hi)
#' ggplot(fits, aes(est, term, xmin = lo, xmax = hi, label = label)) +
#'   estimate_layers()
NULL

#' Statistic plots: correlations, scree, permutations, posteriors
#'
#' @description
#' Plot types with the details of one statistic.
#'
#' * `cor_layers()`: a correlation heatmap; map `x`, `y`, `fill` (the
#'   correlation) and `label`.
#' * `scree_layers()`: observed eigenvalues against the random-data
#'   cut-off, for data from [scree_data()]; map `x = k`. Give panels the
#'   same `top` to compare them.
#' * `scree_plot()`: the whole scree plot for one [parallel_analysis()]
#'   result, or panels side by side for a named list of them (needs
#'   patchwork).
#' * `perm_layers()`: a permutation distribution with the observed value;
#'   map `x` to the permuted statistics.
#' * `posterior_difference_layers()`: a posterior density with its interval
#'   and, optionally, a region of practical equivalence; map `x` to the
#'   draws.
#' * `bayes_factor_layers()`: Bayes factors on a log scale with lines at
#'   1/3, 1 and 3 and labels at the right; map `x`, `y` and `label`.
#'
#' @param limit The largest absolute correlation on the fill scale. Larger ones
#'   get the same colour.
#' @param label_size Text size, in mm.
#' @param colour,colours Line and point colour; for `scree_plot()` one per
#'   panel (by default the [okabe_ito] colours in order).
#' @param top The top of the y axis, or `NA` for the largest value.
#' @param pa The result of [parallel_analysis()], or a named list of them.
#' @param title A title above the plot or panels.
#' @param observed The observed statistic.
#' @param p Its p value.
#' @param bins Number of histogram bins.
#' @param fill Histogram fill.
#' @param interval The interval bounds, such as a 95% credible interval.
#' @param rope The bounds of the region of practical equivalence, or `NULL`.
#' @param room Room on the right for the labels, as a share of the range.
#' @return A list of ggplot2 layers; `scree_plot()` returns a plot.
#' @family plotting
#' @name statistic_plots
#' @aliases cor_layers scree_layers scree_plot perm_layers
#'   posterior_difference_layers bayes_factor_layers
#' @usage
#' cor_layers(limit = 1, label_size = 3.5)
#' scree_layers(colour = okabe_ito[["blue"]], top = NA)
#' scree_plot(pa, colours = NULL, title = NULL)
#' perm_layers(observed, p, bins = 40, fill = "grey80")
#' posterior_difference_layers(interval, rope = NULL,
#'   colour = okabe_ito[["vermillion"]])
#' bayes_factor_layers(room = 0.6, colour = okabe_ito[["blue"]])
#' @export cor_layers scree_layers scree_plot perm_layers
#' @export posterior_difference_layers bayes_factor_layers
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' set.seed(1)
#' pa <- parallel_analysis(mtcars, n_iter = 50)
#' ggplot(scree_data(pa), aes(k)) + scree_layers()
#' scree_plot(pa, title = "mtcars")
#'
#' r <- cor(mtcars[1:4])
#' cors <- data.frame(
#'   x = colnames(r)[col(r)],
#'   y = rownames(r)[row(r)],
#'   r = c(r)
#' )
#' ggplot(cors, aes(x, y, fill = r, label = sprintf("%.2f", r))) +
#'   cor_layers()
NULL

#' Put plots side by side
#'
#' [patchwork::wrap_plots()] with one legend for all panels, at the top, and
#' an optional title above them.
#'
#' @param plots A list of ggplot2 plots.
#' @param title A title above the panels.
#' @param axes How to share axes: `"keep"`, `"collect"`, `"collect_x"` or
#'   `"collect_y"`, see [patchwork::plot_layout()].
#' @param guides How to share legends, see [patchwork::plot_layout()].
#' @param ... Further arguments passed to [patchwork::wrap_plots()], such as
#'   `nrow`.
#' @return A patchwork.
#' @family plotting
#' @name wrap_panels
#' @usage wrap_panels(plots, title = NULL, axes = "keep", guides = "collect",
#'   ...)
#' @export
#' @examplesIf rlang::is_installed(c("ggplot2", "patchwork"))
#' library(ggplot2)
#' plots <- list(
#'   ggplot(mtcars, aes(wt, mpg)) + geom_point(),
#'   ggplot(mtcars, aes(hp, mpg)) + geom_point()
#' )
#' wrap_panels(plots, title = "Fuel use", nrow = 1, axes = "collect_y")
NULL
