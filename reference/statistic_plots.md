# Statistic plots: correlations, scree, permutations, posteriors

Plot types with the details of one statistic.

- `cor_layers()`: a correlation heatmap; map `x`, `y`, `fill` (the
  correlation) and `label`.

- `scree_layers()`: observed eigenvalues against the random-data
  cut-off, for data from
  [`scree_data()`](https://dm-k1.github.io/dmk/reference/scree_data.md);
  map `x = k`. Give panels the same `top` to compare them.

- `scree_plot()`: the whole scree plot for one
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
  result, or panels side by side for a named list of them (needs
  patchwork).

- `perm_layers()`: a permutation distribution with the observed value;
  map `x` to the permuted statistics.

- `posterior_difference_layers()`: a posterior density with its interval
  and, optionally, a region of practical equivalence; map `x` to the
  draws.

- `bayes_factor_layers()`: Bayes factors on a log scale with lines at
  1/3, 1 and 3 and labels at the right; map `x`, `y` and `label`.

## Usage

``` r
cor_layers(limit = 1, label_size = 3.5)
scree_layers(colour = okabe_ito[["blue"]], top = NA)
scree_plot(pa, colours = NULL, title = NULL)
perm_layers(observed, p, bins = 40, fill = "grey80")
posterior_difference_layers(interval, rope = NULL,
  colour = okabe_ito[["vermillion"]])
bayes_factor_layers(room = 0.6, colour = okabe_ito[["blue"]])
```

## Arguments

- limit:

  The largest absolute correlation on the fill scale. Larger ones get
  the same colour.

- label_size:

  Text size, in mm.

- colour, colours:

  Line and point colour; for `scree_plot()` one per panel (by default
  the [okabe_ito](https://dm-k1.github.io/dmk/reference/okabe_ito.md)
  colours in order).

- top:

  The top of the y axis, or `NA` for the largest value.

- pa:

  The result of
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md),
  or a named list of them.

- title:

  A title above the plot or panels.

- observed:

  The observed statistic.

- p:

  Its p value.

- bins:

  Number of histogram bins.

- fill:

  Histogram fill.

- interval:

  The interval bounds, such as a 95% credible interval.

- rope:

  The bounds of the region of practical equivalence, or `NULL`.

- room:

  Room on the right for the labels, as a share of the range.

## Value

A list of ggplot2 layers; `scree_plot()` returns a plot.

## See also

Other plotting:
[`okabe_ito`](https://dm-k1.github.io/dmk/reference/okabe_ito.md),
[`plot_elements`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
[`plot_types`](https://dm-k1.github.io/dmk/reference/plot_types.md),
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
[`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)

## Examples

``` r
library(ggplot2)
set.seed(1)
pa <- parallel_analysis(mtcars, n_iter = 50)
ggplot(scree_data(pa), aes(k)) + scree_layers()

scree_plot(pa, title = "mtcars")


r <- cor(mtcars[1:4])
cors <- data.frame(
  x = colnames(r)[col(r)],
  y = rownames(r)[row(r)],
  r = c(r)
)
ggplot(cors, aes(x, y, fill = r, label = sprintf("%.2f", r))) +
  cor_layers()
```
