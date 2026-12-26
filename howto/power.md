# Power analysis

## Install

```r
pak::pak("dm-k1/dmk")          # power_sim(), power_find_n(), boot_sig(), path_model()
pak::pak("pwr")                # analytic power for simple tests
pak::pak("power4mome")         # cross-check for mediation models (uses lavaan)
```

Or copy only the code into a project:
`usethis::use_standalone("dm-k1/dmk", "dmk-power")` (also copies `standalone-dmk-checks.R`).

## Set up

- Simple test (t-test, correlation, one regression coefficient, chi-squared):
  use analytic power, no simulation: `pwr::pwr.t.test()`, `stats::power.t.test()`.
- Anything with several paths, bootstrap tests or joint power (mediation,
  moderated mediation, interactions with odd designs): simulate with dmk.
- Put every setting in one visible block at the top of the script: effect
  sizes, `n_sims`, `n_boot`, `seed`, `cores`, target power.
- Start with `n_sims = 200` to check the code, then raise it. MCSE of a power
  near .80: about .013 with 1000 simulations, .004 with 10000.

## Use

### Power of a design you can simulate

```r
power_sim(
  generate = function(n) rnorm(n, mean = 0.5),            # one data set of size n
  analyse  = function(x) c(t = t.test(x)$p.value < .05),  # named TRUE/FALSE per effect
  n = c(20, 30, 40),
  n_sims = 1000,
  seed = 1,
  cores = 4
)
```

Returns power and MCSE per `n` and effect, plus `"all"`: joint power (every
effect significant in the same data set). The results are the same on any
number of cores, because each simulation gets its own random-number stream
(see [parallel.md](parallel.md)).

### Smallest n for a target power

```r
found <- power_find_n(
  generate, analyse,
  target = 0.80,
  effect = "all",          # or one name from analyse()
  lower = 50, upper = 600, by = 5,
  n_sims = 2000,
  seed = 1,
  cores = 4,
  checkpoint = "power-search.csv"   # resume after a crash or a stop
)
found$n
power_sim(generate, analyse, n = found$n, n_sims = 10000, seed = 2)  # confirm
```

Bisection: about 7 steps for 50 to 600 in steps of 5, instead of 110.

### Mediation with standardised effects

```r
model <- path_model(
  paths = list(
    m1 = c(x = -0.30),
    m2 = c(x = 0.30),
    y  = c(x = -0.30, m1 = 0.30, m2 = -0.30)
  ),
  var = c(x = 0.25),               # 50/50 binary x
  cor = c("m1 ~~ m2" = -0.30)      # total correlation, not residual
)
round(model$cov, 3)                # check: outcomes have variance 1

generate <- function(n) path_sim(model, n, exogenous = list(x = ~ rbinom(.x, 1, 0.5)))

analyse <- function(data) {
  indirect <- function(data, rows) {
    d <- data[rows, ]
    a <- c(.lm.fit(cbind(1, d$x), d$m1)$coefficients[2],
           .lm.fit(cbind(1, d$x), d$m2)$coefficients[2])
    b <- .lm.fit(cbind(1, d$x, d$m1, d$m2), d$y)$coefficients[3:4]
    c(ab1 = a[1] * b[1], ab2 = a[2] * b[2])
  }
  boot_sig(data, indirect, n_boot = 2000)    # percentile CI, as PROCESS
}
```

`path_model()` solves the residual variances so every outcome has variance 1,
and the residual covariance that gives the total correlation in `cor`. No
hand-derived formulas. Use `.lm.fit()` inside the bootstrap: it is many times
faster than `lm()`. Derived scores (a difference score, a mean of items) go in
`generate` after `path_sim()`.

### Cross-check a mediation result

power4mome (CRAN 0.2.1, 2026) simulates with lavaan: `power4test(nrep, model,
pop_es, n, R, ci_type = "mc", test_fun = test_k_indirect_effects, iseed,
parallel = TRUE)`, then `n_from_power()` to find n. Run it once on the same
model and compare with `power_sim()`; differences beyond about 3 MCSE need a
look. Its effect-size labels (`"s"`, `"m"`, `"l"`) are its own, so give numbers
when comparing. Not yet checked: correlated mediator residuals (`m1 ~~ m2`), a
binary x, and the exact argument names (read its vignette before copying).

## Not this

- `pwrss` or `powerMediation` for parallel mediators: they handle one mediator
  or a Sobel test, not joint bootstrap power.
- `simsem`: stale, slow, hard to set up.
- `SimDesign::SimSolve()` for this: it finds n too, but you write the whole
  generate/analyse/summarise set-up; fine for big simulation studies
  ([simulation.md](simulation.md)).
- Stepping n up by hand (`n <- n + 25` until power is reached): use
  `power_find_n()`.
- `set.seed()` + `mclapply(mc.set.seed = TRUE)`: results change with the number
  of cores and it does not run on Windows. `power_sim()` handles seeds.
- Writing residual variances by hand: easy to get wrong (a factor 0.5 instead
  of 0.25 for `Cov(x, m)` with a binary x). Use `path_model()`.
