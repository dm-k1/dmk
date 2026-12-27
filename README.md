
<!-- README.md is generated from README.Rmd. Please edit that file -->

# dmk

<!-- badges: start -->

[![CI](https://github.com/dm-k1/dmk/actions/workflows/ci.yaml/badge.svg)](https://github.com/dm-k1/dmk/actions/workflows/ci.yaml)
[![Weekly
check](https://github.com/dm-k1/dmk/actions/workflows/R-CMD-check.yaml/badge.svg?event=schedule)](https://github.com/dm-k1/dmk/actions/workflows/R-CMD-check.yaml?query=event%3Aschedule)
[![Codecov test
coverage](https://codecov.io/gh/dm-k1/dmk/graph/badge.svg)](https://app.codecov.io/gh/dm-k1/dmk)
[![R-universe
version](https://dm-k1.r-universe.dev/dmk/badges/version)](https://dm-k1.r-universe.dev/dmk)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

dmk is my personal toolbox of small, reusable R functions, grouped by
topic. See the [package site](https://dm-k1.github.io/dmk/) for the full
reference.

## Installation

From [R-universe](https://dm-k1.r-universe.dev):

``` r
install.packages(
  "dmk",
  repos = c("https://dm-k1.r-universe.dev", "https://cloud.r-project.org")
)
```

Or from GitHub:

``` r
# install.packages("pak")
pak::pak("dm-k1/dmk")
```

## Example

``` r
library(dmk)
count_share(mtcars, cyl)
#>   cyl  n   share
#> 1   4 11 0.34375
#> 2   6  7 0.21875
#> 3   8 14 0.43750
```

## Copying code into a project

Some functions also come as standalone files, for projects that should
not depend on dmk. Each copy has dmk in its file name, and a header with
this repository, the version and the date, so it can be updated later.
This table is built from those headers:

| Copy with | Gives you | Licence |
|----|----|----|
| `usethis::use_standalone("dm-k1/dmk", "dmk-apa")` | `apa_number()`, `apa_p()`, `apa_ci()`, `apa_df()`, `apa_test()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-bayes-factor")` | `bayes_factor()`, `bridgestan_density()` | GPL-2 |
| `usethis::use_standalone("dm-k1/dmk", "dmk-dry-run")` | `dry_run_script()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")` | `missing_functions()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-parallel-analysis")` | `parallel_analysis()`, `scree_data()` | GPL (\>= 2) |
| `usethis::use_standalone("dm-k1/dmk", "dmk-permutation")` | `permute_groups()`, `perm_p()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-plot-layers")` | `ref_line()`, `highlight_line()`, `y_from_zero()`, `group_dividers()`, `divider_lines()`, `right_labels()`, `label_room()`, `scale_fill_cor()`, `scale_likert()`, `hist_layers()`, `density_layers()`, `heatmap_layers()`, `line_point_layers()`, `dumbbell_layers()`, `dodged_point_layers()`, `dodged_estimate_layers()`, `estimate_layers()`, `share_bar_layers()`, `cor_layers()`, `scree_layers()`, `scree_plot()`, `perm_layers()`, `posterior_difference_layers()`, `bayes_factor_layers()`, `wrap_panels()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-power")` | `power_sim()`, `power_find_n()`, `boot_sig()`, `path_model()`, `path_sim()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-script-problems")` | `script_problems()` | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-theme")` | `okabe_ito`, `theme_dmk()`, `set_theme_dmk()` | MIT |

The files land in `R/`, and the packages they need go into
`DESCRIPTION`. A project that is not a package needs a short
`DESCRIPTION` first:

    Type: project
    Package: myproject
    Title: My analysis
    Version: 0.0.1

## Licence

dmk as a whole is GPL-2, because `bayes_factor()` is adapted from
[brms](https://CRAN.R-project.org/package=brms), which is GPL-2, and
`parallel_analysis()` from
[psych](https://CRAN.R-project.org/package=psych), which is GPL (\>= 2).
Copies of those two standalone files keep that licence. The other
standalone files are MIT, as the table above and their headers say, so a
project can copy those under MIT.

## How-tos

The [`howto/`](https://github.com/dm-k1/dmk/tree/main/howto) folder
holds short markdown guides per topic (making a package, parallel
running, simulation, plotting): what to install, how to set it up, how
to use it, and which tools not to use instead; its README lists the
files and the rule for promoting a snippet to a function. Unsorted code
and notes go in
[`snippets/`](https://github.com/dm-k1/dmk/tree/main/snippets) first.

## Citation

``` r
citation("dmk")
To cite package 'dmk' in publications use:

  Kloppenburg D (2026). _dmk: Personal Toolbox of Reusable R
  Functions_. R package version 0.6.0.9000,
  <https://github.com/dm-k1/dmk>.

A BibTeX entry for LaTeX users is

  @Manual{,
    title = {dmk: Personal Toolbox of Reusable R Functions},
    author = {D.M. Kloppenburg},
    year = {2026},
    note = {R package version 0.6.0.9000},
    url = {https://github.com/dm-k1/dmk},
  }
```

## AI statement

I used Claude (Claude Code) to help write, test and review the code, the
documentation and the how-tos. I checked and tested every change before
it was merged.
