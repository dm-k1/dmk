# Sketch of a change to brms: let the user choose what gives bridge sampling
# the density of the model. Now that is always rstan, which compiles a model
# from cmdstanr again (https://github.com/paul-buerkner/brms/issues/1867).
#
# `density` is a function that takes the fit and returns an object that has a
# bridgesampling::bridge_sampler() method. NULL is what brms does now.
# bayes_factor(), post_prob() and add_criterion() pass it on by themselves:
#
#   brms::bayes_factor(fit_a, fit_b, density = dmk::bridgestan_density)
#
# source() this file to try it: it replaces the brms method in this R session.
# Based on bridge_sampler.brmsfit() of brms 2.23.0 (GPL-2). Changed: the new
# argument, and the lines between the two marks.

brms_bridge_sampler <- function(
  samples,
  recompile = FALSE,
  density = NULL,
  ...
) {
  out <- get_criterion(samples, "marglik")
  if (inherits(out, "bridge") && !is.na(out$logml)) {
    return(out)
  }
  samples <- restructure(samples)
  if (samples$version$brms <= "1.8.0") {
    stop2(
      "Models fitted with brms 1.8.0 or lower are not ",
      "usable in method 'bridge_sampler'."
    )
  }
  if (!is_normalized(samples$model)) {
    stop2(
      "The Stan model has to be normalized to be ",
      "usable in method 'bridge_sampler'."
    )
  }
  # changed from here
  if (!is.null(density)) {
    return(bridge_sampler(density(samples), ...))
  }
  # to here
  samples <- update_misc_env(samples, recompile = recompile)
  out <- try(bridge_sampler(samples$fit, ...))
  if (is_try_error(out)) {
    stop2(
      "Bridgesampling failed. Perhaps you did not set ",
      "'save_pars = save_pars(all = TRUE)' when fitting your model? ",
      "If you are running bridge sampling on another machine than the one ",
      "used to fit the model, you may need to set recompile = TRUE."
    )
  }
  out
}

# brms calls the method it has itself, other packages the registered one
environment(brms_bridge_sampler) <- asNamespace("brms")
utils::assignInNamespace(
  "bridge_sampler.brmsfit",
  brms_bridge_sampler,
  ns = "brms"
)
registerS3method(
  "bridge_sampler",
  "brmsfit",
  brms_bridge_sampler,
  envir = asNamespace("bridgesampling")
)
