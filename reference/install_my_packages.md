# Install my packages from R-universe

Install my packages from R-universe

## Usage

``` r
install_my_packages(packages = NULL, universe = universe_url(), ...)
```

## Arguments

- packages:

  Character vector of package names. If `NULL`, all packages in the
  universe are installed.

- universe:

  URL of the R-universe.

- ...:

  Passed to
  [`utils::install.packages()`](https://rdrr.io/r/utils/install.packages.html).

## Value

Called for its side effect; returns `NULL` invisibly.

## See also

Other shelf:
[`my_packages()`](https://dm-k1.github.io/dmk/reference/my_packages.md)

## Examples

``` r
if (FALSE) { # interactive()
install_my_packages("dmk")
}
```
