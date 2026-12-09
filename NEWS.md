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
