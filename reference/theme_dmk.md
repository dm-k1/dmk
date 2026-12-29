# A clean ggplot2 theme for papers

[`ggplot2::theme_classic()`](https://ggplot2.tidyverse.org/reference/ggtheme.html)
with a larger base size, bold titles, grey subtitles and facet labels
that look like panel titles.

## Usage

``` r
theme_dmk(base_size = 14, base_family = "", ...)
```

## Arguments

- base_size:

  Base font size, in points.

- base_family:

  Base font family.

- ...:

  Further arguments passed to
  [`ggplot2::theme_classic()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).

## Value

A ggplot2 theme.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_elements`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
[`plot_types`](https://dm-k1.github.io/dmk/reference/plot_types.md),
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`statistic_plots`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
[`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)

## Examples

``` r
library(ggplot2)
ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
  geom_point() +
  labs(title = "Heavier cars use more fuel", subtitle = "mtcars") +
  scale_colour_manual(values = unname(okabe_ito)) +
  theme_dmk()
```
