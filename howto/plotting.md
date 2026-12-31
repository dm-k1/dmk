# Plotting

## Find what you need

| I want to | Section |
|---|---|
| set the theme once | [Set up](#set-up) |
| choose colours | [Colours](#colours) |
| save a figure | [Saving figures](#saving-figures) |
| make a figure for a paper | [Figures for a paper](#figures-for-a-paper) |
| get the same figure on another computer | [The same figure](#the-same-figure-on-another-computer) |
| label panels A, B, C | [Panels labelled](#panels-labelled-a-b-c) |
| compare panels | [The same y axis](#panels-that-are-compared-the-same-y-axis) |
| show a permutation or bootstrap distribution | [Distribution](#distribution-with-the-observed-value-permutation-bootstrap) |
| draw a power curve | [Power curve](#power-curve-in-greyscale) |
| order a file with many plots | [A large plots.R](#a-large-plotsr-in-layers) |
| plot in a notebook, or show a parallel analysis | [Notebook style](#notebook-style-jupyter-quarto) |

## Install

```r
pak::pak(c("ggplot2", "dm-k1/dmk"))   # dmk also from https://dm-k1.r-universe.dev
pak::pak(c("patchwork", "ragg", "systemfonts"))   # paper figures
pak::pak(c("ggtext", "ggpattern"))                # only when needed (see below)
```

## Set up

```r
dmk::set_theme_dmk()   # theme_dmk() as the default for this session
```

A project that should not depend on dmk copies the theme instead:
`usethis::use_standalone("dm-k1/dmk", "dmk-theme")`. For the ready-made layers
(see "Notebook style" below) also copy
`usethis::use_standalone("dm-k1/dmk", "dmk-plot-layers")`, which needs the theme.

## Use

### Colours

```r
ggplot(df, aes(x, y, colour = group)) +
  geom_point() +
  scale_colour_manual(values = unname(dmk::okabe_ito))
```

`okabe_ito` is named (`blue`, `vermillion`, `bluish_green`, `orange`, ...), so
`okabe_ito[["vermillion"]]` picks one colour. The palette is colour-blind safe.

### Saving figures

```r
ggsave("figures/fig-1.pdf", plot, width = 16, height = 10, units = "cm",
       create.dir = TRUE)
```

Save a PDF for the paper and a PNG (`dpi = 300`) for slides. Set the size in cm
here, not by resizing later, so text stays at `base_size`.

### Figures for a paper

- Width: 6.5 in (16.5 cm), the text width of an APA page. Height as needed.
- Resolution: 300 dpi, drawn with ragg (`ragg::agg_png()`); in Quarto this is
  set in the YAML, see [quarto.md](quarto.md).
- Font: Times New Roman, size 12 in the figure. It must be installed on the
  machine, or the figure silently uses another font. Check with
  `"Times New Roman" %in% systemfonts::system_fonts()$family`.
- Greyscale: APA papers are often printed in black and white. Use
  `ggpattern` for fills that must differ in print, and
  `ggtext::element_markdown()` for italic *M* or *p* in axis titles.

```r
ggsave("figures/fig-1.png", plot, width = 16.5, height = 10, units = "cm",
       dpi = 300, device = ragg::agg_png, create.dir = TRUE)
```

### The same figure on another computer

Two things can change a figure without an error, also on CI.

**The program that draws it.** `ggsave()` uses ragg for a png, jpeg or tiff when it is installed, and
another one when it is not. renv records only the packages that it finds in the code, so ragg must be
named there:

| ragg is named in | renv records it |
|---|---|
| the script: `device = ragg::agg_png` or `library(ragg)` | yes |
| the settings at the top of the `.qmd`: `dev: "ragg_png"` | yes |
| only `_quarto.yml` | no: add `library(ragg)` to a chunk or script |
| nowhere, `ggsave("figure.png")` | no |

**The order of legends and panels.** Text is sorted when it becomes a factor, and the order depends on
the language setting of the computer: `A B a b` in one, `a A b B` in another. Give the order yourself:

```r
data$group <- factor(data$group, levels = c("control", "treatment"))
```

Or use the same sorting everywhere, at the top of the script:

```r
Sys.setlocale("LC_COLLATE", "C")   # capitals first: A B a b
```

Tried with renv 1.3.1 and ggplot2 4.0.5.

### Panels labelled A, B, C

```r
p <- patchwork::wrap_plots(p_a, p_b, p_c, ncol = 2) +
  patchwork::plot_annotation(tag_levels = "A") &
  ggplot2::theme(
    plot.tag = ggplot2::element_text(face = "bold"),
    plot.background = ggplot2::element_rect(fill = "white", colour = NA)
  )
```

`&` applies the theme to every panel; `+` would only change the last one.
The white background stops tags and panels from turning transparent in PNG.

### Panels that are compared: the same y axis

Readers compare the height of points and bars between panels, not the numbers
on each axis. With another axis per panel, a small effect looks as large as a
big one. So panels that are compared get the same y axis.

- **One plot with facets:** `facet_wrap()` does this by itself. Do not set
  `scales = "free_y"` or `"free"`.
- **Separate plots, combined afterwards:** each plot chooses its own axis. Give
  all of them the same limits, from the data of all panels together:

```r
top <- max(results$estimate)
plots <- lapply(split(results, results$prior), \(d) {
  ggplot2::ggplot(d, ggplot2::aes(n, estimate)) +
    ggplot2::geom_line() +
    ggplot2::coord_cartesian(ylim = c(0, top))
})
patchwork::wrap_plots(plots, nrow = 1, axes = "collect")
```

`axes = "collect"` only leaves out axes that are repeated. It does not make them
the same. For a parallel analysis per group, see
[Notebook style](#notebook-style-jupyter-quarto).

**One panel is much larger and flattens the others?** Keep this figure, and add
a second one without that panel, or zoomed in with `coord_cartesian(ylim = )`.
Say in the caption what is left out or cut off. `ylim()` is not a zoom: it
removes the values outside it.

Another axis per panel is fine when the panels have different units and are not
compared.

### Distribution with the observed value (permutation, bootstrap)

```r
ggplot2::ggplot(data.frame(stat = perm_stats), ggplot2::aes(stat)) +
  ggplot2::geom_histogram(bins = 30, fill = "grey70", colour = "black",
                          linewidth = 0.3) +
  ggplot2::geom_vline(xintercept = observed, linetype = "dashed") +
  ggplot2::labs(x = "Test statistic", y = "Count")
```

Use `after_stat(density)` on the y axis when a density curve is overlaid.
In the notebook style this is `ggplot(..., aes(stat)) + dmk::perm_layers(observed, p)`.

### Power curve in greyscale

```r
ggplot2::ggplot(res, ggplot2::aes(n, power, linetype = effect, shape = effect)) +
  ggplot2::geom_hline(yintercept = 0.8, colour = "grey50") +
  ggplot2::geom_line() +
  ggplot2::geom_point() +
  ggplot2::scale_y_continuous(limits = c(0, 1)) +
  ggplot2::labs(x = "Sample size per group", y = "Power")
```

Tell the lines apart by `linetype` and `shape`, not colour. Add the Monte
Carlo error in the note (see [simulation.md](simulation.md)).

### A large plots.R in layers

When one file holds many plots, order it from bottom to top, so a function
only uses things defined above it:

1. Look: palettes and theme.
2. Elements: small reusable pieces (a reference line, a label, a panel tag).
3. Plot types: general plots (histogram, scatter, bar).
4. Statistic-specific plots: power curve, permutation distribution.
5. Combining: panels, saving.

### Notebook style (Jupyter, Quarto)

dmk's plot layers (`?dmk::plot_elements`, `?dmk::plot_types`,
`?dmk::statistic_plots`, `?dmk::wrap_panels`) follow the five levels above.
Each `*_layers()` function returns a list of layers: the data and the mapping
stay in `ggplot()`, so the same layers work for any data frame.

Set up once, in the first cell:

```r
library(ggplot2)
dmk::set_theme_dmk(geoms = TRUE)   # theme, Okabe-Ito colours, geom defaults
options(repr.plot.width = 14, repr.plot.height = 6)   # Jupyter (IRkernel) size, inches
```

In Quarto use `fig-width` / `fig-height` instead of the `repr.plot` options.
The rest of a notebook's setup is in [jupyter.md](jupyter.md).

Parallel analysis for several groups, with one y axis for all panels:

```r
pa <- lapply(split(items, data$group), dmk::parallel_analysis, n_iter = 500)
dmk::scree_plot(pa, title = "Parallel analysis")
```

or by hand, to change a panel:

```r
scree <- lapply(pa, dmk::scree_data)
top <- max(sapply(scree, \(d) max(d$observed, d$random)))
plots <- lapply(names(scree), \(g) {
  ggplot(scree[[g]], aes(k)) +
    dmk::scree_layers(colour = my_colours[[g]], top = top) +
    labs(title = g, subtitle = sprintf("%d component(s)", pa[[g]]$ncomp))
})
dmk::wrap_panels(plots, nrow = 1, axes = "collect")
```

Estimates with labels at the right, divided by group:

```r
ggplot(fits, aes(est, term, xmin = lo, xmax = hi, label = label)) +
  dmk::estimate_layers(divider = dmk::group_dividers(fits$group))
```

What stays in the project's own `R/plots.R`: the study's colours (conditions,
groups) and the scales for them, plots of the study's own design (its
conditions, items or networks), and the layout of each figure. Build those
from dmk's levels 2–4 instead of copying them.

## Not this

- Your own `save_plot()` or `save_figure()`: `ggsave(create.dir = TRUE)`
  (ggplot2 >= 3.5.0) already creates the folder.
- Typing the hex codes: use `okabe_ito`, or `grDevices::palette.colors(palette =
  "Okabe-Ito")` in base R. `ggokabeito` gives ready-made scales if wanted.
- Hand-written diagnostic panels (residuals vs fitted, QQ, histogram) for a
  model: `performance::check_model()` draws them all. Use hand-written panels
  only when a paper needs a specific layout.
- Default grey `theme_gray()` in papers.
