# Format degrees of freedom in APA style

Whole numbers print without decimals; fractional degrees of freedom
(such as from a Welch test) print with `digits` decimals.

## Usage

``` r
apa_df(df, digits = 2, na = "")
```

## Arguments

- df:

  A numeric vector of degrees of freedom.

- digits:

  Number of decimals for fractional values.

- na:

  String for missing values.

## Value

A character vector as long as `df`.

## See also

Other reporting:
[`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md),
[`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md),
[`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md),
[`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md)

## Examples

``` r
apa_df(c(58, 57.34))
#> [1] "58"    "57.34"
```
