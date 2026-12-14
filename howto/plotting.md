# Plotting

## Install

```r
pak::pak(c("ggplot2", "dm-k1/dmk"))   # dmk also from https://dm-k1.r-universe.dev
```

## Set up

```r
dmk::set_theme_dmk()   # theme_dmk() as the default for this session
```

A project that should not depend on dmk copies the theme instead:
`usethis::use_standalone("dm-k1/dmk", "theme")`.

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

## Not this

- Own `save_plot()` / `save_figure()` helpers: `ggsave(create.dir = TRUE)`
  (ggplot2 >= 3.5.0) already creates the folder.
- Typing the hex codes: use `okabe_ito`, or `grDevices::palette.colors(palette =
  "Okabe-Ito")` in base R. `ggokabeito` gives ready-made scales if wanted.
- Default grey `theme_gray()` in papers.
