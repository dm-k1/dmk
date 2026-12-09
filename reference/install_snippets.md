# Install the dmk RStudio snippets

Copies the bundled `r.snippets` file into RStudio's snippets directory.
If a different `r.snippets` already exists there, it is first saved as
`r.snippets.bak`.

## Usage

``` r
install_snippets()
```

## Value

The path of the installed file, invisibly.

## Examples

``` r
if (FALSE) { # interactive()
install_snippets()
}
```
