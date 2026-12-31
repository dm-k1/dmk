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
  settings <- list(root = root, ...)
  stopifnot(
    "Give every setting a different name" = !is.null(names(settings)) &&
      all(names(settings) != "") &&
      !anyDuplicated(names(settings))
  )
  settings <- settings[order(names(settings), method = "radix")]
  text <- vapply(
    settings,
    function(x) {
      stopifnot("Every setting must be one value" = length(x) == 1)
      if (is.numeric(x)) sprintf("%.15g", x) else as.character(x)
    },
    ""
  )
  hash <- rlang::hash(paste(names(text), text, sep = "=", collapse = "/"))
  strtoi(substr(hash, 1, 7), 16L)
}
withr::with_seed(seed_from(n = 200, effect = 0.3, rep = 12), one_rep(...))
```

The seed depends only on the names and values of the settings, so adding or
reordering cells does not change the numbers in the other cells. Change `root`
for an independent replication of the whole study.

- **The settings become text first**, sorted by name. `rlang::hash()` on the
  values themselves also looks at how R stores them: `200` and `200L` got
  different seeds, and so did a design that was read back from a CSV. An earlier
  version of this page did that.
- **Changing this recipe, or the name of a setting, changes every seed.** So do
  not change it halfway a study, and keep the old recipe in a study that already
  has results.
- Two datasets can get the same seed by chance. With 20,000 datasets there is
  about an even chance of one such pair, which does no harm.

### Monte Carlo standard error (MCSE)

```r
mcse_prop <- function(p, n_reps) sqrt(p * (1 - p) / n_reps)   # rejection rate, coverage
mcse_mean <- function(x) stats::sd(x) / sqrt(length(x))       # bias, mean estimate

mcse_sd <- function(x) {                                      # an SD, also when not normal
  kurtosis <- mean((x - mean(x))^4) / mean((x - mean(x))^2)^2
  stats::sd(x) * sqrt((kurtosis - 1) / (4 * length(x)))
}
mcse_ratio <- function(a, b) {                                # mean(a) / mean(b), same datasets
  ratio <- mean(a) / mean(b)
  stats::sd(a - ratio * b) / sqrt(length(a)) / mean(b)
}
mcse_median <- function(x, times = 1000) {                    # by bootstrap
  stats::sd(replicate(times, stats::median(sample(x, replace = TRUE))))
}
```

Compare methods on the same datasets and report the ratio: most of the noise
cancels out, so it needs far fewer datasets than each method on its own.

Report the MCSE next to every simulated power, coverage or bias value. Reps
needed for a target MCSE on a proportion: `n_reps = p * (1 - p) / mcse^2`
(worst case p = 0.5: 2500 reps for MCSE 0.01).

Cross-check once against a package:

```r
rsimsum::simsum(results, estvarname = "est", se = "se", true = 0.3, by = "n")
```

### How many datasets: a target for the MCSE

Do not pick a round number. Say beforehand how precise each result must be,
measure that, and add datasets until it is reached:

1. Choose the smallest deviation that should show, such as 10% of the expected
   value. The target is that number / 1.96.
2. Run a first round, with enough datasets to trust the measured MCSE (50 or
   more; more for medians).
3. If the MCSE is above the target, calculate how many datasets would reach it.
   Half the MCSE takes four times the datasets.

```r
target <- 0.10 * 0.3 / 1.96 # 10% of an expected 0.3
needed <- 50
estimates <- numeric()
repeat {
  todo <- setdiff(seq_len(needed), seq_along(estimates))
  estimates <- c(estimates, vapply(todo, function(rep) {
    withr::with_seed(seed_from(n = 200, effect = 0.3, rep = rep), one_rep())
  }, 1))
  mcse <- mcse_mean(estimates)
  if (mcse <= target) break
  needed <- ceiling(length(estimates) * (mcse / target)^2)
}
```

- The rule looks only at the MCSE, never at the result itself. Stopping because
  a result looks good is optional stopping.
- When only the direction matters ("it increases"), a looser target will do: an
  MCSE of 10% of the slope puts it ten MCSEs from 0.
- For a proportion near a known value the number follows beforehand: coverage of
  .95 with an MCSE of 1% takes 475 datasets.
- Write down per study where each number comes from: derived, or estimated from
  a pilot.

### Any single dataset again

With a seed per dataset (above), one dataset can be made and analysed again, to
look into a strange result. For that:

- Keep a final table with a row per result, with the design and the dataset's
  number, and save the raw results (estimate, SD, interval, true value). Bias,
  coverage and the like can then be calculated later without running again.
- Test it: run one dataset again and compare it with the table.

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

### Until every result is precise enough

When the cells need very different numbers of datasets, or a run takes days, use
the package [SimScheduler](https://github.com/dm-k1/SimScheduler). You say how
precise each result must be. It gives batches to the workers until that is
reached, saves them, goes on after a stop, and stops when your code changed
halfway. SimDesign (tried with 2.29) goes on, and mixes old and new results
without saying so.

A dataset should take seconds or more: for quick ones, SimDesign or a loop is
simpler.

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
- A home-made loop that runs until the MCSE is small enough: SimScheduler does
  that. For a small study, calculate the number of datasets with the formula
  above.
