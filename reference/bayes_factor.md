# Bayes factor for two brms fits

[`brms::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html),
with one argument more: `density` chooses what gives bridge sampling the
log density of the models. The default is rstan, as in brms, which
compiles models from cmdstanr again.
[`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md)
avoids that: it builds once per Stan code.

It has the same name on purpose, so attach dmk after brms. The brms one
does not know `density` and ignores it without a warning.
`dmk::bayes_factor()` always works. Results of
[`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html)
can go in too.

It needs about ten times the draws of estimation, so fit with for
example `iter = 11000, warmup = 1000`. A model with group-level effects
also needs `save_pars = brms::save_pars(all = TRUE)`.

The result has a Monte Carlo error, and the error that
[`bridgesampling::error_measures()`](https://rdrr.io/pkg/bridgesampling/man/error_measures.html)
reports can be too small. To see how much the result varies, fit the
models again with another `seed` in
[`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html). The
`seed` here only repeats the bridge sampling, with the same draws.

As in brms, a fit that already has its marginal likelihood (from
`brms::add_criterion(fit, "marglik")`) keeps it, and `density` and `...`
do nothing for that fit.

## Usage

``` r
bayes_factor(x1, x2, log = FALSE, density = NULL, ...)
```

## Source

Adapted from `bayes_factor()` and `bridge_sampler()` in
[brms](https://CRAN.R-project.org/package=brms) by Paul-Christian
Buerkner (GPL-2).

## Arguments

- x1, x2:

  Models from
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html) for
  the same outcome, or two results of
  [`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html).

- log:

  Return the log Bayes factor?

- density:

  A function that takes a fit and returns an object that
  [`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html)
  has a method for, such as
  [`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md).
  `NULL`, the default, uses rstan, as brms does.

- ...:

  Settings for
  [`bridgesampling::bridge_sampler()`](https://rdrr.io/pkg/bridgesampling/man/bridge_sampler.html),
  such as `method = "warp3"` (takes longer, helps when the posterior is
  skewed) or `repetitions`. With
  [`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md)
  also `seed`, with rstan also `recompile`, as in brms.

## Value

The result of
[`bridgesampling::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html):
`$bf` is the Bayes factor for `x1` over `x2`.

## See also

Other Bayes factors:
[`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md)

## Examples

``` r
if (FALSE) { # \dontrun{
prior <- brms::set_prior("normal(0, 5)", class = "b")
fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)
fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)

# with rstan, as brms::bayes_factor()
bayes_factor(fit_a, fit_b)
bayes_factor(fit_a, fit_b, repetitions = 5, method = "warp3")

# without compiling the models again
bayes_factor(fit_a, fit_b, density = bridgestan_density)
} # }
```
