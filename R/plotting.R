# Code: R/standalone-theme.R (also copied into projects as a
# standalone file). Documentation only here.

#' Okabe-Ito colour palette
#'
#' Eight colours that stay distinguishable with the common forms of colour
#' blindness (Okabe & Ito, 2008), in the order used for groups: blue,
#' vermillion, bluish green, orange, sky blue, reddish purple, yellow and
#' grey. Black, the palette's first colour in the original, is left out
#' because it reads as a default rather than a group.
#'
#' @format A named character vector of eight hex colours.
#' @references Okabe, M., & Ito, K. (2008). *Color universal design (CUD):
#'   How to make figures and presentations that are friendly to colorblind
#'   people.* <https://jfly.uni-koeln.de/color/>
#' @family plotting
#' @name okabe_ito
#' @usage okabe_ito
#' @export
#' @examples
#' okabe_ito
#' okabe_ito[c("blue", "vermillion")]
NULL

#' A clean ggplot2 theme for papers
#'
#' [ggplot2::theme_classic()] with a larger base size, bold titles, grey
#' subtitles and facet labels that look like panel titles.
#'
#' @param base_size Base font size, in points.
#' @param base_family Base font family.
#' @param ... Further arguments passed to [ggplot2::theme_classic()].
#' @return A ggplot2 theme.
#' @family plotting
#' @name theme_dmk
#' @usage theme_dmk(base_size = 14, base_family = "", ...)
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' library(ggplot2)
#' ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
#'   geom_point() +
#'   labs(title = "Heavier cars use more fuel", subtitle = "mtcars") +
#'   scale_colour_manual(values = unname(okabe_ito)) +
#'   theme_dmk()
NULL

#' Use theme_dmk() and the Okabe-Ito colours for every plot
#'
#' Sets [theme_dmk()] as the default ggplot2 theme and [okabe_ito] as the
#' default discrete colour and fill palette, for the rest of the session.
#' Call it once at the top of a script or notebook. Loading dmk does not do
#' this by itself.
#'
#' @param base_size Base font size, in points.
#' @param base_family Base font family.
#' @param ... Further arguments passed to [ggplot2::theme_classic()].
#' @return The previous theme and options, invisibly, as a list with
#'   `theme` and `options`. Pass them to [ggplot2::theme_set()] and
#'   [options()] to undo the change.
#' @family plotting
#' @name set_theme_dmk
#' @usage set_theme_dmk(base_size = 14, base_family = "", ...)
#' @export
#' @examplesIf rlang::is_installed("ggplot2")
#' old <- set_theme_dmk()
#' library(ggplot2)
#' ggplot(mtcars, aes(wt, mpg, colour = factor(cyl))) +
#'   geom_point()
#'
#' # undo
#' ggplot2::theme_set(old$theme)
#' options(old$options)
NULL
