# Format numbers in APA style

Rounds and formats numbers for text and tables: a fixed number of
decimals, a true minus sign, commas in thousands, and optionally no
leading zero (APA drops it for values that cannot exceed 1, such as
correlations and proportions). Values that round to zero print without a
sign.

## Usage

``` r
apa_number(x, digits = 2, leading_zero = TRUE, minus = "\u2212",
  big_mark = ",", na = "")
```

## Arguments

- x:

  A numeric vector.

- digits:

  Number of decimals.

- leading_zero:

  Keep the zero before the decimal point? Use `FALSE` for values that
  cannot exceed 1.

- minus:

  The minus sign. The default is the true minus sign (U+2212), as APA
  asks for; use `"-"` for plain ASCII output.

- big_mark:

  Thousands separator.

- na:

  String for missing values.

## Value

A character vector as long as `x`.

## See also

Other reporting:
[`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md),
[`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md),
[`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md),
[`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md)

## Examples

``` r
apa_number(c(-0.456, 1234.5, NA))
#> [1] "−0.46"    "1,234.50" ""        
apa_number(c(-0.456, 0.3), leading_zero = FALSE, minus = "-")
#> [1] "-.46" ".30" 
```
