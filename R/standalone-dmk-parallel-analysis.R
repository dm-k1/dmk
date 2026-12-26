# ---
# repo: dm-k1/dmk
# file: standalone-dmk-parallel-analysis.R
# version: 0.6.0.9000
# last-updated: 2026-12-14
# license: https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# imports: [cli, parallel, rlang]
# dependencies: [standalone-dmk-checks.R]
# ---
#
# Adapted from psych::fa.parallel (psych 2.6.5), Copyright (c) William Revelle.
# Changes Copyright (c) 2026 D.M. Kloppenburg.
# GPL (>= 2): keep these notices in copies, and copies stay under the GPL
# (https://www.gnu.org/licenses/old-licenses/gpl-2.0.html, or any later version).
#
# Copy into a project with
# usethis::use_standalone("dm-k1/dmk", "dmk-parallel-analysis"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-14:
# * scree_data(): the result as a data frame for a scree plot.
#
# 2026-12-09:
# * First release: parallel_analysis().
#
# nocov start

parallel_analysis <- function(
  x,
  cor = stats::cor,
  n_iter = 20,
  quant = 0.95,
  max_tries = 100
) {
  if (!is.data.frame(x) && !is.matrix(x)) {
    cli::cli_abort("{.arg x} must be a data frame or a matrix.")
  }
  if (nrow(x) < 2 || ncol(x) < 2) {
    cli::cli_abort("{.arg x} must have at least two rows and two columns.")
  }
  cor <- rlang::as_function(cor)
  check_count(n_iter, "n_iter")
  if (
    !is.numeric(quant) ||
      length(quant) != 1 ||
      is.na(quant) ||
      quant <= 0 ||
      quant >= 1
  ) {
    cli::cli_abort("{.arg quant} must be a number between 0 and 1.")
  }
  check_count(max_tries, "max_tries")

  eigenvalues <- function(data) {
    r <- cor(data)
    if (
      !is.matrix(r) || !is.numeric(r) || !identical(dim(r), rep(ncol(x), 2))
    ) {
      cli::cli_abort(
        "{.arg cor} must return a {ncol(x)} by {ncol(x)} numeric matrix."
      )
    }
    if (anyNA(r)) {
      return(NULL)
    }
    eigen(r, symmetric = TRUE, only.values = TRUE)$values
  }

  # Observed eigenvalues (fa.parallel's valuesx)
  observed <- eigenvalues(x)
  if (is.null(observed)) {
    cli::cli_abort("{.arg cor} returned missing values for {.arg x}.")
  }

  # One resampled data set, as in fa.parallel with sim = FALSE: each column
  # drawn with replacement on its own, so the columns are unrelated but keep
  # their own distribution. Drawn again while the correlations have missing
  # values (fa.parallel's `while (bad)` loop, here at most `max_tries` times).
  n <- nrow(x)
  resampled_eigenvalues <- function(i) {
    # Each worker uses one core: functions such as psych::polychoric
    # would otherwise fork again (cores x cores processes)
    old <- options(mc.cores = 1L)
    on.exit(options(old))
    for (try in seq_len(max_tries)) {
      data <- x
      for (j in seq_len(ncol(x))) {
        data[, j] <- x[sample.int(n, n, replace = TRUE), j]
      }
      values <- eigenvalues(data)
      if (!is.null(values)) {
        return(values)
      }
    }
    cli::cli_abort(
      "{.arg cor} returned missing values on {max_tries} resampled data sets in a row."
    )
  }

  # mclapply cannot fork on Windows
  cores <- if (.Platform$OS.type == "windows") 1L else getOption("mc.cores", 1L)
  resampled <- parallel::mclapply(
    seq_len(n_iter),
    function(i) tryCatch(resampled_eigenvalues(i), error = function(e) e),
    mc.cores = cores
  )
  failed <- vapply(resampled, inherits, NA, "error")
  if (any(failed)) {
    cli::cli_abort(
      "Resampling failed on {sum(failed)} of {n_iter} iterations.",
      parent = resampled[[which(failed)[1]]]
    )
  }
  resampled <- do.call(rbind, resampled)

  # The cut-off per component is the `quant` quantile of the resampled
  # eigenvalues (fa.parallel's values.ci); components are counted up to the
  # first observed eigenvalue that does not beat its cut-off (pc.test)
  cutoff <- unname(apply(resampled, 2, stats::quantile, probs = quant))
  ncomp <- which(!(observed > cutoff))[1] - 1
  if (is.na(ncomp)) {
    ncomp <- length(observed)
  }
  list(
    pc.values = observed,
    pc.simr = colMeans(resampled),
    pc.simr.ci = cutoff,
    ncomp = ncomp
  )
}

scree_data <- function(pa) {
  if (!is.list(pa) || !all(c("pc.values", "pc.simr.ci") %in% names(pa))) {
    cli::cli_abort(
      "{.arg pa} must be the result of {.fn parallel_analysis}."
    )
  }
  data.frame(
    k = seq_along(pa$pc.values),
    observed = pa$pc.values,
    random = pa$pc.simr.ci
  )
}

# nocov end
