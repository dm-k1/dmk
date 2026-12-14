# Put plots side by side

[`patchwork::wrap_plots()`](https://patchwork.data-imaginist.com/reference/wrap_plots.html)
with one legend for all panels, at the top, and an optional title above
them.

## Usage

``` r
wrap_panels(plots, title = NULL, axes = "keep", guides = "collect",
  ...)
```

## Arguments

- plots:

  A list of ggplot2 plots.

- title:

  A title above the panels.

- axes:

  How to share axes: `"keep"`, `"collect"`, `"collect_x"` or
  `"collect_y"`, see
  [`patchwork::plot_layout()`](https://patchwork.data-imaginist.com/reference/plot_layout.html).

- guides:

  How to share legends, see
  [`patchwork::plot_layout()`](https://patchwork.data-imaginist.com/reference/plot_layout.html).

- ...:

  Further arguments passed to
  [`patchwork::wrap_plots()`](https://patchwork.data-imaginist.com/reference/wrap_plots.html),
  such as `nrow`.

## Value

A patchwork.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_elements`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
[`plot_types`](https://dm-k1.github.io/dmk/reference/plot_types.md),
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`statistic_plots`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md)

## Examples

``` r
library(ggplot2)
plots <- list(
  ggplot(mtcars, aes(wt, mpg)) + geom_point(),
  ggplot(mtcars, aes(hp, mpg)) + geom_point()
)
wrap_panels(plots, title = "Fuel use", nrow = 1, axes = "collect_y")
```
