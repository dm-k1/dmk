# Find wrong order and wrong arguments in scripts

Reads R scripts, without running them, and lists:

- a function or variable that is used before the line that makes it;

- a call to one of the scripts' own functions with an argument that it
  does not have, or without one that it needs.

Use it next to
[`missing_functions()`](https://dm-k1.github.io/dmk/reference/missing_functions.md),
which finds functions that do not exist at all.

## Usage

``` r
script_problems(files)
```

## Arguments

- files:

  Paths of the R files. Give all files that are used together in one
  call.

## Value

A data frame with one row per problem, with the columns `file`, `line`
and `problem`. No rows when nothing is found.

## Details

It is careful: it reports what is almost certainly wrong, and stays
silent when it cannot know. So no rows does not prove that a script
runs. It does not see:

- a variable used too early inside a function of a package, such as
  `dplyr::filter(d, y > limit)`, because `limit` could be a column of
  `d`;

- a variable used too early after
  [`load()`](https://rdrr.io/r/base/load.html),
  [`attach()`](https://rdrr.io/r/base/attach.html), or
  [`source()`](https://rdrr.io/r/base/source.html) of a file that is not
  in `files`, because these can make any variable;

- something used too early inside a function, which matters only when
  that function is called;

- arguments of functions from packages, and of functions that the files
  make more than once.

An argument counts as needed when it has no default and the function
uses it. R allows leaving it out when that line of the function is not
reached; such a call is reported although it works. Test for it with
[`missing()`](https://rdrr.io/r/base/missing.html), or give it a default
such as `NULL`.

## See also

Other code checks:
[`dry_run_script()`](https://dm-k1.github.io/dmk/reference/dry_run_script.md),
[`missing_functions()`](https://dm-k1.github.io/dmk/reference/missing_functions.md)

## Examples

``` r
script <- tempfile(fileext = ".R")
writeLines(c(
  "scores <- center(c(1, 5, 9), by = 5)",
  "center <- function(x, middle) x - middle",
  "center(scores)"
), script)
script_problems(script)[c("line", "problem")]
#>   line                                   problem
#> 1    1 `center` is used here, but made on line 2
#> 2    1        center(): unused argument (by = 5)
#> 3    3           center(): no value for `middle`
```
