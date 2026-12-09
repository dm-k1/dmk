# Use theme_dmk() and the Okabe-Ito colours for every plot

Sets [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md)
as the default ggplot2 theme and
[okabe_ito](https://dm-k1.github.io/dmk/reference/okabe_ito.md) as the
default discrete colour and fill palette, for the rest of the session.
Call it once at the top of a script or notebook. Loading dmk does not do
this by itself.

## Usage

``` r
set_theme_dmk(base_size = 14, base_family = "", ...)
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

The previous theme and options, invisibly, as a list with `theme` and
`options`. Pass them to
[`ggplot2::theme_set()`](https://ggplot2.tidyverse.org/reference/get_theme.html)
and [`options()`](https://rdrr.io/r/base/options.html) to undo the
change.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md)

## Examples

``` r
old <- set_theme_dmk()
library(ggplot2)
ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
  geom_point()


# undo
ggplot2::theme_set(old$theme)
options(old$options)
```
