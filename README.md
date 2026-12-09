
<!-- README.md is generated from README.Rmd. Please edit that file -->

# dmk

<!-- badges: start -->

[![R-CMD-check](https://github.com/dm-k1/dmk/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/dm-k1/dmk/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/dm-k1/dmk/graph/badge.svg)](https://app.codecov.io/gh/dm-k1/dmk)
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

`cached()`, the permutation tests, parallel analysis and the plot theme
also come as standalone files, for projects that should not depend on
dmk. Each copy keeps a header naming this repository and the date, so it
can be updated later:

``` r
usethis::use_standalone("dm-k1/dmk", "cache")       # cached()
usethis::use_standalone("dm-k1/dmk", "permutation") # permute_groups(), perm_p()
usethis::use_standalone("dm-k1/dmk", "theme")       # theme_dmk(), okabe_ito
usethis::use_standalone("dm-k1/dmk", "parallel-analysis") # parallel_analysis()
```

The files land in `R/`, and the packages they need go into
`DESCRIPTION`. A project that is not a package needs a short
`DESCRIPTION` first:

    Type: project
    Package: myproject
    Title: My analysis
    Version: 0.0.1

## Licence

dmk as a whole is GPL (\>= 2), because `parallel_analysis()` is adapted
from [psych](https://CRAN.R-project.org/package=psych), which is GPL.
The other standalone files are MIT, as their headers say, so a project
can copy those under MIT; a copy of `standalone-parallel-analysis.R`
stays GPL.

## Snippets

Code that is not (yet) worth a function lives in the `snippets/` folder
as plain markdown. Anything I copy into three projects gets promoted to
a function.
