# Format a test result in APA style

Builds the text for a test result, such as `*t*(58) = 2.31, *p* = .025`,
with italics in markdown. Vectorised over `value`, `p` and the degrees
of freedom, which have the same length or length 1.

## Usage

``` r
apa_test(statistic = c("t", "F", "chi2", "r", "z"), value, p,
  df1 = NULL, df2 = NULL, digits = 2, p_digits = 3, markdown = TRUE,
  na = "")
```

## Arguments

- statistic:

  The test statistic: `"t"`, `"F"`, `"chi2"`, `"r"` or `"z"`. A
  correlation (`"r"`) prints without the leading zero.

- value:

  The value of the statistic.

- p:

  The p-value.

- df1:

  Degrees of freedom; needed for every statistic but `"z"`.

- df2:

  Second (denominator) degrees of freedom; needed for `"F"`.

- digits:

  Decimals for the statistic.

- p_digits:

  Decimals for the p-value, as in
  [`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md).

- markdown:

  Put the symbols in markdown italics (`*t*`)?

- na:

  String for results where `value`, `p` or the degrees of freedom are
  missing.

## Value

A character vector.

## See also

Other reporting:
[`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md),
[`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md),
[`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md),
[`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md)

## Examples

``` r
apa_test("t", 2.314, 0.025, df1 = 58)
#> [1] "*t*(58) = 2.31, *p* = .025"
apa_test("F", 5.97, 0.0002, df1 = 4, df2 = 124)
#> [1] "*F*(4, 124) = 5.97, *p* < .001"
apa_test("chi2", 555, 0.00001, df1 = 45, markdown = FALSE)
#> [1] "χ²(45) = 555.00, p < .001"
apa_test("r", -0.234, 0.03, df1 = 98)
#> [1] "*r*(98) = −.23, *p* = .030"

# From a fitted test
res <- t.test(extra ~ group, data = sleep)
apa_test("t", res$statistic, res$p.value, df1 = res$parameter)
#> [1] "*t*(17.78) = −1.86, *p* = .079"
```
