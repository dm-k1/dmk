# ---
# repo: dm-k1/dmk
# file: standalone-dmk-power.R
# version: 0.6.0.9000
# last-updated: 2026-12-14
# license: https://opensource.org/license/mit
# imports: [cli, parallel, rlang, stats, utils]
# dependencies: [standalone-dmk-checks.R]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "dmk-power"),
# or download the file into a script folder and source() it.
#
# ## Changelog
#
# 2026-12-14:
# * First release: power_sim(), power_find_n(), boot_sig(), path_model(),
#   path_sim().
#
# nocov start

power_sim <- function(
  generate,
  analyse,
  n,
  n_sims = 1000,
  seed = NULL,
  cores = 1L
) {
  generate <- rlang::as_function(generate)
  analyse <- rlang::as_function(analyse)
  if (
    !is.numeric(n) || length(n) == 0 || anyNA(n) || any(n < 1 | n %% 1 != 0)
  ) {
    cli::cli_abort("{.arg n} must be one or more positive whole numbers.")
  }
  check_count(n_sims, "n_sims")
  check_count(cores, "cores")
  seed <- power_seed(seed)
  rows <- lapply(n, function(size) {
    power_sim_one(generate, analyse, size, n_sims, seed, cores)
  })
  do.call(rbind, rows)
}

power_find_n <- function(
  generate,
  analyse,
  target = 0.80,
  effect = "all",
  lower = 10,
  upper = 1000,
  by = 1,
  n_sims = 1000,
  seed = NULL,
  cores = 1L,
  checkpoint = NULL
) {
  generate <- rlang::as_function(generate)
  analyse <- rlang::as_function(analyse)
  if (
    !is.numeric(target) || length(target) != 1 || !(target > 0 && target < 1)
  ) {
    cli::cli_abort("{.arg target} must be a single number between 0 and 1.")
  }
  check_string(effect, "effect")
  check_count(lower, "lower")
  check_count(upper, "upper")
  check_count(by, "by")
  check_count(n_sims, "n_sims")
  check_count(cores, "cores")
  if (upper <= lower) {
    cli::cli_abort("{.arg upper} must be larger than {.arg lower}.")
  }
  if (!is.null(checkpoint)) {
    check_string(checkpoint, "checkpoint")
  }
  seed <- power_seed(seed)
  grid <- unique(c(seq(lower, upper, by = by), upper))
  tested <- power_read_checkpoint(checkpoint, n_sims, seed)

  power_at <- function(size) {
    rows <- tested[tested$n == size, , drop = FALSE]
    if (nrow(rows) == 0) {
      rows <- power_sim_one(generate, analyse, size, n_sims, seed, cores)
      rows$seed <- seed
      rows$n_sims_set <- n_sims
      tested <<- rbind(tested, rows)
      if (!is.null(checkpoint)) {
        utils::write.csv(tested, checkpoint, row.names = FALSE)
      }
    }
    if (!effect %in% rows$effect) {
      cli::cli_abort(
        "{.arg effect} must be one of {.val {unique(rows$effect)}}, not {.val {effect}}."
      )
    }
    power <- rows$power[rows$effect == effect]
    cli::cli_inform("n = {size}: power {format(round(power, 3), nsmall = 3)}")
    power
  }

  low <- 1L
  high <- length(grid)
  if (power_at(grid[high]) < target) {
    cli::cli_abort(c(
      "Power for {.val {effect}} is below {target} even at n = {grid[high]}.",
      i = "Raise {.arg upper}."
    ))
  }
  if (power_at(grid[low]) >= target) {
    high <- low
  }
  # Bisection: grid[low] is below target, grid[high] reaches it
  while (high - low > 1) {
    middle <- (low + high) %/% 2
    if (power_at(grid[middle]) >= target) {
      high <- middle
    } else {
      low <- middle
    }
  }
  tested <- tested[order(tested$n), , drop = FALSE]
  rownames(tested) <- NULL
  chosen <- tested[tested$n == grid[high] & tested$effect == effect, ]
  list(
    n = grid[high],
    power = chosen$power,
    mcse = chosen$mcse,
    tested = tested
  )
}

boot_sig <- function(data, statistic, n_boot = 2000, alpha = 0.05) {
  statistic <- rlang::as_function(statistic)
  check_count(n_boot, "n_boot")
  if (!is.numeric(alpha) || length(alpha) != 1 || !(alpha > 0 && alpha < 1)) {
    cli::cli_abort("{.arg alpha} must be a single number between 0 and 1.")
  }
  n <- NROW(data)
  draws <- matrix(sample.int(n, n * n_boot, replace = TRUE), nrow = n)
  estimates <- statistic(data, seq_len(n))
  boot <- vapply(
    seq_len(n_boot),
    function(b) statistic(data, draws[, b]),
    estimates
  )
  boot <- matrix(boot, nrow = length(estimates)) # one row per statistic
  lower <- apply(boot, 1, stats::quantile, probs = alpha / 2, na.rm = TRUE)
  upper <- apply(boot, 1, stats::quantile, probs = 1 - alpha / 2, na.rm = TRUE)
  stats::setNames(lower > 0 | upper < 0, names(estimates))
}

path_model <- function(paths, var = NULL, cor = NULL) {
  if (!is.list(paths) || !rlang::is_named(paths)) {
    cli::cli_abort("{.arg paths} must be a named list, one entry per outcome.")
  }
  for (outcome in names(paths)) {
    coefs <- paths[[outcome]]
    if (!is.numeric(coefs) || !rlang::is_named(coefs) || anyNA(coefs)) {
      cli::cli_abort(
        "{.arg paths${outcome}} must be a named numeric vector of coefficients."
      )
    }
  }
  endogenous <- names(paths)
  predictors <- unique(unlist(lapply(paths, names), use.names = FALSE))
  exogenous <- union(
    setdiff(predictors, endogenous),
    setdiff(names(var), endogenous)
  )
  vars <- c(exogenous, endogenous)
  for (j in seq_along(endogenous)) {
    known <- c(exogenous, endogenous[seq_len(j - 1)])
    late <- setdiff(names(paths[[j]]), known)
    if (length(late) > 0) {
      cli::cli_abort(c(
        "{.arg paths} must list outcomes in causal order.",
        x = "{.val {endogenous[j]}} is predicted by {.val {late}}, which comes later."
      ))
    }
  }

  target <- stats::setNames(rep(1, length(vars)), vars)
  if (!is.null(var)) {
    if (!is.numeric(var) || !rlang::is_named(var) || any(!(var > 0))) {
      cli::cli_abort("{.arg var} must be a named vector of positive variances.")
    }
    target[names(var)] <- var
  }
  pairs <- path_parse_cor(cor, vars)

  p <- length(vars)
  empty <- matrix(0, p, p, dimnames = list(vars, vars))
  slopes <- empty # slopes[outcome, predictor]
  for (outcome in endogenous) {
    slopes[outcome, names(paths[[outcome]])] <- paths[[outcome]]
  }
  # total[i, m]: effect of residual m on variable i
  total <- solve(diag(p) - slopes)
  dimnames(total) <- dimnames(empty)
  residual <- empty
  implied <- empty

  for (j in seq_len(p)) {
    v <- vars[j]
    earlier <- vars[seq_len(j - 1)]
    b <- slopes[v, earlier]
    mine <- pairs[pairs$second == v, , drop = FALSE]
    if (nrow(mine) > 0) {
      partners <- mine$first
      wanted <- mine$r * sqrt(target[v] * target[partners])
      from_paths <- implied[partners, earlier, drop = FALSE] %*% b
      residual[partners, v] <- residual[v, partners] <- solve(
        total[partners, partners, drop = FALSE],
        wanted - from_paths
      )
    }
    # covariance of each earlier variable with this residual
    with_residual <- total[earlier, , drop = FALSE] %*% residual[, v]
    explained <- drop(
      t(b) %*%
        implied[earlier, earlier, drop = FALSE] %*%
        b +
        2 * t(b) %*% with_residual
    )
    left <- target[[v]] - explained
    if (left <= 0) {
      cli::cli_abort(c(
        "The paths explain all of the variance of {.val {v}} or more.",
        i = "Use smaller coefficients or correlations."
      ))
    }
    residual[v, v] <- left
    implied[earlier, v] <- implied[v, earlier] <-
      implied[earlier, earlier, drop = FALSE] %*% b + with_residual
    implied[v, v] <- target[[v]]
  }
  if (inherits(try(chol(residual), silent = TRUE), "try-error")) {
    cli::cli_abort(
      "The correlations in {.arg cor} are impossible together with these paths."
    )
  }
  list(
    paths = paths,
    vars = vars,
    exogenous = exogenous,
    residual_cov = residual,
    cov = implied
  )
}

path_sim <- function(model, n, exogenous = list()) {
  if (!is.list(model) || is.null(model$residual_cov)) {
    cli::cli_abort("{.arg model} must come from {.fn path_model}.")
  }
  check_count(n, "n")
  if (length(exogenous) > 0 && !rlang::is_named(exogenous)) {
    cli::cli_abort("{.arg exogenous} must be a named list of functions.")
  }
  unknown <- setdiff(names(exogenous), model$exogenous)
  if (length(unknown) > 0) {
    cli::cli_abort(
      "{.val {unknown}} {?is/are} not exogenous in {.arg model}, so cannot get a generator."
    )
  }
  residual <- model$residual_cov
  for (name in names(exogenous)) {
    if (any(residual[name, setdiff(model$vars, name)] != 0)) {
      cli::cli_abort(
        "{.val {name}} has a generator, so it cannot also have a correlation in {.arg cor}."
      )
    }
  }
  p <- length(model$vars)
  draws <- matrix(stats::rnorm(n * p), nrow = n) %*% chol(residual)
  colnames(draws) <- model$vars
  for (name in names(exogenous)) {
    draws[, name] <- rlang::as_function(exogenous[[name]])(n)
  }
  for (outcome in names(model$paths)) {
    coefs <- model$paths[[outcome]]
    draws[, outcome] <- draws[, outcome] +
      draws[, names(coefs), drop = FALSE] %*% coefs
  }
  as.data.frame(draws)
}

# Helpers -------------------------------------------------------------------

power_seed <- function(seed) {
  if (is.null(seed)) {
    return(sample.int(.Machine$integer.max, 1))
  }
  check_count(seed, "seed")
  seed
}

# One RNG stream per simulation, so results do not depend on the number of
# cores, and simulation i uses the same stream at every n.
power_streams <- function(seed, n_sims) {
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
  old_kind <- RNGkind()
  on.exit({
    RNGkind(old_kind[1], old_kind[2], old_kind[3])
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv()) # nolint: object_name_linter.
    } else {
      rm(".Random.seed", envir = globalenv())
    }
  })
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(seed)
  streams <- vector("list", n_sims)
  streams[[1]] <- get(".Random.seed", envir = globalenv())
  for (i in seq_len(n_sims - 1)) {
    streams[[i + 1]] <- parallel::nextRNGStream(streams[[i]])
  }
  streams
}

power_sim_one <- function(generate, analyse, n, n_sims, seed, cores) {
  streams <- power_streams(seed, n_sims)
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv())
  old_kind <- RNGkind()
  on.exit({
    RNGkind(old_kind[1], old_kind[2], old_kind[3])
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv()) # nolint: object_name_linter.
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  })
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")

  one <- function(i) {
    old <- options(mc.cores = 1L) # no nested forking inside a worker
    on.exit(options(old))
    assign(".Random.seed", streams[[i]], envir = globalenv()) # nolint: object_name_linter.
    tryCatch(analyse(generate(n)), error = function(e) NULL)
  }
  # mclapply cannot fork on Windows
  if (cores > 1 && .Platform$OS.type != "windows") {
    results <- parallel::mclapply(seq_len(n_sims), one, mc.cores = cores)
  } else {
    results <- lapply(seq_len(n_sims), one)
  }

  failed <- vapply(results, is.null, NA)
  if (all(failed)) {
    cli::cli_abort(
      "{.arg generate} or {.arg analyse} failed in every simulation at n = {n}."
    )
  }
  if (any(failed)) {
    cli::cli_warn(
      "{sum(failed)} of {n_sims} simulations failed at n = {n} and were dropped."
    )
  }
  results <- results[!failed]
  effects <- names(results[[1]])
  valid <- vapply(
    results,
    function(r) is.logical(r) && identical(names(r), effects),
    NA
  )
  if (
    is.null(effects) || anyNA(effects) || !all(nzchar(effects)) || !all(valid)
  ) {
    cli::cli_abort(
      "{.arg analyse} must return a named logical vector with the same names every time."
    )
  }
  if ("all" %in% effects) {
    cli::cli_abort(
      "{.arg analyse} must not name an effect {.val all}; that name is for joint power."
    )
  }
  hits <- do.call(rbind, results)
  hits <- cbind(hits, all = apply(hits, 1, all))
  n_valid <- colSums(!is.na(hits))
  power <- colSums(hits, na.rm = TRUE) / n_valid
  data.frame(
    n = n,
    effect = colnames(hits),
    power = unname(power),
    mcse = unname(sqrt(power * (1 - power) / n_valid)),
    n_sims = unname(n_valid)
  )
}

power_read_checkpoint <- function(checkpoint, n_sims, seed) {
  empty <- data.frame(
    n = numeric(),
    effect = character(),
    power = numeric(),
    mcse = numeric(),
    n_sims = numeric(),
    seed = numeric(),
    n_sims_set = numeric()
  )
  if (is.null(checkpoint) || !file.exists(checkpoint)) {
    return(empty)
  }
  saved <- utils::read.csv(checkpoint, stringsAsFactors = FALSE)
  if (!all(names(empty) %in% names(saved))) {
    cli::cli_abort(
      "{.file {checkpoint}} is not a checkpoint from {.fn power_find_n}."
    )
  }
  if (any(saved$seed != seed | saved$n_sims_set != n_sims)) {
    cli::cli_abort(c(
      "{.file {checkpoint}} was made with another {.arg seed} or {.arg n_sims}.",
      i = "Use the same settings, or delete the file to start over."
    ))
  }
  saved
}

path_parse_cor <- function(cor, vars) {
  none <- data.frame(first = character(), second = character(), r = numeric())
  if (is.null(cor) || length(cor) == 0) {
    return(none)
  }
  if (!is.numeric(cor) || !rlang::is_named(cor) || any(!(abs(cor) < 1))) {
    cli::cli_abort(
      "{.arg cor} must be a named vector of correlations between -1 and 1, such as {.code c(\"m1 ~~ m2\" = 0.3)}."
    )
  }
  sides <- strsplit(gsub("\\s", "", names(cor)), "~~", fixed = TRUE)
  ok <- vapply(
    sides,
    function(s) length(s) == 2 && all(s %in% vars) && s[1] != s[2],
    NA
  )
  if (!all(ok)) {
    cli::cli_abort(
      "Names in {.arg cor} must look like {.code \"a ~~ b\"} with two different variables from the model."
    )
  }
  position <- lapply(sides, match, vars)
  # order each pair so `second` comes later in the causal order
  first <- vapply(position, function(i) vars[min(i)], "")
  second <- vapply(position, function(i) vars[max(i)], "")
  if (anyDuplicated(paste(first, second))) {
    cli::cli_abort("Each pair may appear only once in {.arg cor}.")
  }
  data.frame(first = first, second = second, r = unname(cor))
}

# nocov end
