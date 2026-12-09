# Changelog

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
