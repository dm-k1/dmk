# Find calls to functions that do not exist

Reads R scripts, without running them, and lists every function they
call that does not exist: a typo such as `mutat()`, a function that was
renamed or removed, or a `package::function()` that the package does not
have.

A function exists when it is in one of the packages that the files
attach with [`library()`](https://rdrr.io/r/base/library.html) or
[`require()`](https://rdrr.io/r/base/library.html), in a package that R
always loads, or made in one of the files. So give all files that are
used together in one call. What is in your workspace, or attached in
your session, does not count.

## Usage

``` r
missing_functions(files, packages = character())
```

## Arguments

- files:

  Paths of the R files.

- packages:

  Names of packages that are attached in another way than with
  [`library()`](https://rdrr.io/r/base/library.html) in these files.
  Also needed for packages that come along with another one, such as
  those of the tidyverse.

## Value

A data frame with one row per file and missing function, with the
columns `file` and `missing`. No rows when nothing is missing.

## Details

It does not see:

- a variable that does not exist, because that looks the same as a
  column name in, for example,
  [`dplyr::filter()`](https://dplyr.tidyverse.org/reference/filter.html);

- a function that is called by its name as text, as in
  `do.call("f", ...)`;

- whether the arguments are right, or a function is made too late: see
  [`script_problems()`](https://dm-k1.github.io/dmk/reference/script_problems.md).

For the code of a package, use `R CMD check`, which does this too.

## See also

Other code checks:
[`dry_run_script()`](https://dm-k1.github.io/dmk/reference/dry_run_script.md),
[`script_problems()`](https://dm-k1.github.io/dmk/reference/script_problems.md)

## Examples

``` r
script <- tempfile(fileext = ".R")
writeLines(c(
  "center <- function(x) x - mean(x)",
  "centre(1:3)",
  "stats::medain(1:3)"
), script)
missing_functions(script)$missing
#> [1] "centre"        "stats::medain"
```
