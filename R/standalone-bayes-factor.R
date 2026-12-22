# ---
# repo: dm-k1/dmk
# file: standalone-bayes-factor.R
# last-updated: 2026-12-22
# license: https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# imports: [bridgesampling, bridgestan, brms, callr, cli, jsonlite, posterior, rlang, tools, utils]
# ---
#
# bayes_factor_fits() and bridge_sampler_fit() are adapted from
# bayes_factor.brmsfit() and bridge_sampler.brmsfit() in brms 2.23.0,
# Copyright (c) Paul-Christian Buerkner. Changed 2026-12-22: the `density`
# argument.
# Changes and the rest of the file Copyright (c) 2026 D.M. Kloppenburg.
# GPL-2, like brms: keep these notices in copies, and copies stay under GPL-2.
#
# Copy into a project with usethis::use_standalone("dm-k1/dmk", "bayes-factor"),
# or download the file into a script folder and source() it. bridgestan is not
# on CRAN:
# install.packages("bridgestan", repos = "https://r-multiverse.r-universe.dev")
#
# How to use it, with two models from brms::brm():
#
#   fit_a <- brm(y ~ x1 + x2, data, iter = 11000, warmup = 1000)
#   fit_b <- brm(y ~ x1,      data, iter = 11000, warmup = 1000)
#
#   bayes_factor_fits(fit_a, fit_b)
#
# To compare one fit with several others, calculate its part once:
#
#   bridge_a <- bridgesampling::bridge_sampler(bridgestan_density(fit_a))
#   bridge_b <- bridgesampling::bridge_sampler(bridgestan_density(fit_b))
#   bridge_c <- bridgesampling::bridge_sampler(bridgestan_density(fit_c))
#   bridgesampling::bayes_factor(bridge_a, bridge_b)
#   bridgesampling::bayes_factor(bridge_a, bridge_c)
#
# The marginal likelihood is one number per model: how well it, prior
# included, predicted the data. A Bayes factor is the ratio of two of them.
# Bridge sampling calculates it from the draws and the log density of the
# model. brms::bayes_factor() always gets the density from rstan, which
# compiles the model again. bayes_factor_fits() works the same, but `density`
# chooses where it comes from:
#
#   bridgestan_density  (default) BridgeStan, built once per Stan code
#   NULL                rstan, exactly as brms does it
#   your own function   takes the fit and returns an object that has a
#                       bridgesampling::bridge_sampler() method
#
# In a package, add this line to NAMESPACE if you call
# bridgesampling::bridge_sampler(bridgestan_density(fit)) from outside it:
# S3method(bridgesampling::bridge_sampler, dmk_bridgestan_density)
#
# ## Changelog
#
# 2026-12-22:
# * First release: bayes_factor_fits() and bridgestan_density().
#
# nocov start

# The Bayes factor for x1 over x2. `...` goes to bridge sampling: method,
# repetitions, seed, ...
bayes_factor_fits <- function(
  x1,
  x2,
  log = FALSE,
  density = bridgestan_density,
  ...
) {
  model_name_1 <- rlang::as_label(rlang::enexpr(x1))
  model_name_2 <- rlang::as_label(rlang::enexpr(x2))
  bridge1 <- bridge_sampler_fit(x1, density = density, ...)
  bridge2 <- bridge_sampler_fit(x2, density = density, ...)
  out <- bridgesampling::bayes_factor(bridge1, bridge2, log = log)
  attr(out, "model_names") <- c(model_name_1, model_name_2)
  out
}

# Bridge sampling for one brms fit, with the density of your choice
bridge_sampler_fit <- function(samples, density = bridgestan_density, ...) {
  if (!inherits(samples, "brmsfit")) {
    cli::cli_abort("Both models must come from {.fn brms::brm}.")
  }
  # a fit that already has the result keeps it, as in brms
  out <- samples$criteria$marglik
  if (inherits(out, "bridge") && !is.na(out$logml)) {
    return(out)
  }
  if (is.null(density)) {
    return(brms::bridge_sampler(samples, ...))
  }
  bridgesampling::bridge_sampler(density(samples), ...)
}

# What bridge sampling needs from a fit: its log density and its draws. An
# object of its own class, so bridgesampling::bridge_sampler() takes it like
# it takes a fit from rstan or cmdstanr.
bridgestan_density <- function(
  fit,
  dir = getOption("dmk.bridgestan_dir", tools::R_user_dir("dmk", "cache"))
) {
  if (!inherits(fit, "brmsfit")) {
    cli::cli_abort("{.arg fit} must be a model from {.fn brms::brm}.")
  }
  rlang::check_installed(
    c("bridgesampling", "bridgestan", "callr", "jsonlite", "posterior"),
    "to calculate a marginal likelihood with BridgeStan."
  )
  stan_code <- as.character(brms::stancode(fit))
  stan_data <- brms::standata(fit)
  if (stan_data$prior_only == 1) {
    cli::cli_abort(
      "A fit with {.code sample_prior = \"only\"} has not seen the data, so it
      has no marginal likelihood."
    )
  }
  if (grepl("_lup[dm]f", stan_code)) {
    cli::cli_abort(
      "A fit with {.code normalize = FALSE} leaves out constants the marginal
      likelihood needs."
    )
  }
  structure(
    list(
      library = density_library(stan_code, dir),
      data = jsonlite::toJSON(
        unclass(stan_data),
        auto_unbox = TRUE,
        digits = NA
      ),
      draws = draws_by_stan_name(fit)
    ),
    class = "dmk_bridgestan_density"
  )
}

# `...` goes to bridgesampling: method, repetitions, cores, maxiter, ...
bridge_sampler.dmk_bridgestan_density <- function(
  samples,
  ...,
  seed = sample.int(.Machine$integer.max, 1),
  silent = TRUE
) {
  data_file <- tempfile(fileext = ".json")
  on.exit(unlink(data_file))
  writeLines(samples$data, data_file)
  # in an R process of its own: BridgeStan can crash in one where brms has
  # loaded rstan
  result <- callr::r(
    bridge_sample,
    list(
      library = samples$library,
      data_file = data_file,
      draws = samples$draws,
      seed = seed,
      settings = list(..., silent = silent)
    )
  )
  if (is.character(result)) {
    cli::cli_abort(result)
  }
  result
}

# The draws, with the names BridgeStan uses: z.1 for z[1]. brms gives some
# parameters other names (b[1] becomes b_wt), but the fit remembers Stan's,
# in the same order.
draws_by_stan_name <- function(fit) {
  draws <- unclass(posterior::as_draws_matrix(fit$fit))
  dims <- fit$fit@sim$dims_oi[fit$fit@sim$pars_oi]
  names <- lapply(names(dims), function(name) {
    if (length(dims[[name]]) == 0) {
      return(name)
    }
    index <- expand.grid(lapply(dims[[name]], seq_len))
    if (nrow(index) > 0) {
      paste(name, do.call(paste, c(index, sep = ".")), sep = ".")
    }
  })
  stopifnot(length(unlist(names)) == ncol(draws))
  colnames(draws) <- unlist(names)
  draws
}

# The result of bridgesampling, or a text that says why there is none. Runs
# in its own R process, so it can only use what it is given and `::`.
bridge_sample <- function(library, data_file, draws, seed, settings) {
  set.seed(seed)
  model <- bridgestan::StanModel$new(
    library,
    data_file,
    seed = 1,
    warn = FALSE
  )

  parameters <- model$param_names()
  if (!all(parameters %in% colnames(draws))) {
    return(
      "The fit did not keep all parameters. Use {.code brm(..., save_pars = save_pars(all = TRUE))}."
    )
  }
  # a row per draw, also when there is only one parameter
  unconstrained <- matrix(
    apply(draws[, parameters, drop = FALSE], 1, model$param_unconstrain),
    nrow = nrow(draws),
    byrow = TRUE,
    dimnames = list(NULL, model$param_unc_names())
  )

  # cmdstan saves about 6 digits, so a draw next to a bound can be saved as
  # the bound itself, which is infinite here. Leave those few draws out.
  usable <- rowSums(!is.finite(unconstrained)) == 0
  if (mean(usable) < 0.999) {
    return(
      "Too many draws were rounded to a bound. Fit with more digits: {.code brm(..., sig_figs = 18)}."
    )
  }
  unconstrained <- unconstrained[usable, , drop = FALSE]
  no_bound <- rep(Inf, ncol(unconstrained))
  names(no_bound) <- colnames(unconstrained)

  arguments <- list(
    unconstrained,
    data = model,
    # nolint next: object_name_linter. bridgesampling passes s.row by name.
    log_posterior = function(s.row, data) {
      tryCatch(
        data$log_density(as.numeric(s.row), propto = FALSE, jacobian = TRUE),
        error = function(e) -Inf
      )
    },
    lb = -no_bound,
    ub = no_bound
  )
  do.call(bridgesampling::bridge_sampler, c(arguments, settings))
}

# BridgeStan's library for this Stan code, built the first time it is needed.
# The file name comes from the code, so other code gets another library. The
# file gets its name only once it is complete, so a process that sees it can
# use it, and only processes that still need to build wait for each other.
density_library <- function(stan_code, dir) {
  version <- utils::packageVersion("bridgestan")
  folder <- file.path(dir, paste0("bridgestan-", version))
  library <- file.path(folder, paste0(rlang::hash(stan_code), "_model.so"))
  if (file.exists(library)) {
    return(library)
  }

  build_dir <- tempfile("bridgestan-")
  dir.create(build_dir)
  on.exit(unlink(build_dir, recursive = TRUE))
  stan_file <- file.path(build_dir, "density.stan")
  writeLines(stan_code, stan_file)
  with_build_lock(folder, {
    if (!file.exists(library)) {
      cli::cli_inform("Building the log density for this Stan code (once).")
      built <- callr::r(
        function(file) bridgestan::compile_model(file),
        list(stan_file),
        env = c(
          callr::rcmd_safe_env(),
          BRIDGESTAN = bridgestan_source(),
          TMPDIR = tempdir()
        )
      )
      incomplete <- paste0(library, ".incomplete")
      file.copy(built, incomplete, overwrite = TRUE)
      file.rename(incomplete, library)
    }
  })
  library
}

# Run `code` while holding a lock on `folder`, so R processes that start at
# the same time build one after another. The lock is a folder, because
# creating one either succeeds or fails. One older than 30 minutes is left
# over from a process that stopped, and is removed.
with_build_lock <- function(folder, code) {
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(folder)) {
    cli::cli_abort("Could not create the folder {.file {folder}}.")
  }
  lock <- file.path(folder, "build.lock")
  while (!dir.create(lock, showWarnings = FALSE)) {
    age <- difftime(Sys.time(), file.mtime(lock), units = "mins")
    if (!is.na(age) && age > 30) {
      unlink(lock, recursive = TRUE)
    }
    Sys.sleep(1)
  }
  on.exit(unlink(lock, recursive = TRUE))
  code
}

# BridgeStan's source folder. The packaged bridgestan can look for it in the
# home folder of the machine it was built on, so look in the user's own.
# "" leaves it to bridgestan, which then downloads it.
bridgestan_source <- function() {
  version <- as.character(utils::packageVersion("bridgestan"))
  own <- path.expand(
    file.path("~", ".bridgestan", paste0("bridgestan-", version))
  )
  Sys.getenv("BRIDGESTAN", unset = if (dir.exists(own)) own else "")
}

# nocov end
