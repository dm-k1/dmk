# Start an APA paper with Quarto

Copies the bundled `apa-paper` template into `path`: a `_quarto.yml`
with the format settings, `paper.qmd`, `_setup.qmd` (table and figure
defaults), `references.bib`, an example chapter and a `.gitignore`. Then
it installs the apaquarto extension with `quarto add wjschne/apaquarto`,
so the extension is never copied by hand from another project.

## Usage

``` r
use_apa_paper(path = ".", overwrite = FALSE, add_extension = TRUE)
```

## Arguments

- path:

  Folder to put the files in. Created if missing.

- overwrite:

  Replace files that already exist? If `FALSE`, the function stops and
  lists them, before it copies anything.

- add_extension:

  Run `quarto add wjschne/apaquarto` in `path`? Needs Quarto on the
  `PATH` and an internet connection.

## Value

`path`, invisibly.

## Details

See `howto/quarto.md` in the dmk repository for why the template looks
like this. The template needs the apa7, flextable and ggplot2 packages
to render.

## Examples

``` r
if (FALSE) { # interactive()
use_apa_paper(file.path(tempdir(), "my-paper"), add_extension = FALSE)
}
```
