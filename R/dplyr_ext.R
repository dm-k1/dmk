#' Count rows per group and add each group's share
#'
#' @param data A data frame.
#' @param ... Columns to group by.
#' @return `data` counted by group, with `n` and `share` columns
#'   (a tibble if `data` is a tibble, otherwise a data frame).
#' @family dplyr extensions
#' @importFrom rlang .data
#' @export
#' @examplesIf rlang::is_installed("dplyr")
#' count_share(mtcars, cyl)
count_share <- function(data, ...) {
  rlang::check_installed("dplyr")
  data |>
    dplyr::count(...) |>
    dplyr::mutate(share = .data$n / sum(.data$n))
}
