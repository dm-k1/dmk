# Changelog

## dmk (development version)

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
- [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md) hashes
  environments, R6 and reference class objects by their content instead
  of their address: a changed field now reruns the step, and a new R
  session no longer reruns it. The key holds the R version as
  major.minor, so a patch update of R keeps the cache. Both change the
  key once, so existing caches rerun one time.
- [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md) now
  notices changes it used to miss, which loaded the old value: S3
  methods (functions named `generic.class`), S4 methods, functions named
  by a string (as in `do.call("f")`), and the variables of two closures
  with the same code. Packages installed from GitHub count by their
  commit, and a cache file that cannot be saved gives a warning. The
  help page says which options to pass in `extra`.
- [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md) saves
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html) with each
  value, as a record (not part of the key). New
  [`cached_info()`](https://dm-k1.github.io/dmk/reference/cached_info.md)
  reads a cache file without running it: when the value was computed,
  how long it took, the parts of its key and the session (R, platform,
  BLAS, package versions).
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
  with [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md),
  linting notebooks, and outputs that hold participant data.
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

- The code of
  [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md),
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

- New [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md)
  stores the result of a slow computation on disk and reruns it only
  when its code, the variables and functions it uses, their packages or
  the random number state change.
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
