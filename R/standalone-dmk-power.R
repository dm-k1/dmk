# ---
# repo: dm-k1/dmk
# file: standalone-dmk-power.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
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
# 2026-12-29:
# * Joint power counts only simulations where every effect has a result. Before,
#   it was too low when an effect was sometimes missing.
# * power_sim() warns when an effect is missing in some simulations.
# * path_model() stops at a name in `var` that is not in `paths`. Before, it
#   added a variable, and the misspelled one kept variance 1.
# * path_sim() stops when your own generator has another variance than the
#   model, or gives another number of values than `n`. Before, the effects were
#   wrong.
# * power_sim() and power_find_n() use the option mc.cores by default, not 1
#   core.
# * Needs the new standalone-dmk-checks.R.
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
  cores = getOption("mc.cores", 1L)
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
  call <- rlang::current_env() # errors name power_sim(), not a helper
  rows <- lapply(n, function(size) {
    power_sim_one(generate, analyse, size, n_sims, seed, cores, call)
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
  cores = getOption("mc.cores", 1L),
  checkpoint = NULL
) {
  generate <- rlang::as_function(generate)
  analyse <- rlang::as_function(analyse)
  check_between_0_and_1(target, "target")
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
  if (nrow(tested) > 0) {
    power_check_effect(tested, effect)
    cli::cli_inform(
      "Continuing with {length(unique(tested$n))} sample size{?s} from {.file {checkpoint}}."
    )
  }

  call <- rlang::current_env()
  repeat {
    step <- power_next_step(grid, tested[tested$effect == effect, ], target)
    if (step$done) {
      break
    }
    rows <- power_sim_one(
      generate,
      analyse,
      step$n,
      n_sims,
      seed,
      cores,
      call
    )
    tested <- rbind(tested, cbind(rows, seed = seed, n_sims_set = n_sims))
    if (!is.null(checkpoint)) {
      utils::write.csv(tested, checkpoint, row.names = FALSE)
    }
    power_check_effect(tested, effect)
    power <- rows$power[rows$effect == effect] # nolint: object_usage_linter. Used in the message.
    cli::cli_inform("n = {step$n}: power {format(round(power, 3), nsmall = 3)}")
  }
  if (is.na(step$n)) {
    cli::cli_abort(c(
      "Power for {.val {effect}} is below {target} even at n = {upper}.",
      i = "Raise {.arg upper}."
    ))
  }

  tested <- tested[order(tested$n), , drop = FALSE]
  rownames(tested) <- NULL
  chosen <- tested[tested$n == step$n & tested$effect == effect, ]
  list(
    n = step$n,
    power = chosen$power,
    mcse = chosen$mcse,
    tested = tested
  )
}

boot_sig <- function(data, statistic, n_boot = 2000, alpha = 0.05) {
  statistic <- rlang::as_function(statistic)
  check_count(n_boot, "n_boot")
  check_between_0_and_1(alpha, "alpha")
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
  path_check_paths(paths)
  endogenous <- names(paths)
  predictors <- unique(unlist(lapply(paths, names), use.names = FALSE))
  exogenous <- setdiff(predictors, endogenous)
  vars <- c(exogenous, endogenous)
  target <- path_variances(var, vars)
  pairs <- path_parse_cor(cor, vars)

  slopes <- matrix(
    0,
    length(vars),
    length(vars),
    dimnames = list(vars, vars) # slopes[outcome, predictor]
  )
  for (outcome in endogenous) {
    slopes[outcome, names(paths[[outcome]])] <- paths[[outcome]]
  }
  solved <- path_solve(slopes, target, pairs)
  list(
    paths = paths,
    vars = vars,
    exogenous = exogenous,
    residual_cov = solved$residual,
    cov = solved$implied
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
    draws[, name] <- path_draw_exogenous(
      exogenous[[name]],
      n,
      variance = residual[name, name],
      name
    )
  }
  for (outcome in names(model$paths)) {
    coefs <- model$paths[[outcome]]
    draws[, outcome] <- draws[, outcome] +
      draws[, names(coefs), drop = FALSE] %*% coefs
  }
  as.data.frame(draws)
}

# Helpers -------------------------------------------------------------------

power_seed <- function(seed, call = rlang::caller_env()) {
  if (is.null(seed)) {
    return(sample.int(.Machine$integer.max, 1))
  }
  check_count(seed, "seed", call = call)
  seed
}

# The next step of the search for the smallest n in `grid` that reaches
# `target`, from the powers known so far (`n` and `power`). Bisection, always
# along the same path, so a search that is resumed ends at the same n.
# Not done: `n` is the next one to simulate. Done: `n` is the answer, NA when
# even the largest is not enough.
power_next_step <- function(grid, known, target) {
  # NA: not simulated yet
  reaches <- known$power[match(grid, known$n)] >= target
  low <- 1L
  high <- length(grid)
  if (is.na(reaches[high])) {
    return(list(done = FALSE, n = grid[high]))
  }
  if (!reaches[high]) {
    return(list(done = TRUE, n = NA))
  }
  if (is.na(reaches[low])) {
    return(list(done = FALSE, n = grid[low]))
  }
  if (reaches[low]) {
    return(list(done = TRUE, n = grid[low]))
  }
  # grid[low] is below target, grid[high] reaches it
  while (high - low > 1) {
    middle <- (low + high) %/% 2
    if (is.na(reaches[middle])) {
      return(list(done = FALSE, n = grid[middle]))
    }
    if (reaches[middle]) {
      high <- middle
    } else {
      low <- middle
    }
  }
  list(done = TRUE, n = grid[high])
}

# One RNG stream per simulation, so results do not depend on the number of
# cores, and simulation i uses the same stream at every n. Changes the random
# number state: power_sim_one() puts it back.
power_streams <- function(seed, n_sims) {
  RNGkind("L'Ecuyer-CMRG", "Inversion", "Rejection")
  set.seed(seed)
  streams <- vector("list", n_sims)
  streams[[1]] <- get(".Random.seed", envir = globalenv())
  for (i in seq_len(n_sims - 1)) {
    streams[[i + 1]] <- parallel::nextRNGStream(streams[[i]])
  }
  streams
}

power_sim_one <- function(generate, analyse, n, n_sims, seed, cores, call) {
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
  streams <- power_streams(seed, n_sims)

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
      "{.arg generate} or {.arg analyse} failed in every simulation at n = {n}.",
      call = call
    )
  }
  if (any(failed)) {
    cli::cli_warn(
      "{sum(failed)} of {n_sims} simulations failed at n = {n} and were dropped."
    )
  }
  hits <- power_hits(results[!failed], call)
  missing <- colSums(is.na(hits))
  if (any(missing > 0)) {
    cli::cli_warn(c(
      "At n = {n}, {.arg analyse} gave a missing result for {.val {names(missing)[missing > 0]}}.",
      i = "Power is over the simulations with a result, joint power over those with every result."
    ))
  }
  cbind(n = n, power_summarise(hits))
}

# The results of analyse() as a matrix: a row per simulation, a column per
# effect
power_hits <- function(results, call) {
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
      "{.arg analyse} must return a named logical vector with the same names every time.",
      call = call
    )
  }
  if ("all" %in% effects) {
    cli::cli_abort(
      "{.arg analyse} must not name an effect {.val all}; that name is for joint power.",
      call = call
    )
  }
  do.call(rbind, results)
}

# Power and its Monte Carlo error per effect, and for all effects together
power_summarise <- function(hits) {
  # rowSums() is NA as soon as one effect is: all(FALSE, NA) would be FALSE and
  # all(TRUE, NA) missing, so only the failures would count
  hits <- cbind(hits, all = rowSums(hits) == ncol(hits))
  n_valid <- colSums(!is.na(hits))
  power <- colMeans(hits, na.rm = TRUE)
  data.frame(
    effect = colnames(hits),
    power = unname(power),
    mcse = unname(sqrt(power * (1 - power) / n_valid)),
    n_sims = unname(n_valid)
  )
}

# Stops unless the effect to search for is there, with a power at every n
power_check_effect <- function(tested, effect, call = rlang::caller_env()) {
  if (!effect %in% tested$effect) {
    cli::cli_abort(
      "{.arg effect} must be one of {.val {unique(tested$effect)}}, not {.val {effect}}.",
      call = call
    )
  }
  unknown <- tested$n[tested$effect == effect & is.na(tested$power)]
  if (length(unknown) > 0) {
    cli::cli_abort(
      "{.val {effect}} has no result in any simulation at n = {unknown}.",
      call = call
    )
  }
}

power_read_checkpoint <- function(
  checkpoint,
  n_sims,
  seed,
  call = rlang::caller_env()
) {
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
      "{.file {checkpoint}} is not a checkpoint from {.fn power_find_n}.",
      call = call
    )
  }
  if (any(saved$seed != seed | saved$n_sims_set != n_sims)) {
    cli::cli_abort(
      c(
        "{.file {checkpoint}} was made with another {.arg seed} or {.arg n_sims}.",
        i = "Use the same settings, or delete the file to start over."
      ),
      call = call
    )
  }
  saved
}

# Stops unless every outcome has coefficients, for variables that come before it
path_check_paths <- function(paths, call = rlang::caller_env()) {
  has_names <- function(x) rlang::is_named(x) && !anyDuplicated(names(x))
  if (!is.list(paths) || !has_names(paths)) {
    cli::cli_abort(
      "{.arg paths} must be a named list, one entry per outcome.",
      call = call
    )
  }
  for (outcome in names(paths)) {
    coefs <- paths[[outcome]]
    if (!is.numeric(coefs) || !has_names(coefs) || anyNA(coefs)) {
      cli::cli_abort(
        "{.arg paths${outcome}} must be a numeric vector of coefficients, each with its own name.",
        call = call
      )
    }
  }
  for (i in seq_along(paths)) {
    # an outcome cannot depend on itself or on a later outcome
    late <- intersect(names(paths[[i]]), names(paths)[i:length(paths)])
    if (length(late) > 0) {
      cli::cli_abort(
        c(
          "{.arg paths} must list outcomes in causal order.",
          x = "{.val {names(paths)[i]}} is predicted by {.val {late}}, which does not come before it."
        ),
        call = call
      )
    }
  }
}

# The variance of every variable: 1, unless `var` gives another
path_variances <- function(var, vars, call = rlang::caller_env()) {
  target <- stats::setNames(rep(1, length(vars)), vars)
  if (is.null(var)) {
    return(target)
  }
  if (!is.numeric(var) || !rlang::is_named(var) || any(!(var > 0))) {
    cli::cli_abort(
      "{.arg var} must be a named vector of positive variances.",
      call = call
    )
  }
  unknown <- setdiff(names(var), vars)
  if (length(unknown) > 0) {
    cli::cli_abort(
      c(
        "{.arg var} must name variables in {.arg paths}, not {.val {unknown}}.",
        i = "The variables are {.val {vars}}."
      ),
      call = call
    )
  }
  target[names(var)] <- var
  target
}

# The residual covariances that give every variable its target variance and
# every pair its correlation, and the covariances that the whole model then
# implies
path_solve <- function(slopes, target, pairs, call = rlang::caller_env()) {
  vars <- rownames(slopes)
  # total[i, m]: effect of residual m on variable i
  total <- solve(diag(length(vars)) - slopes)
  dimnames(total) <- dimnames(slopes)
  residual <- slopes * 0
  implied <- residual

  for (j in seq_along(vars)) {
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
      cli::cli_abort(
        c(
          "The paths explain all of the variance of {.val {v}} or more.",
          i = "Use smaller coefficients or correlations."
        ),
        call = call
      )
    }
    residual[v, v] <- left
    implied[earlier, v] <- implied[v, earlier] <-
      implied[earlier, earlier, drop = FALSE] %*% b + with_residual
    implied[v, v] <- target[[v]]
  }
  if (inherits(try(chol(residual), silent = TRUE), "try-error")) {
    cli::cli_abort(
      "The correlations in {.arg cor} are impossible together with these paths.",
      call = call
    )
  }
  list(residual = residual, implied = implied)
}

# Values from the user's own generator, after a look at whether it has the
# variance that the coefficients were made for
path_draw_exogenous <- function(
  generator,
  n,
  variance,
  name,
  call = rlang::caller_env()
) {
  generator <- rlang::as_function(generator)
  values <- generator(n)
  if (length(values) != n) {
    cli::cli_abort(
      "The generator for {.val {name}} gives {length(values)} value{?s}, not {n}.",
      call = call
    )
  }

  # Many values, because the variance of a small sample says little. Put back,
  # so this look does not change the random numbers that follow.
  random_state <- get0(".Random.seed", envir = globalenv())
  many <- tryCatch(
    as.numeric(generator(10000)),
    error = function(e) NULL # it can only make `n` values: nothing to look at
  )
  if (!is.null(random_state)) {
    assign(".Random.seed", random_state, envir = globalenv()) # nolint: object_name_linter.
  }
  if (length(many) != 10000 || anyNA(many)) {
    return(values)
  }
  squares <- (many - mean(many))^2
  found <- mean(squares)
  error <- stats::sd(squares) / sqrt(length(many))
  # more than chance (5 standard errors), and enough to matter (5%)
  if (abs(found - variance) > max(5 * error, 0.05 * variance)) {
    cli::cli_abort(
      c(
        "The generator for {.val {name}} has another variance than {.arg model}: about {signif(found, 2)}, not {signif(variance, 2)}.",
        i = "Give {.fn path_model} the right one with {.arg var}. A path from {.val {name}} is then the change for one unit of it."
      ),
      call = call
    )
  }
  values
}

path_parse_cor <- function(cor, vars, call = rlang::caller_env()) {
  none <- data.frame(first = character(), second = character(), r = numeric())
  if (is.null(cor) || length(cor) == 0) {
    return(none)
  }
  if (!is.numeric(cor) || !rlang::is_named(cor) || any(!(abs(cor) < 1))) {
    cli::cli_abort(
      "{.arg cor} must be a named vector of correlations between -1 and 1, such as {.code c(\"m1 ~~ m2\" = 0.3)}.",
      call = call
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
      "Names in {.arg cor} must look like {.code \"a ~~ b\"} with two different variables from the model.",
      call = call
    )
  }
  position <- lapply(sides, match, vars)
  # order each pair so `second` comes later in the causal order
  first <- vapply(position, function(i) vars[min(i)], "")
  second <- vapply(position, function(i) vars[max(i)], "")
  if (anyDuplicated(paste(first, second))) {
    cli::cli_abort("Each pair may appear only once in {.arg cor}.", call = call)
  }
  data.frame(first = first, second = second, r = unname(cor))
}

# nocov end
