# Parallel analysis as data for a scree plot

Turns the result of
[`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
into a data frame with one row per component, ready for
[`scree_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md).

## Usage

``` r
scree_data(pa)
```

## Arguments

- pa:

  The result of
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md).

## Value

A data frame with columns `k` (the component), `observed` (the observed
eigenvalue) and `random` (the cut-off from the resampled data).

## See also

Other factor analysis:
[`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)

## Examples

``` r
set.seed(1)
pa <- parallel_analysis(mtcars, n_iter = 50)
scree_data(pa)
#>     k   observed    random
#> 1   1 6.60840025 2.2808128
#> 2   2 2.65046789 1.9511899
#> 3   3 0.62719727 1.6119813
#> 4   4 0.26959744 1.3708925
#> 5   5 0.22345110 1.1471664
#> 6   6 0.21159612 0.9944747
#> 7   7 0.13526199 0.8767712
#> 8   8 0.12290143 0.7186763
#> 9   9 0.07704665 0.6063039
#> 10 10 0.05203544 0.4767223
#> 11 11 0.02204441 0.3536967
```
