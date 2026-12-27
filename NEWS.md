# dmk (development version)

* Breaking change: the standalone files have dmk in their name, so a copy shows
  where it comes from: `standalone-theme.R` is now `standalone-dmk-theme.R`,
  copied with `usethis::use_standalone("dm-k1/dmk", "dmk-theme")`. Their headers
  have a `version` line. Existing copies keep working; when updating one, delete
  the old file and change the lines that `source()` it.
* New `missing_functions()`, also as a standalone file,
  `standalone-dmk-missing-functions.R`: finds calls to functions that do not exist
  in R scripts, without running them. `howto/ci.md` shows how to run it on
  GitHub.
* New `script_problems()`, also as a standalone file,
  `standalone-dmk-script-problems.R`: finds functions and variables that a script
  uses before it makes them, and calls to its own functions with wrong or lacking
  arguments, without running it.
* New `dry_run_script()`, also as a standalone file, `standalone-dmk-dry-run.R`:
  runs a script in a temporary copy of its project, with quick stand-ins for its slow
  functions, to find mistakes after a slow step in seconds.

# dmk 0.6.0

* Breaking change: `cached()` and `cached_info()` are removed from dmk,
  together with `standalone-cache.R`. They now live in their own package,
  [cached](https://github.com/dm-k1/cached). Install it with
  `install.packages("cached", repos = c("https://dm-k1.r-universe.dev", "https://cloud.r-project.org"))`
  and use `cached::cached()`. The option `dmk.cache_dir` is now called
  `cached.dir`. Results saved with dmk 0.5.0 or older are computed again once.
* New `bayes_factor()`, also as a standalone file,
  `standalone-bayes-factor.R`: `brms::bayes_factor()` with a `density` argument
  that chooses what calculates the density of the models. The default is rstan,
  as in brms, which compiles models from cmdstanr again. It masks the brms
  function, so attach dmk after brms.
* New `bridgestan_density()`, for that argument: it calculates the density with
  BridgeStan, which builds once per Stan code, also when several R processes
  start at the same time.
* dmk is now licensed GPL-2 instead of GPL (>= 2), because
  `bayes_factor()` is adapted from brms (GPL-2).

# dmk 0.5.0

* `cached()` hashes environments, R6 and reference class objects by their
  content instead of their address: a changed field now reruns the step, and
  a new R session no longer reruns it. The key holds the R version as
  major.minor, so a patch update of R keeps the cache. Both change the key
  once, so existing caches rerun one time.
* `cached()` now notices changes it used to miss, which loaded the old value:
  S3 methods (functions named `generic.class`), S4 methods, functions named by
  a string (as in `do.call("f")`), and the variables of two closures with the
  same code. Packages installed from GitHub count by their commit, and a cache
  file that cannot be saved gives a warning. The help page says which options
  to pass in `extra`.
* `cached()` saves `sessionInfo()` with each value, as a record (not part of
  the key). New `cached_info()` reads a cache file without running it: when
  the value was computed, how long it took, the parts of its key and the
  session (R, platform, BLAS, package versions).
* New plot layers in the style of `theme_dmk()`, also as a standalone file,
  `standalone-plot-layers.R`: elements (`ref_line()`, `highlight_line()`,
  `group_dividers()`, `right_labels()`, `scale_fill_cor()`, ...), plot types
  (`hist_layers()`, `heatmap_layers()`, `estimate_layers()`, ...), statistic
  plots (`scree_layers()`, `scree_plot()`, `perm_layers()`,
  `bayes_factor_layers()`, ...) and `wrap_panels()` (needs patchwork).
* New `scree_data()`: a `parallel_analysis()` result as a data frame.
* `set_theme_dmk(geoms = TRUE)` also sets geom defaults.
* New "Notebook style" section in `howto/plotting.md`.
* New how-to `howto/jupyter.md`: analyses as Jupyter notebooks with R, with
  `cached()`, linting notebooks, and outputs that hold participant data.
* New power analysis by simulation: `power_sim()` estimates power and joint
  power with Monte Carlo standard errors, the same on any number of cores;
  `power_find_n()` searches for the smallest sample size by bisection and can
  resume from a checkpoint; `boot_sig()` is a fast percentile bootstrap test;
  `path_model()` and `path_sim()` simulate standardised path and mediation
  models. Also a standalone file, `standalone-power.R`.
* New how-to `howto/power.md`.
* New `use_apa_paper()`: copies a template for an APA 7 paper with Quarto and
  apaquarto (project file, setup chunk with table and figure defaults,
  example chapter) and adds the apaquarto extension.
* New APA formatting functions for text and tables: `apa_number()`, `apa_p()`,
  `apa_ci()`, `apa_df()` and `apa_test()` (for example
  `*t*(58) = 2.31, *p* = .025`). They drop the leading zero where APA asks,
  use a true minus sign and print `"< .001"` and `"> .999"`. Also a standalone
  file, `standalone-apa.R`, copied with
  `usethis::use_standalone("dm-k1/dmk", "apa")`.
* New how-to `howto/setup.md`: what to install on a new computer.

# dmk 0.4.0

* New `parallel_analysis()`: Horn's parallel analysis for the number of
  principal components, as `psych::fa.parallel(fa = "pc", sim = FALSE)` does
  it, with the correlations computed by any function you pass in. It also
  returns the cut-off line that `fa.parallel()` drops. Also a standalone file,
  `standalone-parallel-analysis.R`.
* dmk is now licensed GPL (>= 2) instead of MIT, because `parallel_analysis()`
  is adapted from psych (GPL). The other standalone files stay MIT.

# dmk 0.3.0

* The code of `cached()`, `permute_groups()`, `perm_p()`, `theme_dmk()`,
  `set_theme_dmk()` and `okabe_ito` now lives in standalone files
  (`standalone-cache.R`, `standalone-permutation.R`, `standalone-theme.R`, and
  `standalone-checks.R` that the first two need). A project can copy them with
  `usethis::use_standalone("dm-k1/dmk", "cache")` instead of depending on dmk.
  The exported functions are unchanged.

# dmk 0.2.0

* New `cached()` stores the result of a slow computation on disk and reruns it
  only when its code, the variables and functions it uses, their packages or
  the random number state change.
* New `permute_groups()` and `perm_p()` for two-group permutation tests, with
  optional shuffling within strata and parallel runs.
* New `theme_dmk()`, `set_theme_dmk()` and the `okabe_ito` palette for plots.

# dmk 0.1.0

* Initial setup: count_share(), install_snippets(), my_packages(), install_my_packages().
