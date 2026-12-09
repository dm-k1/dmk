# dmk 0.2.0

* New `cached()` stores the result of a slow computation on disk and reruns it
  only when its code, the variables and functions it uses, their packages or
  the random number state change.
* New `permute_groups()` and `perm_p()` for two-group permutation tests, with
  optional shuffling within strata and parallel runs.
* New `theme_dmk()`, `set_theme_dmk()` and the `okabe_ito` palette for plots.

# dmk 0.1.0

* Initial setup: count_share(), install_snippets(), my_packages(), install_my_packages().
