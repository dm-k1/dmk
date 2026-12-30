# Permutation p-values

Computes p-values from a permutation distribution as \\(k + 1) / (n +
1)\\, where \\k\\ is the number of permuted values at least as extreme
as the observed one and \\n\\ the number of permutations (Phipson &
Smyth, 2010). Counting the observed data as one of the permutations
keeps the p-value above zero. Values that differ only by a rounding
error count as equal.

## Usage

``` r
perm_p(observed, permuted, lower = FALSE)
```

## Arguments

- observed:

  The observed statistic: a number, or a named numeric vector with one
  value per statistic.

- permuted:

  The permuted statistics: a numeric vector (one statistic), or a matrix
  with one row per permutation and one column per statistic, such as
  [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  returns. Missing values are left out of that statistic's \\n\\.

- lower:

  `FALSE` (the default) for a two-sided test that counts permuted values
  whose absolute value is at or above the observed absolute value; this
  assumes the statistic is centred on zero under the null hypothesis,
  such as a difference between groups. `TRUE` for a one-sided test that
  counts permuted values at or below the observed one. One value for all
  statistics, or one per statistic.

## Value

A numeric vector of p-values, named like `observed`; `NA` where
`observed` is missing.

## References

Phipson, B., & Smyth, G. K. (2010). Permutation p-values should never be
zero: Calculating exact p-values when permutations are randomly drawn.
*Statistical Applications in Genetics and Molecular Biology, 9*(1).
[doi:10.2202/1544-6115.1585](https://doi.org/10.2202/1544-6115.1585)

## See also

[`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
to build the permutation distribution.

Other permutation tests:
[`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)

## Examples

``` r
set.seed(1)
permuted <- matrix(rnorm(2000), ncol = 2, dimnames = list(NULL, c("a", "b")))
perm_p(c(a = 0.1, b = 2.5), permuted)
#>          a          b 
#> 0.92207792 0.01698302 
perm_p(c(a = 0.1, b = -2.5), permuted, lower = TRUE)
#>          a          b 
#> 0.54845155 0.00999001 
```
