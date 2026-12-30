# List the packages in an R-universe

Queries the R-universe API for the packages published there.

## Usage

``` r
my_packages(universe = universe_url())
```

## Arguments

- universe:

  URL of the R-universe. Defaults to `getOption("dmk.universe")`, or
  <https://dm-k1.r-universe.dev>.

## Value

A data frame with columns `package`, `version`, `title`, `url`.

## See also

Other shelf:
[`install_my_packages()`](https://dm-k1.github.io/dmk/reference/install_my_packages.md)

## Examples

``` r
if (FALSE) { # interactive()
my_packages()
}
```
