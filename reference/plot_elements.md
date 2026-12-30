# Plot elements: reference lines, dividers and labels

Small ggplot2 pieces that the plot types in
[`plot_types()`](https://dm-k1.github.io/dmk/reference/plot_types.md)
are built from. Each returns a layer, scale or position to add to a
plot.

- `ref_line()`: a light vertical reference line, such as zero.

- `highlight_line()`: a thick vertical line in colour, such as an
  observed value.

- `y_from_zero()`: a y scale whose bars and densities start at the axis.

- `group_dividers()`: the y positions between groups of rows on a
  discrete y axis, for `divider_lines()`.

- `divider_lines()`: horizontal lines at those positions.

- `right_labels()`: text at the right edge of the panel; map `label` and
  `y`, and make room with `label_room()`.

- `label_room()`: an x expansion with room on the right for labels.

- `scale_fill_cor()`: a purple-white-green fill scale from `-limit` to
  `limit`, for correlations and differences.

- `scale_likert()`: an x or y scale with a break at every scale point,
  and room for a bar at the first and the last one.

## Usage

``` r
ref_line(xintercept, linetype = "solid", colour = "grey70")
highlight_line(xintercept, colour = okabe_ito[["vermillion"]],
  linetype = "solid")
y_from_zero(top = 0.05)
group_dividers(groups)
divider_lines(at, colour = "grey80")
right_labels(size = 3.5, colour = "grey30", ...)
label_room(room = 0.6, left = 0.05)
scale_fill_cor(limit = 1, ...)
scale_likert(aesthetics = c("x", "y"), points = 7, ...)
```

## Arguments

- xintercept:

  Where to draw the vertical line(s).

- linetype, colour:

  Line type and colour.

- top:

  Room above the highest value, as a share of the range.

- groups:

  The group of each row, top to bottom.

- at:

  Y positions of the lines. With none, no layer.

- size:

  Text size, in mm.

- room, left:

  Room on the right and the left, as a share of the range.

- limit:

  The largest absolute value on the scale. Larger ones get the same
  colour.

- aesthetics:

  `"x"` or `"y"`.

- points:

  The number of scale points.

- ...:

  Further arguments passed to the underlying ggplot2 function.

## Value

A ggplot2 layer, scale or expansion; `group_dividers()` returns a
numeric vector and `divider_lines()` `NULL` when `at` is empty.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_types`](https://dm-k1.github.io/dmk/reference/plot_types.md),
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`statistic_plots`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
[`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)

## Examples

``` r
library(ggplot2)
ggplot(mtcars, aes(mpg)) +
  geom_histogram(bins = 15) +
  y_from_zero() +
  highlight_line(mean(mtcars$mpg))


group_dividers(c("a", "a", "b", "b", "c"))
#> [1] 1.5 3.5
```
