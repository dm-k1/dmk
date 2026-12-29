# Format p-values in APA style

Three decimals without the leading zero, `"< .001"` below .001 and
`"> .999"` when the value would round to 1.

## Usage

``` r
apa_p(p, digits = 3, with_sign = FALSE, na = "")
```

## Arguments

- p:

  A numeric vector of p-values between 0 and 1.

- digits:

  Number of decimals. The cut-offs follow: with `digits = 2`, small
  values print as `"< .01"`.

- with_sign:

  Put `"= "` before exact values, so the result can follow "p" directly:
  `"= .034"`, `"< .001"`.

- na:

  String for missing values.

## Value

A character vector as long as `p`.

## See also

[`scales::label_pvalue()`](https://scales.r-lib.org/reference/label_pvalue.html)
and [`format.pval()`](https://rdrr.io/r/base/format.pval.html) keep the
leading zero, so they are not APA style.

Other reporting:
[`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md),
[`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md),
[`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md),
[`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md)

## Examples

``` r
apa_p(c(0.0004, 0.034, 0.5, 0.9996))
#> [1] "< .001" ".034"   ".500"   "> .999"
paste("p", apa_p(0.034, with_sign = TRUE))
#> [1] "p = .034"
```
