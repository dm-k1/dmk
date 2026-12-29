# Count rows per group and add each group's share

Count rows per group and add each group's share

## Usage

``` r
count_share(data, ...)
```

## Arguments

- data:

  A data frame.

- ...:

  Columns to group by.

## Value

`data` counted by group, with `n` and `share` columns (a tibble if
`data` is a tibble, otherwise a data frame).

## Examples

``` r
count_share(mtcars, cyl)
#>   cyl  n   share
#> 1   4 11 0.34375
#> 2   6  7 0.21875
#> 3   8 14 0.43750
```
