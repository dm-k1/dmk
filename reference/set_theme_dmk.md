# Use theme_dmk() and the Okabe-Ito colours for every plot

Sets [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md)
as the default ggplot2 theme and
[okabe_ito](https://dm-k1.github.io/dmk/reference/okabe_ito.md) as the
default discrete colour and fill palette, for the rest of the session.
Call it once at the top of a script or notebook. Loading dmk does not do
this by itself.

## Usage

``` r
set_theme_dmk(base_size = 14, base_family = "", geoms = FALSE, ...)
```

## Arguments

- base_size:

  Base font size, in points.

- base_family:

  Base font family.

- geoms:

  If `TRUE`, also set the geom defaults the layers in
  [`plot_elements()`](https://dm-k1.github.io/dmk/reference/plot_elements.md)
  were made with: blue points of size 2.5, lines of width 1, blue bars
  with white borders, see-through densities and tiles with white
  borders.

- ...:

  Further arguments passed to
  [`ggplot2::theme_classic()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).

## Value

The previous theme, options and geom defaults, invisibly, as a list with
`theme`, `options` and `geoms` (`NULL` unless `geoms = TRUE`). Pass them
to
[`ggplot2::theme_set()`](https://ggplot2.tidyverse.org/reference/get_theme.html),
[`options()`](https://rdrr.io/r/base/options.html) and
[`ggplot2::update_geom_defaults()`](https://ggplot2.tidyverse.org/reference/update_defaults.html)
to undo the change.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_elements`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
[`plot_types`](https://dm-k1.github.io/dmk/reference/plot_types.md),
[`statistic_plots`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
[`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)

## Examples

``` r
old <- set_theme_dmk()
library(ggplot2)
ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
  geom_point()


# undo
ggplot2::theme_set(old$theme)
options(old$options)

# with geom defaults, and undo them too
old <- set_theme_dmk(geoms = TRUE)
ggplot2::theme_set(old$theme)
options(old$options)
Map(ggplot2::update_geom_defaults, names(old$geoms), old$geoms)
#> $point
#> Aesthetic mapping: 
#> * `shape`  -> `from_theme(pointshape)`
#> * `colour` -> "#0072B2"
#> * `fill`   -> `from_theme(fill %||% NA)`
#> * `size`   -> 2.5
#> * `alpha`  -> NA
#> * `stroke` -> `from_theme(borderwidth)`
#> 
#> $line
#> Aesthetic mapping: 
#> * `colour`    -> `from_theme(colour %||% ink)`
#> * `linewidth` -> 1
#> * `linetype`  -> `from_theme(linetype)`
#> * `alpha`     -> NA
#> 
#> $bar
#> Aesthetic mapping: 
#> * `colour`    -> "white"
#> * `fill`      -> "#0072B2"
#> * `linewidth` -> `from_theme(borderwidth)`
#> * `linetype`  -> `from_theme(bordertype)`
#> * `alpha`     -> NA
#> * `width`     -> 0.9
#> 
#> $density
#> Aesthetic mapping: 
#> * `colour`    -> `from_theme(colour %||% ink)`
#> * `fill`      -> `from_theme(fill %||% NA)`
#> * `weight`    -> 1
#> * `alpha`     -> 0.3
#> * `linewidth` -> `from_theme(linewidth)`
#> * `linetype`  -> `from_theme(linetype)`
#> 
#> $tile
#> Aesthetic mapping: 
#> * `fill`      -> `from_theme(fill %||% col_mix(ink, paper, 0.2))`
#> * `colour`    -> "white"
#> * `linewidth` -> `from_theme(0.4 * borderwidth)`
#> * `linetype`  -> `from_theme(bordertype)`
#> * `alpha`     -> NA
#> * `width`     -> 1
#> * `height`    -> 1
#> 
```
