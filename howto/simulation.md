# Simulation studies

## Install

```r
pak::pak(c("SimDesign", "rsimsum", "withr"))   # simhelpers optional, for cross-checks
```

For running in parallel, see [parallel.md](parallel.md).

## Set up

- Put every setting (design grid, `n_reps`, seed, cores) in one visible block at
  the top of the script, never inside a helper.
- Wrap slow steps in `cached::cached("name", expr)` so a rerun skips them; pass
  the settings that change the result in `extra =`. In notebooks see
  [jupyter.md](jupyter.md).
- Start small (few reps), check the output, then scale up.

## Use

### A stable seed per design cell

```r
seed_from <- function(..., root = 0L) {
  hash <- rlang::hash(list(root, ...))
  strtoi(substr(hash, 1, 7), 16L)
}
withr::with_seed(seed_from(n = 200, effect = 0.3, rep = 12), one_rep(...))
```

The seed depends only on the cell's settings, so adding or reordering cells does
not change the numbers in the other cells. Change `root` for an independent
replication of the whole study.

### Monte Carlo standard error (MCSE)

```r
mcse_prop <- function(p, n_reps) sqrt(p * (1 - p) / n_reps)   # rejection rate, coverage
mcse_mean <- function(x) stats::sd(x) / sqrt(length(x))       # bias, mean estimate
```

Report the MCSE next to every simulated power, coverage or bias value. Reps
needed for a target MCSE on a proportion: `n_reps = p * (1 - p) / mcse^2`
(worst case p = 0.5: 2500 reps for MCSE 0.01).

Cross-check once against a package:

```r
rsimsum::simsum(results, estvarname = "est", se = "se", true = 0.3, by = "n")
```

### Sample size for a target power

```r
SimDesign::SimSolve(design, interval = c(50, 1000), b = 0.80,
                    generate = gen, analyse = ana, summarise = summ)
```

Searches for the N that gives the target power instead of running a full grid.

### Full simulation framework

`SimDesign::runSimulation(design, replications, generate, analyse, summarise,
parallel = TRUE, seed = ...)` handles the design grid, seeds per cell, errors,
saving and resuming. Use it for anything bigger than one script.

## Not this

- `posterior::mcse_mean()`: that is for MCMC chains, not independent reps.
- A home-made power loop: use `dmk::power_sim()` and `dmk::power_find_n()`
  ([power.md](power.md)), or a package when one fits:
  - `simr` for (g)lmer models
  - `Superpower` for ANOVA designs
  - `pwr` for analytic power (no simulation)
  - `InteractionPoweR` for interaction effects (not yet checked)
- `simhelpers` (`calc_rejection()`, `calc_coverage()`, `calc_absolute()`) also
  computes MCSE; fine as a cross-check, not needed as a dependency.
- Running until the MCSE is small enough: no package does this yet; compute the
  reps needed from the formula above instead.
