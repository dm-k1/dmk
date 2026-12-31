# ---
# repo: dm-k1/dmk
# file: standalone-dmk-checks.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://opensource.org/license/mit
# imports: [cli, rlang]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Argument checks used by the other dmk standalone files.
#
# ## Changelog
#
# 2026-12-29:
# * New check_between_0_and_1().
# * check_count() gives its own error for Inf.
#
# 2026-12-09:
# * First release: check_string(), check_count(), check_column().
#
# nocov start

check_string <- function(x, arg, call = rlang::caller_env()) {
  if (!rlang::is_string(x) || !nzchar(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be a single non-empty string.",
      call = call
    )
  }
}

check_count <- function(x, arg, call = rlang::caller_env()) {
  if (
    !is.numeric(x) || length(x) != 1 || !is.finite(x) || x < 1 || x %% 1 != 0
  ) {
    cli::cli_abort(
      "{.arg {arg}} must be a single positive whole number.",
      call = call
    )
  }
}

check_between_0_and_1 <- function(x, arg, call = rlang::caller_env()) {
  if (!is.numeric(x) || length(x) != 1 || !isTRUE(x > 0 && x < 1)) {
    cli::cli_abort(
      "{.arg {arg}} must be a single number between 0 and 1.",
      call = call
    )
  }
}

check_column <- function(data, column, arg, call = rlang::caller_env()) {
  check_string(column, arg, call = call)
  if (!column %in% names(data)) {
    cli::cli_abort(
      "Column {.val {column}} (from {.arg {arg}}) is not in {.arg data}.",
      call = call
    )
  }
}

# nocov end
