# ---
# repo: dm-k1/dmk
# file: standalone-dmk-theme.R
# version: 0.8.0.9000
# last-updated: 2026-12-14
# license: https://opensource.org/license/mit
# imports: [ggplot2, rlang]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "dmk-theme"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-14:
# * set_theme_dmk(geoms = TRUE) also sets geom defaults (point, line, bar,
#   density, tile), and returns the old ones for undo.
#
# 2026-12-09:
# * First release: okabe_ito, theme_dmk(), set_theme_dmk().
#
# nocov start

okabe_ito <- c(
  blue = "#0072B2",
  vermillion = "#D55E00",
  bluish_green = "#009E73",
  orange = "#E69F00",
  sky_blue = "#56B4E9",
  reddish_purple = "#CC79A7",
  yellow = "#F0E442",
  grey = "#999999"
)

theme_dmk <- function(base_size = 14, base_family = "", ...) {
  rlang::check_installed("ggplot2", "to use `theme_dmk()`.")
  ggplot2::theme_classic(
    base_size = base_size,
    base_family = base_family,
    ...
  ) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold"),
      plot.subtitle = ggplot2::element_text(colour = "grey30"),
      strip.background = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(
        face = "bold",
        size = ggplot2::rel(1.1)
      )
    )
}

set_theme_dmk <- function(
  base_size = 14,
  base_family = "",
  geoms = FALSE,
  ...
) {
  rlang::check_installed("ggplot2", "to use `set_theme_dmk()`.")
  colours <- unname(okabe_ito)
  old_options <- options(
    ggplot2.discrete.colour = colours,
    ggplot2.discrete.fill = colours
  )
  old_theme <- ggplot2::theme_set(theme_dmk(base_size, base_family, ...))
  old_geoms <- NULL
  if (isTRUE(geoms)) {
    defaults <- list(
      point = list(colour = okabe_ito[["blue"]], size = 2.5),
      line = list(linewidth = 1),
      bar = list(fill = okabe_ito[["blue"]], colour = "white"),
      density = list(alpha = 0.3),
      tile = list(colour = "white")
    )
    old_geoms <- Map(ggplot2::update_geom_defaults, names(defaults), defaults)
  }
  invisible(list(theme = old_theme, options = old_options, geoms = old_geoms))
}

# nocov end
