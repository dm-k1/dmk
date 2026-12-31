# ---
# repo: dm-k1/dmk
# file: standalone-dmk-strings.R
# version: 0.8.0.9000
# last-updated: 2026-12-09
# license: https://opensource.org/license/mit
# imports: rlang
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# ## Changelog
#
# 2026-12-09:
# * First release: str_squish_base().
#
# nocov start

#' Trim and collapse whitespace
#'
#' @param x A character vector.
#' @noRd
str_squish_base <- function(x) {
  gsub("\\s+", " ", trimws(x))
}

# nocov end
