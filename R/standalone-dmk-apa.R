# ---
# repo: dm-k1/dmk
# file: standalone-dmk-apa.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://opensource.org/license/mit
# imports: [cli, rlang]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "dmk-apa"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-29:
# * apa_test() stops when its values have different lengths, and gives `na` when
#   the degrees of freedom are missing.
# * No text for no values, and apa_df() accepts Inf.
#
# 2026-12-14:
# * First release: apa_number(), apa_p(), apa_ci(), apa_df(), apa_test().
#
# nocov start

apa_number <- function(
  x,
  digits = 2,
  leading_zero = TRUE,
  minus = "\u2212",
  big_mark = ",",
  na = ""
) {
  apa_check_numeric(x, "x")
  apa_check_digits(digits)
  # Adding 0 turns a rounded -0 into 0, so -0.001 prints as "0.00", not "-0.00"
  rounded <- round(x, digits) + 0
  out <- formatC(
    abs(rounded),
    format = "f",
    digits = digits,
    big.mark = big_mark
  )
  if (!leading_zero) {
    out <- sub("^0\\.", ".", out)
  }
  negative <- !is.na(rounded) & rounded < 0
  # paste0() rather than sub(): sub() mangles a non-ASCII replacement in a C
  # locale
  out[negative] <- paste0(minus, out[negative])
  out[is.na(x)] <- na
  out
}

apa_p <- function(p, digits = 3, with_sign = FALSE, na = "") {
  apa_check_numeric(p, "p")
  apa_check_digits(digits)
  if (any(p < 0 | p > 1, na.rm = TRUE)) {
    cli::cli_abort("{.arg p} must be between 0 and 1.")
  }
  smallest <- 10^-digits
  out <- apa_number(p, digits = digits, leading_zero = FALSE, na = na)
  if (with_sign) {
    out[!is.na(p)] <- paste("=", out[!is.na(p)])
  }
  low <- !is.na(p) & p < smallest
  high <- !is.na(p) & round(p, digits) >= 1
  out[low] <- paste("<", apa_number(smallest, digits, leading_zero = FALSE))
  out[high] <- paste(
    ">",
    apa_number(1 - smallest, digits, leading_zero = FALSE)
  )
  out
}

apa_ci <- function(
  lower,
  upper,
  digits = 2,
  leading_zero = TRUE,
  minus = "\u2212",
  na = ""
) {
  if (length(lower) != length(upper)) {
    cli::cli_abort("{.arg lower} and {.arg upper} must have the same length.")
  }
  out <- paste0(
    "[",
    apa_number(lower, digits, leading_zero, minus = minus),
    ", ",
    apa_number(upper, digits, leading_zero, minus = minus),
    "]",
    recycle0 = TRUE # no intervals, no text
  )
  out[is.na(lower) | is.na(upper)] <- na
  out
}

apa_df <- function(df, digits = 2, na = "") {
  apa_check_numeric(df, "df")
  whole <- is.finite(df) & abs(df - round(df)) < 1e-8
  out <- apa_number(df, digits = digits, big_mark = "", na = na)
  out[whole] <- apa_number(df[whole], digits = 0, big_mark = "")
  out
}

apa_test <- function(
  statistic = c("t", "F", "chi2", "r", "z"),
  value,
  p,
  df1 = NULL,
  df2 = NULL,
  digits = 2,
  p_digits = 3,
  markdown = TRUE,
  na = ""
) {
  statistic <- rlang::arg_match(statistic)
  needs_df1 <- statistic %in% c("t", "F", "chi2", "r")
  if (needs_df1 && is.null(df1)) {
    cli::cli_abort("A {.val {statistic}} test needs {.arg df1}.")
  }
  if (statistic == "F" && is.null(df2)) {
    cli::cli_abort("An {.val F} test needs {.arg df2}.")
  }
  # an argument that is not needed is NULL, with length 0
  sizes <- c(
    length(value),
    length(p),
    if (needs_df1) length(df1),
    if (statistic == "F") length(df2)
  )
  if (length(unique(sizes[sizes != 1])) > 1) {
    cli::cli_abort(
      "{.arg value}, {.arg p} and the degrees of freedom must have the same length, or length 1."
    )
  }
  italic <- if (markdown) function(s) paste0("*", s, "*") else identity
  label <- switch(
    statistic,
    chi2 = paste0(italic("\u03c7"), "\u00b2"),
    italic(statistic)
  )
  df_part <- switch(
    statistic,
    z = "",
    F = paste0("(", apa_df(df1), ", ", apa_df(df2), ")"),
    paste0("(", apa_df(df1), ")")
  )
  value_part <- apa_number(value, digits, leading_zero = statistic != "r")
  p_part <- apa_p(p, digits = p_digits, with_sign = TRUE)
  out <- paste0(
    label,
    df_part,
    " = ",
    value_part,
    ", ",
    italic("p"),
    " ",
    p_part,
    recycle0 = TRUE # no results, no text
  )
  missing <- is.na(value) | is.na(p)
  if (needs_df1) {
    missing <- missing | is.na(df1)
  }
  if (statistic == "F") {
    missing <- missing | is.na(df2)
  }
  out[missing] <- na
  out
}

apa_check_numeric <- function(x, arg, call = rlang::caller_env()) {
  if (!is.numeric(x) && !all(is.na(x))) {
    cli::cli_abort("{.arg {arg}} must be numeric.", call = call)
  }
}

apa_check_digits <- function(digits, call = rlang::caller_env()) {
  if (
    !is.numeric(digits) ||
      length(digits) != 1 ||
      !is.finite(digits) ||
      digits < 0 ||
      digits %% 1 != 0
  ) {
    cli::cli_abort(
      "{.arg digits} must be a single whole number, 0 or more.",
      call = call
    )
  }
}

# nocov end
