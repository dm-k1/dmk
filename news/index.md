# Changelog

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
