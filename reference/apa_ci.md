# Format confidence intervals in APA style

Formats lower and upper bounds as `"[0.12, 0.34]"`.

## Usage

``` r
apa_ci(lower, upper, digits = 2, leading_zero = TRUE,
  minus = "\u2212", na = "")
```

## Arguments

- lower, upper:

  Numeric vectors of the same length.

- digits:

  Number of decimals.

- leading_zero:

  Keep the zero before the decimal point? Use `FALSE` for bounds that
  cannot exceed 1, such as for a correlation.

- minus:

  The minus sign, as in
  [`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md).

- na:

  String for intervals with a missing bound.

## Value

A character vector; `na` where either bound is missing.

## See also

Other reporting:
[`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md),
[`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md),
[`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md),
[`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md)

## Examples

``` r
apa_ci(c(-0.54, 0.10), c(-0.11, 0.32))
#> [1] "[−0.54, −0.11]" "[0.10, 0.32]"  
paste("95% CI", apa_ci(0.12, 0.34))
#> [1] "95% CI [0.12, 0.34]"
```
