# Add the marginal likelihood to a brms fit

A Bayes factor compares the marginal likelihoods of two models. Add it
to both fits, and
[`brms::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html)
and
[`brms::post_prob()`](https://rdrr.io/pkg/bridgesampling/man/post_prob.html)
use it, instead of compiling the models again with rstan.
[`bayes_factor_fits()`](https://dm-k1.github.io/dmk/reference/bayes_factor_fits.md)
does all of this in one call.

It needs about ten times the draws of estimation, so fit with for
example `iter = 11000, warmup = 1000`. A model with group-level effects
also needs `save_pars = brms::save_pars(all = TRUE)`.

The first time, it builds a file from the Stan code of the fit with
BridgeStan (about 15 seconds). Every fit with the same Stan code uses
that file, also in later R sessions and parallel workers. Default priors
can put numbers from the outcome in the Stan code, so with those another
dataset can need another file.

[`stats::update()`](https://rdrr.io/r/stats/update.html) makes a new fit
without the marginal likelihood, so add it again after that.

Needs brms, bridgesampling, callr, jsonlite, posterior and bridgestan,
which is not on CRAN:
`install.packages("bridgestan", repos = "https://r-multiverse.r-universe.dev")`.

## Usage

``` r
add_marginal_likelihood(
  fit,
  method = c("normal", "warp3"),
  seed = sample.int(.Machine$integer.max, 1),
  dir = getOption("dmk.bridgestan_dir", tools::R_user_dir("dmk", "cache"))
)
```

## Arguments

- fit:

  A model from
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html).

- method:

  `"normal"` or `"warp3"`, the method of
  [`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html).
  `"warp3"` takes longer and helps when the posterior is skewed.

- seed:

  Seed for bridge sampling. The draws have brms's own seed.

- dir:

  Folder for the built files. Parallel workers share them when they
  share this folder.

## Value

The fit, with the result of
[`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html)
in `fit$criteria$marglik`.
[`bridgesampling::error_measures()`](https://rdrr.io/pkg/bridgesampling/man/error_measures.html)
gives its error.

## See also

Other Bayes factors:
[`bayes_factor_fits()`](https://dm-k1.github.io/dmk/reference/bayes_factor_fits.md)

## Examples

``` r
if (FALSE) { # \dontrun{
prior <- brms::set_prior("normal(0, 5)", class = "b")
fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)
fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)

fit_a <- add_marginal_likelihood(fit_a)
fit_b <- add_marginal_likelihood(fit_b)
brms::bayes_factor(fit_a, fit_b)
} # }
```
