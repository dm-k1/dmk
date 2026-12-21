# Bayes factor for two brms fits

Calculates the marginal likelihood of both fits with
[`add_marginal_likelihood()`](https://dm-k1.github.io/dmk/reference/add_marginal_likelihood.md)
and divides them with
[`brms::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html).
Nothing is compiled again with rstan. See
[`add_marginal_likelihood()`](https://dm-k1.github.io/dmk/reference/add_marginal_likelihood.md)
for how many draws to take and what to install.

A fit that already has its marginal likelihood keeps it. To compare one
fit with several others, add it to that fit first, so it is calculated
once.

## Usage

``` r
bayes_factor_fits(fit_a, fit_b, log = FALSE, ...)
```

## Arguments

- fit_a, fit_b:

  Models from
  [`brms::brm()`](https://paulbuerkner.com/brms/reference/brm.html) for
  the same outcome.

- log:

  Return the log Bayes factor?

- ...:

  `method`, `seed` or `dir` for
  [`add_marginal_likelihood()`](https://dm-k1.github.io/dmk/reference/add_marginal_likelihood.md).
  Only used for a fit that does not have its marginal likelihood yet.

## Value

The result of
[`brms::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html):
`$bf` is the Bayes factor for `fit_a` over `fit_b`.

## See also

Other Bayes factors:
[`add_marginal_likelihood()`](https://dm-k1.github.io/dmk/reference/add_marginal_likelihood.md)

## Examples

``` r
if (FALSE) { # \dontrun{
prior <- brms::set_prior("normal(0, 5)", class = "b")
fit_a <- brms::brm(mpg ~ wt + hp, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)
fit_b <- brms::brm(mpg ~ wt, data = mtcars, prior = prior,
                   backend = "cmdstanr", iter = 11000, warmup = 1000)
bayes_factor_fits(fit_a, fit_b)
} # }
```
