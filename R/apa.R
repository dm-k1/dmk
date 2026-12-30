# Code: R/standalone-dmk-apa.R (also copied into projects as a
# standalone file). Documentation only here.

#' Format numbers in APA style
#'
#' Rounds and formats numbers for text and tables: a fixed number of
#' decimals, a true minus sign, commas in thousands, and optionally no
#' leading zero (APA drops it for values that cannot exceed 1, such as
#' correlations and proportions). Values that round to zero print without a
#' sign.
#'
#' @param x A numeric vector.
#' @param digits Number of decimals.
#' @param leading_zero Keep the zero before the decimal point? Use `FALSE` for
#'   values that cannot exceed 1.
#' @param minus The minus sign. The default is the true minus sign (U+2212),
#'   as APA asks for; use `"-"` for plain ASCII output.
#' @param big_mark Thousands separator.
#' @param na String for missing values.
#' @return A character vector as long as `x`.
#' @family reporting
#' @name apa_number
#' @usage apa_number(x, digits = 2, leading_zero = TRUE, minus = "\\u2212",
#'   big_mark = ",", na = "")
#' @export
#' @examples
#' apa_number(c(-0.456, 1234.5, NA))
#' apa_number(c(-0.456, 0.3), leading_zero = FALSE, minus = "-")
NULL

#' Format p-values in APA style
#'
#' Three decimals without the leading zero, `"< .001"` below .001 and
#' `"> .999"` when the value would round to 1.
#'
#' @param p A numeric vector of p-values between 0 and 1.
#' @param digits Number of decimals. The cut-offs follow: with `digits = 2`,
#'   small values print as `"< .01"`.
#' @param with_sign Put `"= "` before exact values, so the result can follow
#'   "p" directly: `"= .034"`, `"< .001"`.
#' @param na String for missing values.
#' @return A character vector as long as `p`.
#' @seealso [scales::label_pvalue()] and [format.pval()] keep the leading zero,
#'   so they are not APA style.
#' @family reporting
#' @name apa_p
#' @usage apa_p(p, digits = 3, with_sign = FALSE, na = "")
#' @export
#' @examples
#' apa_p(c(0.0004, 0.034, 0.5, 0.9996))
#' paste("p", apa_p(0.034, with_sign = TRUE))
NULL

#' Format confidence intervals in APA style
#'
#' Formats lower and upper bounds as `"[0.12, 0.34]"`.
#'
#' @param lower,upper Numeric vectors of the same length.
#' @param digits Number of decimals.
#' @param leading_zero Keep the zero before the decimal point? Use `FALSE` for
#'   bounds that cannot exceed 1, such as for a correlation.
#' @param minus The minus sign, as in [apa_number()].
#' @param na String for intervals with a missing bound.
#' @return A character vector; `na` where either bound is missing.
#' @family reporting
#' @name apa_ci
#' @usage apa_ci(lower, upper, digits = 2, leading_zero = TRUE,
#'   minus = "\\u2212", na = "")
#' @export
#' @examples
#' apa_ci(c(-0.54, 0.10), c(-0.11, 0.32))
#' paste("95% CI", apa_ci(0.12, 0.34))
NULL

#' Format degrees of freedom in APA style
#'
#' Whole numbers print without decimals; fractional degrees of freedom (such
#' as from a Welch test) print with `digits` decimals.
#'
#' @param df A numeric vector of degrees of freedom.
#' @param digits Number of decimals for fractional values.
#' @param na String for missing values.
#' @return A character vector as long as `df`.
#' @family reporting
#' @name apa_df
#' @usage apa_df(df, digits = 2, na = "")
#' @export
#' @examples
#' apa_df(c(58, 57.34))
NULL

#' Format a test result in APA style
#'
#' Builds the text for a test result, such as `*t*(58) = 2.31, *p* = .025`,
#' with italics in markdown. Vectorised over `value`, `p` and the degrees of
#' freedom, which have the same length or length 1.
#'
#' @param statistic The test statistic: `"t"`, `"F"`, `"chi2"`, `"r"` or `"z"`.
#'   A correlation (`"r"`) prints without the leading zero.
#' @param value The value of the statistic.
#' @param p The p-value.
#' @param df1 Degrees of freedom; needed for every statistic but `"z"`.
#' @param df2 Second (denominator) degrees of freedom; needed for `"F"`.
#' @param digits Decimals for the statistic.
#' @param p_digits Decimals for the p-value, as in [apa_p()].
#' @param markdown Put the symbols in markdown italics (`*t*`)?
#' @param na String for results where `value`, `p` or the degrees of freedom are
#'   missing.
#' @return A character vector.
#' @family reporting
#' @name apa_test
#' @usage apa_test(statistic = c("t", "F", "chi2", "r", "z"), value, p,
#'   df1 = NULL, df2 = NULL, digits = 2, p_digits = 3, markdown = TRUE,
#'   na = "")
#' @export
#' @examples
#' apa_test("t", 2.314, 0.025, df1 = 58)
#' apa_test("F", 5.97, 0.0002, df1 = 4, df2 = 124)
#' apa_test("chi2", 555, 0.00001, df1 = 45, markdown = FALSE)
#' apa_test("r", -0.234, 0.03, df1 = 98)
#'
#' # From a fitted test
#' res <- t.test(extra ~ group, data = sleep)
#' apa_test("t", res$statistic, res$p.value, df1 = res$parameter)
NULL
