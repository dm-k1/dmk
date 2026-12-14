# Code: R/standalone-cache.R (also copied into projects as a
# standalone file). Documentation only here.

#' Cache the result of a slow step
#'
#' @description
#' `cached()` runs a block of code once and saves its value to
#' `<dir>/<name>.rds`. Later calls read the value from that file instead of
#' running the code again, until something the code depends on changes. A
#' fresh R session, or a notebook cell where only the plot changed, then
#' does not rerun the analysis.
#'
#' As in the targets package, the dependencies are found by reading the
#' code (with codetools). The saved value is reused only while all of
#' these are unchanged:
#'
#' * the code itself (comments and layout are ignored);
#' * the values of the variables it uses;
#' * the code of the functions it calls, and of the functions those call,
#'   also functions named by a string (as in `do.call("f")`);
#' * the S3 methods of those functions (functions named `generic.class`,
#'   such as `summary.myclass`) and their S4 methods (from
#'   [methods::setMethod()]);
#' * the versions of the packages whose functions it uses, and for a
#'   package installed from GitHub its commit;
#' * the random number generator kind, the `mc.cores` option and the R
#'   version (major and minor: a patch update such as 4.6.1 to 4.6.2 keeps
#'   the saved values);
#' * the random number state, if the code does not call [set.seed()];
#' * `extra`: anything else, such as [tools::md5sum()] of an input file.
#'
#' When the value is computed again, a message names the parts that
#' changed.
#'
#' @details
#' * The printed output, messages and warnings of the code are saved with
#'   the value and shown again when it is loaded: first the output, then
#'   the messages and warnings, not interleaved.
#' * Variables assigned inside the braces stay there, and plots drawn
#'   inside them are not saved.
#' * Set the seed inside the braces. The random number state after the code
#'   is saved and restored on loading, so later code gets the same random
#'   numbers either way.
#' * Give each step its own `name`: two steps with one name keep replacing
#'   each other's file.
#' * Names used as column names (non-standard evaluation, as in [subset()])
#'   count as variables if a variable with that name exists. Leave them out
#'   with `skip`.
#' * Environments, such as R6 and reference class objects, count by their
#'   content: changing a field reruns the step.
#' * Options other than `mc.cores` (such as `digits` or `contrasts`) are
#'   not followed. Pass the ones the result depends on in `extra`, as in
#'   `extra = options("contrasts")`. The same goes for files the code
#'   reads, environment variables and the working folder.
#' * S3 methods only registered with [registerS3method()], and not
#'   defined as `generic.class` in the calling environment or the global
#'   environment, are not followed.
#' * The cache folder can hold row-level data: keep it out of version
#'   control and shared folders.
#'
#' The idea combines depcache (hashing code with its dependencies), xfun's
#' `cache_rds()` (named files, `rerun`) and targets (following functions).
#'
#' @param name Name of the step, used as the file name. Must be unique
#'   within `dir`.
#' @param expr Code to run, usually a block in braces.
#' @param rerun If `TRUE`, run the code even if a saved value is up to date.
#'   Deleting the file has the same effect.
#' @param skip Names in the code that are not dependencies, such as column
#'   names used with non-standard evaluation.
#' @param extra Any other value the result depends on. The step reruns when
#'   it changes.
#' @param dir Folder for the cache files. Defaults to the `dmk.cache_dir`
#'   option, or `"cache"`.
#' @return The value of `expr`, computed or loaded.
#' @family caching
#' @seealso [cached_info()] to see when and with which R and packages a
#'   saved value was computed.
#' @name cached
#' @usage
#' cached(
#'   name,
#'   expr,
#'   rerun = FALSE,
#'   skip = NULL,
#'   extra = NULL,
#'   dir = getOption("dmk.cache_dir", "cache")
#' )
#' @export
#' @examples
#' dir <- file.path(tempdir(), "dmk-cache-example")
#' slow_mean <- function(x) {
#'   Sys.sleep(1)
#'   mean(x)
#' }
#' x <- 1:10
#'
#' # computed and saved
#' cached("mean_x", slow_mean(x), dir = dir)
#' # loaded from the file
#' cached("mean_x", slow_mean(x), dir = dir)
#' # x changed: computed again
#' x <- 1:20
#' cached("mean_x", slow_mean(x), dir = dir)
#'
#' unlink(dir, recursive = TRUE)
NULL

#' What a cache file was computed with
#'
#' @description
#' `cached_info()` reads a file saved by [cached()] without running
#' anything: when the value was computed, how long that took, which parts
#' its key holds, and the session it was computed in ([sessionInfo()]: R
#' version, platform, BLAS and LAPACK, and the versions of the loaded
#' packages). Use it to see which setup produced a saved result, for
#' example when a number differs between two runs of an analysis.
#'
#' The session is a record only: it is not part of the key, so updating a
#' package the code does not use does not rerun the step.
#'
#' @param name Name of the step, as given to [cached()].
#' @param dir Folder for the cache files. Defaults to the `dmk.cache_dir`
#'   option, or `"cache"`.
#' @return A list with `name`, `file`, `computed` (the start time),
#'   `duration`, `parts` (the names of the parts of the key) and `session`
#'   (a `sessionInfo` object; `NULL` for files saved before dmk kept it).
#' @family caching
#' @name cached_info
#' @usage
#' cached_info(name, dir = getOption("dmk.cache_dir", "cache"))
#' @export
#' @examples
#' dir <- file.path(tempdir(), "dmk-cache-info-example")
#' x <- 1:10
#' cached("mean_x", mean(x), dir = dir)
#' info <- cached_info("mean_x", dir = dir)
#' info$computed
#' info$parts
#' info$session
#'
#' unlink(dir, recursive = TRUE)
NULL
