# Changelog

## dmk (development version)

- The help pages and the README are checked as British English.

## dmk 0.8.0

- Breaking change: `count_share()` and `install_snippets()` are removed.
  In place of `count_share(data, x)`:
  `dplyr::count(data, x) |> dplyr::mutate(share = n / sum(n))`.
- [`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md) counts a
  permutation that equals the observed value but for a rounding error.
  The p-value could be too low, mostly for small groups and scores with
  decimals.
- [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  and
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
  give the same results for the same seed on any number of cores,
  without `RNGkind("L'Ecuyer-CMRG")`. On one core the numbers stay as
  they were, unless `statistic` uses random numbers or a resample is
  drawn again.
- [`path_sim()`](https://dm-k1.github.io/dmk/reference/path_model.md)
  stops when your own generator has another variance than the model, or
  gives another number of values than `n`. Before, the effects were not
  the ones you asked for.
- [`scale_likert()`](https://dm-k1.github.io/dmk/reference/plot_elements.md)
  keeps the bars at the first and the last scale point, which ggplot2
  dropped. The axis is half a point longer on both sides.
- [`scale_fill_cor()`](https://dm-k1.github.io/dmk/reference/plot_elements.md)
  and
  [`cor_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md)
  give a correlation beyond `limit` the end colour. It was white, as if
  there was no correlation.
- [`perm_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md)
  shows `p < 0.001` and not `p = 0.000`.
- [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
  has `cores`, as the other functions that run in parallel. It stops
  when one of the parallel processes is lost; before, that resample was
  left out without a word.
- [`dry_run_script()`](https://dm-k1.github.io/dmk/reference/dry_run_script.md)
  says that a path is outside the project also when that folder starts
  with the name of the project, such as `proj_old` next to `proj`.
- [`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md)
  stops at a name in `var` that is not in `paths`. A misspelled name
  added a variable, and the one that was meant kept variance 1.
- [`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md)
  stops when its values have different lengths, and gives `na` when the
  degrees of freedom are missing. The `apa_*()` functions give no text
  for no values, and
  [`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md) accepts
  `Inf`.
- [`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)
  and
  [`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md)
  use the option `mc.cores` when you do not give `cores`, as the other
  functions do. It was 1 core. The results stay the same.
- [`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)
  and
  [`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md):
  joint power counts only simulations where every effect has a result.
  It was too low when `analyse` sometimes gave a missing result. There
  is now a warning when that happens. Without missing results, nothing
  changes.
- [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  leaves out rows of other groups. With `levels`, their values ended up
  in the two groups that were compared, so the p-values could be wrong.
  Data with exactly two groups and no missing values give the same
  results as before.
- [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  stops when `group` or `strata` has a missing value, or when `levels`
  has a group that is not in the data. Before, it gave results that
  could be wrong.
- [`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md) gives
  `NA` for a missing observed value. It gave the smallest possible
  p-value.
- [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  has an argument `cores`; the default is still the `mc.cores` option.
- The README starts with what you can do, and names the other packages.
  The how-tos are written for any reader, and no longer about one set of
  projects.
- `howto/code.md` starts with using a function or package yourself, and
  has new parts on names that the user chose and on what you save.
  `howto/testing.md` says how to choose a case where a mistake shows.
  New `snippets/plant_mistakes.R` tests whether the tests notice a
  mistake.
- `howto/simulation.md` and `howto/parallel.md` point to SimScheduler.
- The setup steps of the CI jobs stop after 10 minutes, for when a
  download stalls. `howto/ci.md` says what to do then, and how to see
  the results on R-devel.
- `howto/simulation.md`: `seed_from()` gives the same seed for `200` and
  `200L`, in any order. This changes the seeds it makes, so keep the old
  one in a study with results.
- New how-to `howto/containers.md`: when a study needs a container
  image, what goes in it, and how to know later which image made a
  result.
- New how-to `howto/mise.md`: `mise run preview` shows which checks
  GitHub will run, and why, before a push.
- New how-to `howto/restructuring.md`: restructuring a project without
  changing its results.
- New how-to `howto/stan.md`: Stan, brms, BridgeStan, BayesFactor and
  SBC, for one model, Bayes factors and thousands of fits.

## dmk 0.7.0

- Breaking change: the standalone files have dmk in their name, so a
  copy shows where it comes from: `standalone-theme.R` is now
  `standalone-dmk-theme.R`, copied with
  `usethis::use_standalone("dm-k1/dmk", "dmk-theme")`. Their headers
  have a `version` line. Existing copies keep working; when updating
  one, delete the old file and change the lines that
  [`source()`](https://rdrr.io/r/base/source.html) it.
- New
  [`missing_functions()`](https://dm-k1.github.io/dmk/reference/missing_functions.md),
  also as a standalone file, `standalone-dmk-missing-functions.R`: finds
  calls to functions that do not exist in R scripts, without running
  them. `howto/ci.md` shows how to run it on GitHub.
- New
  [`script_problems()`](https://dm-k1.github.io/dmk/reference/script_problems.md),
  also as a standalone file, `standalone-dmk-script-problems.R`: finds
  functions and variables that a script uses before it makes them, and
  calls to its own functions with wrong or lacking arguments, without
  running it.
- New
  [`dry_run_script()`](https://dm-k1.github.io/dmk/reference/dry_run_script.md),
  also as a standalone file, `standalone-dmk-dry-run.R`: runs a script
  in a temporary copy of its project, with quick stand-ins for its slow
  functions, to find mistakes after a slow step in seconds.

## dmk 0.6.0

- Breaking change: `cached()` and `cached_info()` are removed from dmk,
  together with `standalone-cache.R`. They now live in their own
  package, [cached](https://github.com/dm-k1/cached). Install it with
  `install.packages("cached", repos = c("https://dm-k1.r-universe.dev", "https://cloud.r-project.org"))`
  and use `cached::cached()`. The option `dmk.cache_dir` is now called
  `cached.dir`. Results saved with dmk 0.5.0 or older are computed again
  once.
- New
  [`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md),
  also as a standalone file, `standalone-bayes-factor.R`:
  [`brms::bayes_factor()`](https://rdrr.io/pkg/bridgesampling/man/bf.html)
  with a `density` argument that chooses what calculates the density of
  the models. The default is rstan, as in brms, which compiles models
  from cmdstanr again. It masks the brms function, so attach dmk after
  brms.
- New
  [`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md),
  for that argument: it calculates the density with BridgeStan, which
  builds once per Stan code, also when several R processes start at the
  same time.
- dmk is now licensed GPL-2 instead of GPL (\>= 2), because
  [`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md)
  is adapted from brms (GPL-2).

## dmk 0.5.0

- `cached()` hashes environments, R6 and reference class objects by
  their content instead of their address: a changed field now reruns the
  step, and a new R session no longer reruns it. The key holds the R
  version as major.minor, so a patch update of R keeps the cache. Both
  change the key once, so existing caches rerun one time.
- `cached()` now notices changes it used to miss, which loaded the old
  value: S3 methods (functions named `generic.class`), S4 methods,
  functions named by a string (as in `do.call("f")`), and the variables
  of two closures with the same code. Packages installed from GitHub
  count by their commit, and a cache file that cannot be saved gives a
  warning. The help page says which options to pass in `extra`.
- `cached()` saves
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) with each
  value, as a record (not part of the key). New `cached_info()` reads a
  cache file without running it: when the value was computed, how long
  it took, the parts of its key and the session (R, platform, BLAS,
  package versions).
- New plot layers in the style of
  [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
  also as a standalone file, `standalone-plot-layers.R`: elements
  ([`ref_line()`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
  [`highlight_line()`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
  [`group_dividers()`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
  [`right_labels()`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
  [`scale_fill_cor()`](https://dm-k1.github.io/dmk/reference/plot_elements.md),
  …), plot types
  ([`hist_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md),
  [`heatmap_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md),
  [`estimate_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md),
  …), statistic plots
  ([`scree_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
  [`scree_plot()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
  [`perm_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
  [`bayes_factor_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md),
  …) and
  [`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md)
  (needs patchwork).
- New
  [`scree_data()`](https://dm-k1.github.io/dmk/reference/scree_data.md):
  a
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
  result as a data frame.
- `set_theme_dmk(geoms = TRUE)` also sets geom defaults.
- New “Notebook style” section in `howto/plotting.md`.
- New how-to `howto/jupyter.md`: analyses as Jupyter notebooks with R,
  with `cached()`, linting notebooks, and outputs that hold participant
  data.
- New power analysis by simulation:
  [`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md)
  estimates power and joint power with Monte Carlo standard errors, the
  same on any number of cores;
  [`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md)
  searches for the smallest sample size by bisection and can resume from
  a checkpoint;
  [`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md) is a
  fast percentile bootstrap test;
  [`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md)
  and
  [`path_sim()`](https://dm-k1.github.io/dmk/reference/path_model.md)
  simulate standardised path and mediation models. Also a standalone
  file, `standalone-power.R`.
- New how-to `howto/power.md`.
- New
  [`use_apa_paper()`](https://dm-k1.github.io/dmk/reference/use_apa_paper.md):
  copies a template for an APA 7 paper with Quarto and apaquarto
  (project file, setup chunk with table and figure defaults, example
  chapter) and adds the apaquarto extension.
- New APA formatting functions for text and tables:
  [`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md),
  [`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md),
  [`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md),
  [`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md) and
  [`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md) (for
  example `*t*(58) = 2.31, *p* = .025`). They drop the leading zero
  where APA asks, use a true minus sign and print `"< .001"` and
  `"> .999"`. Also a standalone file, `standalone-apa.R`, copied with
  `usethis::use_standalone("dm-k1/dmk", "apa")`.
- New how-to `howto/setup.md`: what to install on a new computer.

## dmk 0.4.0

- New
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md):
  Horn’s parallel analysis for the number of principal components, as
  `psych::fa.parallel(fa = "pc", sim = FALSE)` does it, with the
  correlations computed by any function you pass in. It also returns the
  cut-off line that `fa.parallel()` drops. Also a standalone file,
  `standalone-parallel-analysis.R`.
- dmk is now licensed GPL (\>= 2) instead of MIT, because
  [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
  is adapted from psych (GPL). The other standalone files stay MIT.

## dmk 0.3.0

- The code of `cached()`,
  [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md),
  [`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md),
  [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
  [`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md)
  and `okabe_ito` now lives in standalone files (`standalone-cache.R`,
  `standalone-permutation.R`, `standalone-theme.R`, and
  `standalone-checks.R` that the first two need). A project can copy
  them with `usethis::use_standalone("dm-k1/dmk", "cache")` instead of
  depending on dmk. The exported functions are unchanged.

## dmk 0.2.0

- New `cached()` stores the result of a slow computation on disk and
  reruns it only when its code, the variables and functions it uses,
  their packages or the random number state change.
- New
  [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md)
  and [`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md) for
  two-group permutation tests, with optional shuffling within strata and
  parallel runs.
- New
  [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md),
  [`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md)
  and the `okabe_ito` palette for plots.

## dmk 0.1.0

- Initial setup: count_share(), install_snippets(), my_packages(),
  install_my_packages().
