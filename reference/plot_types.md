# Plot types: layers for a kind of plot

Lists of layers for a kind of plot, for any data: add one to a
[`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html)
call, which holds the data and the mapping.

- `hist_layers()`, `density_layers()`: a histogram or density from the
  axis up.

- `heatmap_layers()`: square tiles with their values as text; map `x`,
  `y`, `fill` and `label`.

- `line_point_layers()`: a line with points.

- `dumbbell_layers()`: two values per row joined by a line; the colour
  legend shows the two column names.

- `dodged_point_layers()`, `dodged_estimate_layers()`: points or
  estimates with intervals per row (y), dodged by colour; map `x` (and
  `xmin`, `xmax`), `y` and `colour`.

- `estimate_layers()`: one estimate with its interval per row, with its
  label at the right; map `x`, `xmin`, `xmax`, `y` and `label`.

- `share_bar_layers()`: dodged bars of the share of each value within
  its group; map `x`, `fill` and `group`.

## Usage

``` r
hist_layers(...)
density_layers(...)
heatmap_layers(label_size = 3.5)
line_point_layers(mapping = NULL, ...)
dumbbell_layers(from, to, y, line_colour = "grey60")
dodged_point_layers(width = 0.5, size = 3)
dodged_estimate_layers(colours = NULL, width = 0.6)
estimate_layers(divider = NULL, room = 0.6,
  colour = okabe_ito[["blue"]])
share_bar_layers()
```

## Arguments

- ...:

  Further arguments passed to the geom.

- label_size:

  Text size, in mm.

- mapping:

  Aesthetic mapping, see
  [`ggplot2::aes()`](https://ggplot2.tidyverse.org/reference/aes.html).

- from, to, y:

  Column names, as strings.

- line_colour:

  Colour of the joining line.

- width:

  Dodging width.

- size:

  Point size.

- colours:

  A named vector of colours for the groups, or `NULL` for the default
  palette.

- divider:

  Y positions of divider lines, see
  [`group_dividers()`](https://dm-k1.github.io/dmk/reference/plot_elements.md).

- room:

  Room on the right for the labels, as a share of the range.

- colour:

  Point and interval colour.

## Value

A list of ggplot2 layers.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_elements`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`statistic_plots`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
[`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)

## Examples

``` r
library(ggplot2)
ggplot(mtcars, aes(mpg)) + hist_layers(bins = 15)


fits <- data.frame(
  term = c("wt", "hp", "qsec"),
  est = c(-3.9, -0.03, 0.9),
  lo = c(-5.4, -0.05, 0.3),
  hi = c(-2.4, -0.01, 1.5)
)
fits$label <- sprintf("%.2f [%.2f, %.2f]", fits$est, fits$lo, fits$hi)
ggplot(fits, aes(est, term, xmin = lo, xmax = hi, label = label)) +
  estimate_layers()
```
