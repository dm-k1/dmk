# Simulate a path model with standardised variables

`path_model()` sets up a recursive path model (such as a mediation
model) from its coefficients and works out the residual variances that
give every outcome a variance of 1, so the coefficients are standardised
effects. Correlations in `cor` are total correlations between the
variables, not between their residuals: the residual covariances that
produce them are solved for. `path_sim()` draws data from the model.

## Usage

``` r
path_model(paths, var = NULL, cor = NULL)

path_sim(model, n, exogenous = list())
```

## Arguments

- paths:

  A named list with one entry per outcome, in causal order: a named
  numeric vector of the coefficients of its predictors, such as
  `list(m = c(x = 0.3), y = c(x = 0.1, m = 0.3))`. Predictors that are
  never an outcome are exogenous.

- var:

  Named variances of variables in `paths` that should not have
  variance 1. For a 50/50 binary predictor use `c(x = 0.25)`. A
  coefficient is then the change in the outcome for one unit of `x`,
  here the difference between the two groups. The correlation is that
  times the SD of `x`: 0.5 gives 0.25.

- cor:

  Named total correlations, such as `c("m1 ~~ m2" = -0.3)`.

- model:

  A model from `path_model()`.

- n:

  Number of rows to draw.

- exogenous:

  Optional named list of functions of `n` that draw an exogenous
  variable instead of a normal one, such as
  `list(x = ~ rbinom(.x, 1, 0.5))`. It cannot be in `cor`, and its
  variance must be the one in `var`. `path_sim()` checks that with
  10,000 extra values, which do not change your random numbers. It
  cannot check a function that only works for `n`.

## Value

`path_model()` returns a list with `paths`, `vars` (all variables in
causal order), `exogenous`, `residual_cov` (the covariance matrix of the
residuals; for exogenous variables, of the variables themselves) and
`cov` (the model-implied covariance matrix of the variables).

`path_sim()` returns a data frame with one column per variable.
Residuals are normal and intercepts are 0.

## See also

Other power analysis:
[`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md),
[`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md),
[`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)

## Examples

``` r
# Parallel mediation: binary x, two correlated mediators
model <- path_model(
  paths = list(
    m1 = c(x = -0.3),
    m2 = c(x = 0.3),
    y = c(x = -0.3, m1 = 0.3, m2 = -0.3)
  ),
  var = c(x = 0.25),
  cor = c("m1 ~~ m2" = -0.3)
)
round(model$cov, 3)
#>         x     m1     m2      y
#> x   0.250 -0.075  0.075 -0.120
#> m1 -0.075  1.000 -0.300  0.412
#> m2  0.075 -0.300  1.000 -0.412
#> y  -0.120  0.412 -0.412  1.000

data <- path_sim(model, n = 200, exogenous = list(x = ~ rbinom(.x, 1, 0.5)))
head(data)
#>   x          m1         m2          y
#> 1 1 -2.14607759  1.9888576 -1.6794986
#> 2 0 -0.77825051  1.3096832 -1.2958899
#> 3 1 -0.18555241  3.0865751 -1.5237156
#> 4 0 -0.32096055  0.5605323 -0.3263344
#> 5 0  0.06724682 -0.4255916 -0.9539801
#> 6 0 -0.49252032 -1.4286200 -0.1594782
```
