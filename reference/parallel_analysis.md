# Parallel analysis with any correlation function

Horn's (1965) parallel analysis for the number of principal components,
as
[`psych::fa.parallel()`](https://rdrr.io/pkg/psych/man/fa.parallel.html)
does it with `fa = "pc"` and `sim = FALSE`, but with the correlations
computed by a function you pass in. Use
[`stats::cor()`](https://rdrr.io/r/stats/cor.html) for Pearson
correlations, or something like `function(x) psych::polychoric(x)$rho`
for ordinal items.

The observed eigenvalues are compared with those of `n_iter` resampled
data sets, in which each column is drawn with replacement on its own, so
the columns are unrelated but keep their own distribution. A resampled
data set whose correlations have missing values is drawn again.

With [`set.seed()`](https://rdrr.io/r/base/Random.html) before the call,
the result is the same on any number of cores, and equals that of
[`psych::fa.parallel()`](https://rdrr.io/pkg/psych/man/fa.parallel.html)
when no data set is drawn again. That is for a `cor` that does not use
random numbers itself. The option `mc.cores` is 1 inside the workers, so
a correlation function that forks itself does not fork again.

Adapted from psych 2.6.5 (William Revelle), so this function and its
standalone file are GPL (\>= 2).

## Usage

``` r
parallel_analysis(
  x,
  cor = stats::cor,
  n_iter = 20,
  quant = 0.95,
  max_tries = 100,
  cores = getOption("mc.cores", 1L)
)
```

## Arguments

- x:

  A data frame or matrix with one column per item.

- cor:

  A function (or a formula, see
  [`rlang::as_function()`](https://rlang.r-lib.org/reference/as_function.html))
  that takes data like `x` and returns its correlation matrix.

- n_iter:

  Number of resampled data sets.

- quant:

  The quantile of the resampled eigenvalues that an observed eigenvalue
  must exceed.

- max_tries:

  How often a resampled data set is drawn again when its correlations
  have missing values, before giving up.

- cores:

  Number of cores. Runs in parallel with
  [`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html); on
  Windows always on one core.

## Value

A list, with names as in
[`psych::fa.parallel()`](https://rdrr.io/pkg/psych/man/fa.parallel.html):

- `pc.values`: the observed eigenvalues.

- `pc.simr`: the mean resampled eigenvalues.

- `pc.simr.ci`: the `quant` quantile of the resampled eigenvalues, the
  cut-off line (computed but not returned by `fa.parallel()`).

- `ncomp`: the number of components before the first observed eigenvalue
  that does not exceed its cut-off (all of them if every eigenvalue
  does, where `fa.parallel()` gives `NA`).

## References

Horn, J. L. (1965). A rationale and test for the number of factors in
factor analysis. *Psychometrika, 30*(2), 179–185.
[doi:10.1007/BF02289447](https://doi.org/10.1007/BF02289447)

Revelle, W. (2026). *psych: Procedures for psychological, psychometric,
and personality research* (Version 2.6.5). Northwestern University.
<https://CRAN.R-project.org/package=psych>

## See also

Other factor analysis:
[`scree_data()`](https://dm-k1.github.io/dmk/reference/scree_data.md)

## Examples

``` r
set.seed(1)
pa <- parallel_analysis(mtcars, n_iter = 50)
pa$ncomp
#> [1] 2

# Spearman correlations
pa <- parallel_analysis(mtcars, \(x) cor(x, method = "spearman"))

if (FALSE) { # \dontrun{
# Polychoric correlations for ordinal items
parallel_analysis(items, \(x) psych::polychoric(x)$rho, n_iter = 500)
} # }
```
