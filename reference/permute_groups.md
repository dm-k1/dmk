# Shuffle group labels and compute a statistic on each split

Builds a permutation distribution for a two-group comparison. The labels
in `group` are shuffled `n_perm` times, and each time the data are split
into the rows labelled with the first and the second level, and
`statistic(first, second, ...)` is computed on the two parts.

The permutations run in parallel over `cores` cores with
[`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html) (one
core on Windows). With
[`set.seed()`](https://rdrr.io/r/base/Random.html) before the call, the
results are the same on any number of cores.

## Usage

``` r
permute_groups(
  data,
  group,
  statistic,
  ...,
  n_perm = 1000,
  strata = NULL,
  levels = NULL,
  cores = getOption("mc.cores", 1L)
)
```

## Arguments

- data:

  A data frame.

- group:

  Name of the column with the group labels. It must not have missing
  values.

- statistic:

  A function that takes the two groups' rows as its first two arguments
  and returns a number or a named numeric vector (one value per
  statistic).

- ...:

  Further arguments passed to `statistic`.

- n_perm:

  Number of permutations.

- strata:

  Optional name of a column. If given, labels are shuffled only within
  each of its groups, so every split keeps the observed number of rows
  per label in each stratum. It must not have missing values.

- levels:

  The two labels to compare, in order. Defaults to the levels of `group`
  if it is a factor, otherwise its sorted unique values. Rows of other
  groups are left out.

- cores:

  Number of cores. Defaults to the `mc.cores` option, or 1.

## Value

A matrix with one row per permutation and one column per value that
`statistic` returns. Permutations where `statistic` fails are dropped,
with a warning saying how many.

## See also

[`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md) to turn
the result into p-values.

Other permutation tests:
[`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md)

## Examples

``` r
mean_gap <- function(first, second) mean(second$mpg) - mean(first$mpg)
observed <- mean_gap(mtcars[mtcars$am == 0, ], mtcars[mtcars$am == 1, ])

set.seed(1)
permuted <- permute_groups(mtcars, "am", mean_gap, n_perm = 200)
perm_p(observed, permuted)
#> [1] 0.004975124
```
