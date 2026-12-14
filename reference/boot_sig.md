# Percentile bootstrap test

Tests whether each statistic differs from zero with a percentile
bootstrap confidence interval, the default test for indirect effects (as
in PROCESS). Meant for use inside the `analyse` function of
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md), so
it returns only whether each interval excludes zero.

## Usage

``` r
boot_sig(data, statistic, n_boot = 2000, alpha = 0.05)
```

## Arguments

- data:

  A data frame or matrix; rows are resampled.

- statistic:

  A function of `data` and a vector of row numbers that returns a named
  numeric vector, such as `function(data, rows) c(ab = ...)`. The same
  form as for [`boot::boot()`](https://rdrr.io/pkg/boot/man/boot.html).

- n_boot:

  Number of bootstrap samples.

- alpha:

  Significance level; the interval covers `1 - alpha`.

## Value

A named logical vector: `TRUE` where the interval excludes zero.

## See also

Other power analysis:
[`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md),
[`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md),
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)

## Examples

``` r
slope <- function(data, rows) {
  c(slope = unname(coef(lm(mpg ~ wt, data = data[rows, ]))[2]))
}
set.seed(1)
boot_sig(mtcars, slope, n_boot = 200)
#> slope 
#>  TRUE 
```
