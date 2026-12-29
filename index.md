# dmk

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
| `usethis::use_standalone("dm-k1/dmk", "dmk-apa")` | [`apa_number()`](https://dm-k1.github.io/dmk/reference/apa_number.md), [`apa_p()`](https://dm-k1.github.io/dmk/reference/apa_p.md), [`apa_ci()`](https://dm-k1.github.io/dmk/reference/apa_ci.md), [`apa_df()`](https://dm-k1.github.io/dmk/reference/apa_df.md), [`apa_test()`](https://dm-k1.github.io/dmk/reference/apa_test.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-bayes-factor")` | [`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md), [`bridgestan_density()`](https://dm-k1.github.io/dmk/reference/bridgestan_density.md) | GPL-2 |
| `usethis::use_standalone("dm-k1/dmk", "dmk-dry-run")` | [`dry_run_script()`](https://dm-k1.github.io/dmk/reference/dry_run_script.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")` | [`missing_functions()`](https://dm-k1.github.io/dmk/reference/missing_functions.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-parallel-analysis")` | [`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md), [`scree_data()`](https://dm-k1.github.io/dmk/reference/scree_data.md) | GPL (\>= 2) |
| `usethis::use_standalone("dm-k1/dmk", "dmk-permutation")` | [`permute_groups()`](https://dm-k1.github.io/dmk/reference/permute_groups.md), [`perm_p()`](https://dm-k1.github.io/dmk/reference/perm_p.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-plot-layers")` | [`ref_line()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`highlight_line()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`y_from_zero()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`group_dividers()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`divider_lines()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`right_labels()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`label_room()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`scale_fill_cor()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`scale_likert()`](https://dm-k1.github.io/dmk/reference/plot_elements.md), [`hist_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`density_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`heatmap_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`line_point_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`dumbbell_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`dodged_point_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`dodged_estimate_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`estimate_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`share_bar_layers()`](https://dm-k1.github.io/dmk/reference/plot_types.md), [`cor_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`scree_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`scree_plot()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`perm_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`posterior_difference_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`bayes_factor_layers()`](https://dm-k1.github.io/dmk/reference/statistic_plots.md), [`wrap_panels()`](https://dm-k1.github.io/dmk/reference/wrap_panels.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-power")` | [`power_sim()`](https://dm-k1.github.io/dmk/reference/power_sim.md), [`power_find_n()`](https://dm-k1.github.io/dmk/reference/power_find_n.md), [`boot_sig()`](https://dm-k1.github.io/dmk/reference/boot_sig.md), [`path_model()`](https://dm-k1.github.io/dmk/reference/path_model.md), [`path_sim()`](https://dm-k1.github.io/dmk/reference/path_model.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-script-problems")` | [`script_problems()`](https://dm-k1.github.io/dmk/reference/script_problems.md) | MIT |
| `usethis::use_standalone("dm-k1/dmk", "dmk-theme")` | `okabe_ito`, [`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md), [`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md) | MIT |

The files land in `R/`, and the packages they need go into
`DESCRIPTION`. A project that is not a package needs a short
`DESCRIPTION` first:

``` R
Type: project
Package: myproject
Title: My analysis
Version: 0.0.1
```

## Licence

dmk as a whole is GPL-2, because
[`bayes_factor()`](https://dm-k1.github.io/dmk/reference/bayes_factor.md)
is adapted from [brms](https://CRAN.R-project.org/package=brms), which
is GPL-2, and
[`parallel_analysis()`](https://dm-k1.github.io/dmk/reference/parallel_analysis.md)
from [psych](https://CRAN.R-project.org/package=psych), which is GPL
(\>= 2). Copies of those two standalone files keep that licence. The
other standalone files are MIT, as the table above and their headers
say, so a project can copy those under MIT.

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
  Functions_. R package version 0.7.0.9000,
  <https://github.com/dm-k1/dmk>.

A BibTeX entry for LaTeX users is

  @Manual{,
    title = {dmk: Personal Toolbox of Reusable R Functions},
    author = {D.M. Kloppenburg},
    year = {2026},
    note = {R package version 0.7.0.9000},
    url = {https://github.com/dm-k1/dmk},
  }
```

## AI statement

I used Claude (Claude Code) to help write, test and review the code, the
documentation and the how-tos. I checked and tested every change before
it was merged.
