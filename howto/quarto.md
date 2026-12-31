# APA papers with Quarto

Word, HTML and PDF from one source, in APA 7 style, with the
[apaquarto](https://github.com/wjschne/apaquarto) extension.

## Install

```sh
quarto add wjschne/apaquarto   # run inside the project; installs into _extensions/
```

```r
pak::pak(c("wjschne/apa7", "flextable", "ggplot2", "ragg", "patchwork"))
```

Take `apa7` from GitHub: with CRAN's 0.3.0, `apa_flextable()` failed here
(`<apa7::column_formats>@accuracy` not found, with S7 0.2.2); the GitHub
version (0.3.0.9000) worked. Try CRAN again later.

Quarto must be installed (<https://quarto.org>). Times New Roman must be
installed on the machine, or figures and tables fall back to another font
(see [plotting.md](plotting.md)).

The quickest start is `dmk::use_apa_paper("path/to/paper")`. It copies a
ready template and runs `quarto add` for you. The rest of this file explains
what is in that template and why.

## Set up

### One project file for shared settings

Put the settings every paper needs in `_quarto.yml`, not in the main `.qmd`.
The template's `_quarto.yml` holds:

```yaml
project:
  render: [paper.qmd]   # without this, every .qmd under the folder is rendered

bibliography: references.bib
floatsintext: true
fig-dpi: 300
fig-format: png

knitr:
  opts_chunk:
    dev: "ragg_png"
    fig.retina: 3
    fig.align: center
    echo: false
    warning: false
    message: false

format:
  apaquarto-docx: default
  apaquarto-html: default
  apaquarto-pdf:
    documentmode: man

suppress-author-note: true
suppress-corresponding-paragraph: true
suppress-orcid: true
suppress-impact-statement: true
```

Quarto merges `_quarto.yml` with the YAML header of each document, so
`paper.qmd` keeps only what belongs to that paper: title, authors, abstract,
keywords. The template renders to docx and html with the settings in
`_quarto.yml` (checked with Quarto 1.11 and apaquarto 7.0.5). The PDF format was
not tested.

### Figure device and DPI go in the YAML

`fig-dpi`, `fig-format` and `knitr: opts_chunk: dev` are read by Quarto before
knitr runs. Setting them with `knitr::opts_chunk$set()` in a setup chunk comes
too late and does nothing. `ragg_png` gives clean text rendering; `fig.retina:
3` keeps figures sharp in HTML.

### Caching

Leave `execute: cache: true` on and do not add `cache-rebuild: true`. The two
cancel out: every render rebuilds the cache, so you pay for caching and never
get it. To force one rebuild, render with `quarto render --cache-refresh`.
For slow steps (models, simulations) also see `cached::cached()` and its use in
[jupyter.md](jupyter.md).

### One bibliography per project

One `references.bib` in the project root, listed under `bibliography:`.
Do not keep a `.bib` per chapter. `apa.csl` ships with the extension, so no
`csl:` line is needed.

## Use

### Main file that includes chapters

```markdown
{{< include _setup.qmd >}}

{{< include chapters/01-introduction.qmd >}}
{{< include chapters/02-method.qmd >}}

# References

::: {#refs}
:::
```

Quarto pastes every include in before knitr runs. So a chunk in an included
file ends up in the one document, and chunk labels must be unique. A path
inside an included file is read from the folder of the main document, not
from the folder of the included file (`../_setup.qmd` in `chapters/` failed
for that reason). Include `_setup.qmd` once, in the main file.

### Setup chunk without a label

```r
#| include: false
flextable::set_flextable_defaults(...)
ggplot2::theme_set(apa_theme)
```

`_setup.qmd` is included at the top of the paper. If it is also included in
chapters (so a chapter can be rendered alone), a labelled chunk would appear
twice and fail with "Duplicate chunk label". An unlabelled chunk is numbered by
knitr, so including it many times is fine. Do not call `library()`; write
`pkg::fn()`.

### Options per chunk

```r
#| label: fig-power
#| fig-cap: "Power by Sample Size"
#| fig-width: 6.5
#| fig-height: 4
#| apa-note: "Dashed line: .80 power. *N* per group."
```

- Labels start with `fig-` or `tbl-` to be numbered and cross-referenced
  with `@fig-power`.
- Width 6.5 inches is the text width of an APA page. See
  [plotting.md](plotting.md).
- `apa-note` adds the "Note." line under the table or figure. Markdown works
  (`*N*`).
- Tables: `tbl-cap:` and the same `apa-note`. See [tables.md](tables.md).

### Space after tables and figures in Word

Nothing to do: apaquarto puts an empty line's worth of space before whatever
comes after a table or figure. Checked with version 7.3.3, for a paragraph,
list, heading and equation.

**An older paper** can still have `&nbsp;` lines for this. Update the extension
(`quarto update extension wjschne/apaquarto`), then take those lines out. Set no
`reference-doc` for it: apaquarto has its own, and another one would replace all
its styles.

### Statistics in the text

Compute them in inline R; never type them. See [tables.md](tables.md).

## Not this

- Copying `_extensions/wjschne/apaquarto` from one project to another. The
  copies drift apart. Run `quarto add wjschne/apaquarto` in each project, and
  `quarto update extension wjschne/apaquarto` to upgrade.
- Settings in the YAML header of the main `.qmd`. They get copied between
  papers with their mistakes. Use `_quarto.yml`.
- `cache: true` together with `cache-rebuild: true`.
- `knitr::opts_chunk$set(dev = ..., dpi = ...)` for the figure device.
- A labelled setup chunk in an included file.
- Statistics typed by hand into the text. Use `dmk::apa_test()` and friends.
