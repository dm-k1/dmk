# ---
# repo: dm-k1/dmk
# file: standalone-dmk-plot-layers.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://opensource.org/license/mit
# imports: [cli, ggplot2, rlang]
# dependencies: [standalone-dmk-theme.R]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with
# usethis::use_standalone("dm-k1/dmk", "dmk-plot-layers"), or download it with
# standalone-dmk-theme.R into a script folder and source() both, the theme
# first.
#
# Reusable ggplot2 layers, in levels: each level is built from the ones
# above it.
#   1. Elements: small pieces (reference lines, dividers, labels).
#   2. Plot types: layers for a kind of plot, for any data.
#   3. Statistic plots: a plot type with the details of one statistic.
#   4. Combining: plots side by side (needs patchwork).
# Each *_layers() function returns a list of layers: add it to ggplot(),
# which holds the data and the mapping. For the look these layers were
# made with, call set_theme_dmk(geoms = TRUE) first.
#
# ## Changelog
#
# 2026-12-29:
# * scale_fill_cor() gives values beyond `limit` the end colour. They were
#   white, as 0 is.
# * perm_layers() shows "p < 0.001" and not "p = 0.000".
# * scale_likert() keeps the bars at the first and the last point. ggplot2
#   dropped them.
# * scree_plot() says what is wrong when `pa` is not from parallel_analysis().
#
# 2026-12-14:
# * First release.
#
# nocov start

# ==== 1. Elements ====

ref_line <- function(xintercept, linetype = "solid", colour = "grey70") {
  ggplot2::geom_vline(
    xintercept = xintercept,
    linetype = linetype,
    colour = colour
  )
}

highlight_line <- function(
  xintercept,
  colour = okabe_ito[["vermillion"]],
  linetype = "solid"
) {
  ggplot2::geom_vline(
    xintercept = xintercept,
    colour = colour,
    linetype = linetype,
    linewidth = 1
  )
}

y_from_zero <- function(top = 0.05) {
  ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, top)))
}

# y positions between groups of rows, for a discrete y axis whose rows are
# `groups` (one per row, top to bottom).
group_dividers <- function(groups) {
  from_bottom <- rev(groups)
  which(utils::head(from_bottom, -1) != utils::tail(from_bottom, -1)) + 0.5
}

divider_lines <- function(at, colour = "grey80") {
  if (length(at) == 0) {
    return(NULL)
  }
  ggplot2::geom_hline(yintercept = at, colour = colour)
}

right_labels <- function(size = 3.5, colour = "grey30", ...) {
  ggplot2::geom_text(
    ggplot2::aes(x = Inf),
    hjust = 1,
    size = size,
    colour = colour,
    ...
  )
}

label_room <- function(room = 0.6, left = 0.05) {
  ggplot2::expansion(mult = c(left, room))
}

scale_fill_cor <- function(limit = 1, ...) {
  ggplot2::scale_fill_gradient2(
    low = "#762A83",
    mid = "white",
    high = "#1B7837",
    limits = c(-limit, limit),
    # beyond the limit: the end colour, because white means no correlation
    oob = function(x, range) pmin(pmax(x, range[1]), range[2]),
    na.value = "white",
    guide = "none",
    ...
  )
}

scale_likert <- function(aesthetics = c("x", "y"), points = 7, ...) {
  aesthetics <- rlang::arg_match(aesthetics)
  scale <- switch(
    aesthetics,
    x = ggplot2::scale_x_continuous,
    y = ggplot2::scale_y_continuous
  )
  # half a point extra on both sides: ggplot2 drops a bar that ends outside
  scale(limits = c(0.5, points + 0.5), breaks = seq_len(points), ...)
}

# ==== 2. Plot types ====

hist_layers <- function(...) {
  list(
    ggplot2::geom_histogram(...),
    y_from_zero(),
    ggplot2::labs(y = "Count")
  )
}

density_layers <- function(...) {
  list(
    ggplot2::geom_density(...),
    y_from_zero(),
    ggplot2::labs(y = "Density")
  )
}

heatmap_layers <- function(label_size = 3.5) {
  list(
    ggplot2::geom_tile(colour = "white"),
    ggplot2::geom_text(size = label_size),
    ggplot2::scale_x_discrete(guide = ggplot2::guide_axis(angle = 45)),
    ggplot2::scale_y_discrete(limits = rev),
    ggplot2::labs(x = NULL, y = NULL),
    ggplot2::theme(
      aspect.ratio = 1,
      axis.line = ggplot2::element_blank(),
      axis.ticks = ggplot2::element_blank()
    )
  )
}

line_point_layers <- function(mapping = NULL, ...) {
  list(
    ggplot2::geom_line(mapping, ...),
    ggplot2::geom_point(mapping, ...)
  )
}

dumbbell_layers <- function(from, to, y, line_colour = "grey60") {
  from_sym <- rlang::sym(from)
  to_sym <- rlang::sym(to)
  list(
    ggplot2::geom_segment(
      ggplot2::aes(x = !!from_sym, xend = !!to_sym, yend = !!rlang::sym(y)),
      colour = line_colour
    ),
    ggplot2::geom_point(ggplot2::aes(x = !!from_sym, colour = !!from)),
    ggplot2::geom_point(ggplot2::aes(x = !!to_sym, colour = !!to))
  )
}

dodge_rows <- function(width) {
  ggplot2::position_dodge(width = width, orientation = "y", reverse = TRUE)
}

dodged_point_layers <- function(width = 0.5, size = 3) {
  list(ggplot2::geom_point(size = size, position = dodge_rows(width)))
}

dodged_estimate_layers <- function(colours = NULL, width = 0.6) {
  list(
    ref_line(0),
    ggplot2::geom_pointrange(position = dodge_rows(width)),
    if (length(colours) > 0) {
      ggplot2::scale_colour_manual(values = colours, breaks = names(colours))
    },
    ggplot2::labs(y = NULL, colour = NULL)
  )
}

estimate_layers <- function(
  divider = NULL,
  room = 0.6,
  colour = okabe_ito[["blue"]]
) {
  list(
    ref_line(0),
    divider_lines(divider),
    ggplot2::geom_pointrange(colour = colour),
    right_labels(),
    ggplot2::scale_x_continuous(expand = label_room(room)),
    ggplot2::labs(y = NULL)
  )
}

share_bar_layers <- function() {
  list(
    ggplot2::geom_bar(
      ggplot2::aes(y = ggplot2::after_stat(!!rlang::sym("prop"))),
      position = ggplot2::position_dodge(preserve = "single")
    ),
    ggplot2::scale_y_continuous(
      labels = function(x) paste0(format(100 * x, trim = TRUE), "%"),
      expand = ggplot2::expansion(mult = c(0, 0.05))
    ),
    ggplot2::labs(y = "Share")
  )
}

# ==== 3. Statistic plots ====

cor_layers <- function(limit = 1, label_size = 3.5) {
  list(
    heatmap_layers(label_size),
    scale_fill_cor(limit)
  )
}

scree_layers <- function(colour = okabe_ito[["blue"]], top = NA) {
  random_label <- "Random data (cut-off)"
  list(
    ggplot2::geom_line(
      ggplot2::aes(y = !!rlang::sym("random"), linetype = !!random_label),
      colour = "grey50",
      linewidth = 0.5
    ),
    line_point_layers(
      ggplot2::aes(y = !!rlang::sym("observed")),
      colour = colour
    ),
    ggplot2::scale_y_continuous(limits = c(0, top)),
    # a break at every component
    ggplot2::scale_x_continuous(
      breaks = function(lim) seq_len(max(1, floor(lim[2])))
    ),
    ggplot2::scale_linetype_manual(
      values = rlang::set_names("dashed", random_label)
    ),
    ggplot2::labs(x = "Component", y = "Eigenvalue", linetype = NULL)
  )
}

scree_plot <- function(pa, colours = NULL, title = NULL) {
  is_result <- function(x) {
    is.list(x) && all(c("pc.values", "pc.simr.ci", "ncomp") %in% names(x))
  }
  if (is_result(pa)) {
    pa <- list(pa)
  }
  if (!is.list(pa) || length(pa) == 0 || !all(vapply(pa, is_result, NA))) {
    cli::cli_abort(
      "{.arg pa} must be the result of {.fn parallel_analysis}, or a list of them."
    )
  }
  # as scree_data() does, without depending on the GPL standalone
  data <- lapply(pa, function(x) {
    data.frame(
      k = seq_along(x$pc.values),
      observed = x$pc.values,
      random = x$pc.simr.ci
    )
  })
  top <- max(vapply(data, function(d) max(d$observed, d$random), 1))
  if (is.null(colours)) {
    colours <- rep_len(unname(okabe_ito), length(pa))
  }
  colours <- rep_len(colours, length(pa))
  plots <- lapply(seq_along(pa), function(i) {
    ggplot2::ggplot(data[[i]], ggplot2::aes(!!rlang::sym("k"))) +
      scree_layers(colour = colours[[i]], top = top) +
      ggplot2::labs(
        title = names(pa)[i],
        subtitle = sprintf("%d component(s)", pa[[i]]$ncomp)
      )
  })
  if (length(plots) == 1) {
    if (!is.null(title)) {
      plots[[1]] <- plots[[1]] + ggplot2::labs(title = title)
    }
    return(plots[[1]])
  }
  wrap_panels(plots, title = title, nrow = 1, axes = "collect")
}

perm_layers <- function(observed, p, bins = 40, fill = "grey80") {
  p_text <- if (isTRUE(p < 0.001)) "p < 0.001" else sprintf("p = %.3f", p)
  list(
    hist_layers(bins = bins, fill = fill, colour = "white"),
    highlight_line(observed),
    ggplot2::labs(
      subtitle = sprintf("observed = %.2f, %s", observed, p_text),
      x = NULL,
      y = "Permutations"
    )
  )
}

posterior_difference_layers <- function(
  interval,
  rope = NULL,
  colour = okabe_ito[["vermillion"]]
) {
  list(
    if (length(rope) == 2) {
      ggplot2::annotate(
        "rect",
        xmin = rope[1],
        xmax = rope[2],
        ymin = -Inf,
        ymax = Inf,
        fill = "grey90"
      )
    },
    density_layers(fill = "grey60", colour = "grey40"),
    ref_line(0),
    highlight_line(interval, colour = colour, linetype = "dashed")
  )
}

bayes_factor_layers <- function(room = 0.6, colour = okabe_ito[["blue"]]) {
  list(
    ref_line(1),
    ref_line(c(1 / 3, 3), linetype = "dashed"),
    ggplot2::geom_point(colour = colour, size = 3),
    right_labels(),
    ggplot2::scale_x_log10(
      breaks = c(1 / 30, 1 / 10, 1 / 3, 1, 3, 10, 30),
      labels = c("1/30", "1/10", "1/3", "1", "3", "10", "30"),
      expand = label_room(room)
    ),
    ggplot2::labs(y = NULL)
  )
}

# ==== 4. Combining ====

wrap_panels <- function(
  plots,
  title = NULL,
  axes = "keep",
  guides = "collect",
  ...
) {
  rlang::check_installed("patchwork", "to use `wrap_panels()`.")
  patchwork::wrap_plots(plots, ...) +
    patchwork::plot_layout(guides = guides, axes = axes) +
    patchwork::plot_annotation(title = title) &
    ggplot2::theme(legend.position = "top")
}

# nocov end
