# Power by simulation

Estimates power by simulation: draw a data set of size `n` with
`generate(n)`, test it with `analyse(data)`, repeat `n_sims` times, and
count how often each effect is significant. Works for any design you can
simulate, such as a mediation model with several paths, where no
analytic formula exists.

Each simulation gets its own random-number stream
([`parallel::nextRNGStream()`](https://rdrr.io/r/parallel/RngStream.html)),
so the results are the same on any number of cores, and simulation `i`
uses the same stream at every `n` (common random numbers), which makes
power curves smooth. Your own random-number state is left as it was.

## Usage

``` r
power_sim(
  generate,
  analyse,
  n,
  n_sims = 1000,
  seed = NULL,
  cores = getOption("mc.cores", 1L)
)
```

## Arguments

- generate:

  A function of `n` that returns one simulated data set. Also a formula
  such as `~ rnorm(.x)`.

- analyse:

  A function of the data that returns a named logical vector: `TRUE`
  where an effect is significant, such as
  `c(a = p_a < .05, b = p_b < .05)`. The name `"all"` is reserved for
  joint power.

- n:

  One or more sample sizes.

- n_sims:

  Number of simulations per sample size. With 1000, the Monte Carlo
  standard error (MCSE) of a power near .80 is about .013; with 10000,
  about .004.

- seed:

  A whole number. Defaults to one drawn from the current random-number
  state, so [`set.seed()`](https://rdrr.io/r/base/Random.html) before
  the call also works.

- cores:

  Number of cores, by default the option `mc.cores`, or 1. Runs in
  parallel with
  [`parallel::mclapply()`](https://rdrr.io/r/parallel/mclapply.html); on
  Windows always on one core.

## Value

A data frame with one row per sample size and effect: `n`, `effect`,
`power`, `mcse` and `n_sims` (the simulations that did not fail). The
effect `"all"` is joint power: every effect significant in the same
simulation. Simulations where `generate` or `analyse` fails are dropped
with a warning. So are missing results: the power of an effect is over
the simulations where it has a result, joint power over those where
every effect has one. If missing means "not significant" to you, let
`analyse` return `FALSE`.

## See also

[`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md)
to search for the sample size that reaches a target power;
[`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md) for
bootstrap tests inside `analyse`;
[`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md) to
simulate path and mediation models.

Other power analysis:
[`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md),
[`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md),
[`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md)

## Examples

``` r
# One-sample t-test, true effect d = 0.5
power_sim(
  generate = function(n) rnorm(n, mean = 0.5),
  analyse = function(x) c(t = t.test(x)$p.value < .05),
  n = c(20, 30),
  n_sims = 200,
  seed = 1
)
#>    n effect power       mcse n_sims
#> 1 20      t 0.655 0.03361361    200
#> 2 20    all 0.655 0.03361361    200
#> 3 30      t 0.760 0.03019934    200
#> 4 30    all 0.760 0.03019934    200
```
