# Smallest sample size for a target power

Searches the sample sizes `seq(lower, upper, by)` for the smallest one
whose simulated power reaches `target`, using
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md) at
each step. The search halves the range each time (bisection), so it
needs about `log2((upper - lower) / by)` steps instead of one per sample
size.

Every step uses the same `seed`, so the power estimates at different `n`
are comparable. Simulated power is noisy, so check the answer: rerun
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md) at
the chosen `n` with another seed and more simulations.

## Usage

``` r
power_find_n(
  generate,
  analyse,
  target = 0.8,
  effect = "all",
  lower = 10,
  upper = 1000,
  by = 1,
  n_sims = 1000,
  seed = NULL,
  cores = getOption("mc.cores", 1L),
  checkpoint = NULL
)
```

## Arguments

- generate:

  A function of `n` that returns one simulated data set.

- analyse:

  A function of the data that returns a named logical vector, as in
  [`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md).

- target:

  Power to reach, between 0 and 1.

- effect:

  Which effect must reach `target`: a name that `analyse` returns, or
  `"all"` for joint power.

- lower, upper:

  Smallest and largest sample size to consider.

- by:

  Step between sample sizes; use for example 5 to only consider
  multiples of 5 above `lower`.

- n_sims:

  Number of simulations per sample size.

- seed:

  A whole number, used at every sample size.

- cores:

  Number of cores, by default the option `mc.cores`, or 1.

- checkpoint:

  Optional path to a CSV file. Results are written there after every
  step, and a rerun with the same `seed` and `n_sims` reuses them, so a
  long search can stop and resume. Delete the file when you change
  `generate` or `analyse`.

## Value

A list with `n` (the smallest sample size found), its `power` and
`mcse`, and `tested`: every sample size tried, as
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)
returns it plus the `seed` and the `n_sims_set` asked for.

## See also

Other power analysis:
[`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md),
[`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md),
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)

## Examples

``` r
found <- power_find_n(
  generate = function(n) rnorm(n, mean = 0.5),
  analyse = function(x) c(t = t.test(x)$p.value < .05),
  target = 0.80,
  lower = 10,
  upper = 100,
  n_sims = 200,
  seed = 1
)
#> n = 100: power 1.000
#> n = 10: power 0.350
#> n = 55: power 0.965
#> n = 32: power 0.820
#> n = 21: power 0.675
#> n = 26: power 0.730
#> n = 29: power 0.745
#> n = 30: power 0.760
#> n = 31: power 0.805
found$n
#> [1] 31
```
