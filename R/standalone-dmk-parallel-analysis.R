# ---
# repo: dm-k1/dmk
# file: standalone-dmk-parallel-analysis.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# imports: [cli, parallel, rlang]
# dependencies: [standalone-dmk-checks.R]
# ---
#
# Adapted from psych::fa.parallel (psych 2.6.5), Copyright (c) William Revelle.
# Changes Copyright (c) 2026 D.M. Kloppenburg.
#
# Only the part of fa.parallel for fa = "pc" and sim = FALSE, written again in
# the style of dmk. The names in the result are those of psych, and the comments
# say which step of fa.parallel the code follows. What is different:
# * `cor` is a function, not the name of a kind of correlation.
# * It stops after `max_tries` resamples with missing correlations, and when a
#   worker is lost. fa.parallel goes on trying.
# * All resamples are drawn before the workers start, so the result does not
#   depend on the number of cores. Those with missing correlations are drawn
#   again after that, together.
# * It also returns the cut-off per component, pc.simr.ci.
# * `ncomp` is the number of components when all are above their cut-off, not
#   NA.
# * It draws no plot: see scree_data().
#
# GPL (>= 2): keep these notices in copies, and copies stay under the GPL
# (https://www.gnu.org/licenses/old-licenses/gpl-2.0.html, or any later
# version).
#
# Copy into a project with
# usethis::use_standalone("dm-k1/dmk", "dmk-parallel-analysis"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-29:
# * parallel_analysis() has `cores`, as the other functions that run in
#   parallel.
# * It stops when a worker is lost. Before, that resample was left out silently.
# * It gives the same for the same seed on any number of cores.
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
  max_tries = 100,
  cores = getOption("mc.cores", 1L)
) {
  if (!is.data.frame(x) && !is.matrix(x)) {
    cli::cli_abort("{.arg x} must be a data frame or a matrix.")
  }
  if (nrow(x) < 2 || ncol(x) < 2) {
    cli::cli_abort("{.arg x} must have at least two rows and two columns.")
  }
  cor <- rlang::as_function(cor)
  check_count(n_iter, "n_iter")
  check_between_0_and_1(quant, "quant")
  check_count(max_tries, "max_tries")
  check_count(cores, "cores")

  # Observed eigenvalues (fa.parallel's valuesx)
  observed <- pa_calculate_eigenvalues(x, cor)
  if (is.null(observed)) {
    cli::cli_abort("{.arg cor} returned missing values for {.arg x}.")
  }

  resampled <- pa_resample_eigenvalues(x, cor, n_iter, max_tries, cores)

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

# The eigenvalues of the correlations, NULL if a correlation is missing
pa_calculate_eigenvalues <- function(data, cor, call = rlang::caller_env()) {
  r <- cor(data)
  p <- ncol(data)
  if (!is.matrix(r) || !is.numeric(r) || !identical(dim(r), c(p, p))) {
    cli::cli_abort(
      "{.arg cor} must return a {p} by {p} numeric matrix.",
      call = call
    )
  }
  if (anyNA(r)) {
    return(NULL)
  }
  eigen(r, symmetric = TRUE, only.values = TRUE)$values
}

# The same for `n_iter` resampled data sets, a row for each. A set is drawn
# again while its correlations have missing values (fa.parallel's `while (bad)`
# loop, here at most `max_tries` times).
pa_resample_eigenvalues <- function(
  x,
  cor,
  n_iter,
  max_tries,
  cores,
  call = rlang::caller_env()
) {
  one_resample <- function(rows) {
    # Each worker uses one core: functions such as psych::polychoric
    # would otherwise fork again (cores x cores processes)
    old <- options(mc.cores = 1L)
    on.exit(options(old))
    for (j in seq_len(ncol(x))) {
      x[, j] <- x[rows[, j], j]
    }
    tryCatch(
      # a list, so that missing correlations are not taken for a lost worker
      list(values = pa_calculate_eigenvalues(x, cor, call)),
      error = function(e) e
    )
  }

  eigenvalues <- vector("list", n_iter)
  for (attempt in seq_len(max_tries)) {
    to_do <- which(vapply(eigenvalues, is.null, NA))
    # Drawn here and not in the workers, so the result does not depend on
    # `cores`
    draws <- lapply(to_do, function(i) pa_draw_rows(nrow(x), ncol(x)))
    results <- parallel::mclapply(
      draws,
      one_resample,
      # mclapply cannot fork on Windows
      mc.cores = if (.Platform$OS.type == "windows") 1L else cores
    )
    # NULL when R itself was stopped in a worker, such as without memory
    failed <- vapply(results, function(r) is.null(r) || is.null(names(r)), NA) |
      vapply(results, inherits, NA, "error")
    if (any(failed)) {
      first <- results[[which(failed)[1]]]
      cli::cli_abort(
        "Resampling failed on {sum(failed)} of {n_iter} iterations.",
        parent = if (inherits(first, "error")) first,
        call = call
      )
    }
    eigenvalues[to_do] <- lapply(results, function(r) r$values)
    if (!any(vapply(eigenvalues, is.null, NA))) {
      return(do.call(rbind, eigenvalues))
    }
  }
  cli::cli_abort(
    "{.arg cor} returned missing values on {max_tries} resampled data sets in a row.",
    call = call
  )
}

# The rows for one resampled data set, as in fa.parallel with sim = FALSE: each
# column drawn with replacement on its own, so the columns are unrelated but
# keep their own distribution
pa_draw_rows <- function(n, p) {
  vapply(seq_len(p), function(j) sample.int(n, n, replace = TRUE), integer(n))
}

# nocov end
