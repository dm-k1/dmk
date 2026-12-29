# The density of a brms fit, from BridgeStan

Bridge sampling needs two things from a model: its log density and its
draws. This gives both for a brms fit, as an object that
[`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html)
takes. Give it to
[`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md)
as `density`, or call it yourself to compare one fit with several
others, so its part is calculated once.

The first time, it builds a file from the Stan code of the fit with
BridgeStan (about 15 seconds). Every fit with the same Stan code uses
that file, also in later R sessions and parallel workers. Default priors
can put numbers from the outcome in the Stan code, so with those another
dataset can need another file.

Needs brms, bridgesampling, callr, jsonlite, posterior and bridgestan,
which is not on CRAN:
`install.packages("bridgestan", repos = "https://r-multiverse.r-universe.dev")`.

## Usage

``` r
bridgestan_density(
  fit,
  dir = getOption("dmk.bridgestan_dir", tools::R_user_dir("dmk", "cache"))
)
```

## Arguments

- fit:

  A model from
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html).

- dir:

  Folder for the built files. Parallel workers share them when they
  share this folder.

## Value

An object for
[`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html).
That runs in an R process of its own, and takes a `seed` next to its
usual arguments.

## See also

Other Bayes factors:
[`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md)

## Examples

``` r
if (FALSE) { # \dontrun{
prior <- brms::set_prior("normal(0, 5)", class = "b")
fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)
fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)

bridge_a <- bridgesampling::bridge_sampler(bridgestan_density(fit_a))
bridge_b <- bridgesampling::bridge_sampler(bridgestan_density(fit_b))
bayes_factor(bridge_a, bridge_b)
bridgesampling::post_prob(bridge_a, bridge_b)
} # }
```
