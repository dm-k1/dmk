# Stan, brms and other Bayesian packages

Fitting Bayesian models, mostly with brms, which writes the Stan code for you:
one model for an analysis, a Bayes factor, or thousands of fits in a simulation.
It is not a course in Bayesian statistics; for that, see the
[brms articles](https://paulbuerkner.com/brms/articles/) and the
[Stan guides](https://mc-stan.org/learn-stan/).

## Find what you need

| I want to | Section |
|---|---|
| know which package does what | [Which package?](#which-package-for-what) |
| install Stan | [Install](#install) |
| fit one model, and not again every time | [Fit one model](#fit-one-model) |
| know whether I can trust a fit, or got a warning | [Is the fit good?](#is-the-fit-good-divergent-transitions-r-hat-ess) |
| compare two models | [Bayes factors](#bayes-factors-with-bridge-sampling), or [without Stan](#bayes-factors-without-stan-bayesfactor) |
| the density of a Stan model in R, without sampling | [BridgeStan](#bridgestan-the-density-of-a-model) |
| fit the same model to many datasets | [Many fits](#many-fits-compile-once) |
| choose how many cores a fit gets | [Cores](#cores-per-chain-or-per-fit) |
| get the same numbers again | [Seeds](#seeds-the-same-numbers-again) |
| use a prior that brms does not have | [Own priors](#own-priors-with-stanvar) |
| check that a model or prior I wrote is right | [SBC](#check-a-model-you-wrote-sbc) |
| solve a full disk or a crash | [Odd failures](#odd-failures) |

## Install

See [setup.md](setup.md#bayesian): brms, cmdstanr and CmdStan, which needs a C++
compiler. These two are not on CRAN either:

```r
install.packages("bridgestan", repos = "https://r-multiverse.r-universe.dev")
pak::pkg_install("hyunjimoon/SBC")
```

BridgeStan also needs its source code, once per version. In the Terminal, with
the version that `packageVersion("bridgestan")` gives:

```sh
mkdir -p ~/.bridgestan
curl -L https://github.com/roualdes/bridgestan/releases/download/v2.9.0/bridgestan-2.9.0.tar.gz |
  tar xz -C ~/.bridgestan
```

## Set up

Compiling a model takes seconds to a minute, a small fit less than a second.
Keep the compiled models in the project, so they are made once. Set this
**before** the first fit:

```r
dir.create("cache/stan", recursive = TRUE, showWarnings = FALSE)
options(
  brms.backend = "cmdstanr",
  cmdstanr_write_stan_file_dir = normalizePath("cache/stan")
)
```

Leave `cache/` out of Git: a compiled model only works on the kind of computer
and the CmdStan version that made it.

## Use

### Which package for what?

The ones that this page explains:

| Package | For | Where |
|---|---|---|
| **brms** | writing and fitting models with an R formula | [Fit one model](#fit-one-model) |
| **cmdstanr** | running Stan; brms uses it with `backend = "cmdstanr"` | [Set up](#set-up) |
| **rstan** | nothing directly, but a brms fit is stored in its format, so brms needs it | |
| **posterior** | working with draws: summaries, R-hat, effective draws, Monte Carlo error | [Is the fit good?](#is-the-fit-good-divergent-transitions-r-hat-ess) |
| **bridgesampling** | the marginal likelihood of a Stan model, for Bayes factors | [Bayes factors](#bayes-factors-with-bridge-sampling) |
| **BridgeStan** | the density of a Stan model in R | [BridgeStan](#bridgestan-the-density-of-a-model) |
| **BayesFactor** | Bayes factors with default priors, without Stan, in milliseconds | [BayesFactor](#bayes-factors-without-stan-bayesfactor) |
| **SBC** | checking that a model and its sampler are right | [SBC](#check-a-model-you-wrote-sbc) |

[setup.md](setup.md#bayesian) also installs some that this page does not
explain: bayesplot (plots of draws and checks), tidybayes (draws as tidy
tables), loo (comparing models by how well they predict), bayestestR (describing
a posterior) and rstanarm (common models, compiled beforehand).

### Fit one model

```r
library(brms)
fit <- brm(
  mpg ~ wt + hp,
  data = mtcars,
  prior = set_prior("normal(0, 5)", class = "b"),
  cores = 4,          # the four chains at the same time
  seed = 1,
  file = "cache/fit_wt_hp",
  file_refit = "on_change"
)
```

- **`file`** saves the fit and reads it next time. With
  `file_refit = "on_change"` it is fitted again when the model or the data
  change, but **not** when you only change `iter` or `control`: delete the file
  then.
- **Choose the priors yourself.** `prior_summary(fit)` shows what was used. The
  default for slopes is flat, and the default for the intercept and sigma is
  made from your data.

### Is the fit good? Divergent transitions, R-hat, ESS

```r
sampler <- nuts_params(fit)
sum(sampler$Value[sampler$Parameter == "divergent__"]) # divergent transitions
posterior::summarise_draws(fit, "rhat", "ess_bulk", "ess_tail")
```

| Look at | Good | If not |
|---|---|---|
| divergent transitions | 0 | The sampler misses a part of the posterior, so the estimates can be biased. First look for a problem in the model or its priors, then write it in another form. `control = list(adapt_delta = 0.95)` (the default is 0.8) makes smaller steps; Stan calls it a last resort |
| R-hat | below 1.01 | The chains disagree. More draws, or a problem in the model |
| ESS, the effective number of draws | above 100 per chain, so 400 for four | More draws (`iter`) |
| maximum treedepth reached | never | The fit is slow, usually not wrong |

A few divergent transitions with a good R-hat and ESS are often good enough, but
not when the result must be completely reliable, such as a Bayes factor. In a
simulation, save their number for every fit, so that you can see later whether
the odd results come from them.

Source: <https://mc-stan.org/learn-stan/diagnostics-warnings.html>

### Bayes factors with bridge sampling

**Problem.** A Bayes factor needs more than an estimate does: priors you chose,
more draws, and the density of the model, for which brms compiles a cmdstanr
model again.

```r
prior <- set_prior("normal(0, 5)", class = "b")
fit_a <- brm(mpg ~ wt + hp, mtcars, prior = prior, iter = 11000, warmup = 1000, seed = 1)
fit_b <- brm(mpg ~ wt, mtcars, prior = prior, iter = 11000, warmup = 1000, seed = 1)

dmk::bayes_factor(fit_a, fit_b, density = dmk::bridgestan_density, seed = 1)
```

`dmk::bridgestan_density` builds a file once per Stan code and uses it again
after that ([how](#bridgestan-the-density-of-a-model)).

**Watch out:**

- **Never with the default flat prior on the slopes.** The Bayes factor then
  depends on the units of a predictor, and brms does not warn. For the models
  above, it went from 4 to 425 by writing `hp` in hundreds. A flat prior is only
  possible for something that is in both models, such as the intercept.
- **Take about ten times the draws** of a normal fit: at least 10,000 after
  warmup, in all chains together. When the answer has to be precise, take
  40,000, as above.
- **Look at its error:**
  `bridgesampling::error_measures(bridgesampling::bridge_sampler(dmk::bridgestan_density(fit_a)))`.
- **That error can be too small**, most of all with divergent transitions or a
  nearly perfect fit. To be sure, fit the models again with another `seed` in
  `brm()`, and see whether the answer stays the same. The `seed` of
  `dmk::bayes_factor()` is not enough: it uses the same draws again.
- With group-level effects, fit with `save_pars = save_pars(all = TRUE)`.
- Attach dmk after brms, or write `dmk::`. `brms::bayes_factor()` ignores
  `density` without a warning.

Source: <https://paulbuerkner.com/brms/reference/bridge_sampler.brmsfit.html>

### BridgeStan: the density of a model

**Problem.** Sampling with cmdstanr gives you draws, but not the function they
come from. Bridge sampling needs that function: the log density of the model for
any values of the parameters. brms gets it by compiling the model again with
rstan, for every fit.

**How it works.** BridgeStan turns Stan code into a small library that R can
call. Building it takes 10 to 30 seconds, once per Stan code. New data need no
new build, because the data are read when the library is opened.

For Bayes factors, use it through dmk, as above. `dmk::bridgestan_density()`
keeps the built files (its argument `dir` says where), lets parallel workers
wait for each other, and runs BridgeStan in an R process of its own.

To use it directly, for example to check a density or a gradient that you worked
out:

```r
version <- packageVersion("bridgestan")
bridgestan::set_bridgestan_path(file.path("~", ".bridgestan", paste0("bridgestan-", version)))

library_file <- bridgestan::compile_model("model.stan")
model <- bridgestan::StanModel$new(library_file, '{"N": 3, "y": [1, 2, 4]}', seed = 1)

values <- model$param_unconstrain(c(2, 1.5)) # mu and sigma, in the order of param_names()
model$log_density(values, propto = FALSE, jacobian = FALSE)
model$log_density_gradient(values)
```

**Watch out:**

- **Set the path first**, as above. Otherwise the R package can look in the home
  folder of the machine it was built on (`/Users/runner/`), and stops. dmk does
  this for you.
- **Stan works with unconstrained parameters**: `log(sigma)` instead of `sigma`.
  So convert values with `param_unconstrain()` first.
- **`propto` and `jacobian` are `TRUE` by default.** `propto = FALSE` keeps the
  constants, which a Bayes factor needs. `jacobian = TRUE` adds the change to
  unconstrained parameters: needed for bridge sampling, but leave it out to
  compare with a density you worked out in R.
- **It can crash R** when brms has loaded rstan in the same session. Run it in a
  separate process with `callr::r()`, as dmk does.

Source: <https://roualdes.us/bridgestan/latest/languages/r.html>

### Bayes factors without Stan: BayesFactor

For linear regression, ANOVA and t-tests with a default prior (JZS), there is no
need for Stan or draws:

```r
library(BayesFactor)
with_hp <- lmBF(mpg ~ wt + hp, data = mtcars, progress = FALSE)
without_hp <- lmBF(mpg ~ wt, data = mtcars, progress = FALSE)

with_hp / without_hp
extractBF(with_hp / without_hp)[, c("bf", "error")]
```

- **Every result is against the model with only an intercept.** Divide two
  results to compare two models. The intercept-only model itself cannot be
  fitted: it is what 1 means.
- **`rscaleCont` is the width of the prior** on the standardised slopes, so
  units do not matter. The default, `"medium"`, is `sqrt(2) / 4`. The choice
  matters: with 1, the Bayes factor of the first model above is twice as large.
  Report it.
- **With only continuous predictors there is no randomness.** With a factor in
  the model it samples, so set a seed and look at `error`.
- Its prior is not one that brms has. A Bayes factor from brms with other priors
  answers another question, so do not expect the same number.

Source: `?BayesFactor::regressionBF`

### Many fits: compile once

Fit the model once, and give that fit new data. `update()` then uses the
compiled model:

```r
first <- brm(y ~ x, data = simulate(1), prior = prior, seed = 1)

fit_one <- function(data, seed) {
  folder <- tempfile("fit-") # a folder per fit for Stan's files
  dir.create(folder)
  old <- options(cmdstanr_output_dir = folder)
  on.exit({
    options(old)
    unlink(folder, recursive = TRUE)
  })
  withr::with_preserve_seed(update(
    first,
    newdata = data,
    seed = seed,
    cores = 1,
    refresh = 0,
    silent = 2,
    recompile = FALSE
  ))
}
```

A fit on `mtcars` took 8.5 seconds with compiling and 1.1 without.

**Watch out:**

- **Set every prior yourself**, also for the intercept and sigma. Their defaults
  are made from the first dataset, and `update()` keeps those for all others.
  Without `update()`, they give every dataset other Stan code, so each one is
  compiled.
- **Compile before the workers start**, one model after the other. Compiling can
  rebuild files that all models share. Two processes that compile the same model
  at once can leave a broken file, and every later fit then stops with "Chain 1
  finished unexpectedly". Delete the compiled model in that case.
- **Give each fit its own folder**, as above. cmdstanr names its files after the
  model, the minute and a random number from R. After the same `set.seed()`, or
  with `with_preserve_seed()`, that number is the same, so a second fit in the
  same minute writes over the files of the first.
- **One thread per worker for linear algebra**, or the workers get in each
  other's way: see [parallel.md](parallel.md#set-up).
- **Save what you need from a fit, not the fit itself.**

Running them over several cores, and saving batches: [parallel.md](parallel.md).
How many datasets, and testing it all: [simulation.md](simulation.md) and
[testing-scripts.md](testing-scripts.md#smoke-test-one-small-run-of-a-whole-simulation).

### Cores: per chain or per fit?

| Situation | Give a fit | How sure |
|---|---|---|
| One model that you wait for | a core per chain (`cores = 4`) | measured: 21 seconds instead of 33 |
| Many fits with a Bayes factor | one core (`cores = 1`) | measured: about 2.4 times cheaper |
| Many fits without a Bayes factor | probably also one core | not measured; the gain is probably smaller |
| Many long fits, nearly all sampling | hardly matters | expected, not measured |

With one core per fit, use as many workers as cores, minus one.

**Why.** Only the sampling can use the extra cores. While R prepares the data,
reads the draws or does the bridge sampling, the other three wait. With many
fits, they could work on another one.

**Measured:**

- One fit with bridge sampling and 75 predictors, on a Mac: 83 core seconds with
  4 cores and 33 with 1.
- 16 datasets with Bayes factors on GitHub's Linux machine, with 3 of the 4
  cores busy: 2.04 core hours with 4 cores per fit and 0.86 with 1.

That is one run each, and not on a full or a large machine. So time a few of
your own fits both ways before a long run. The draws are the same either way.

### Seeds: the same numbers again

- **Give every fit a `seed`.** Without one, cmdstanr draws a seed with R's
  random numbers, so the draws depend on everything that ran before the fit. A
  seed of your own does not, and you can save it. `update()` needs it again: it
  does not keep the seed of the first fit.
- **In a simulation, draw the seed in R**, after setting R's own seed for that
  dataset: `seed <- sample.int(1e9, 1)`. Save it with the result, so one fit can
  be done again.
- **A fit changes R's random numbers.** What you draw after it is then different
  from what you would get without it. `withr::with_preserve_seed()` around the
  fit prevents this.
- The same seed gives the same draws with 1 or 4 cores. On another kind of
  computer or with another CmdStan version they can differ, so save the version:
  `cmdstanr::cmdstan_version()`.

### Own priors with `stanvar()`

`stanvar()` adds your own code or numbers to the Stan code that brms writes. A
useful small case: a prior whose width you can change without compiling again.

```r
fit <- brm(
  mpg ~ wt,
  data = mtcars,
  prior = set_prior("normal(0, prior_sd)", class = "b"),
  stanvars = stanvar(5, name = "prior_sd"),
  seed = 1
)
narrow <- update(fit, stanvars = stanvar(0.5, name = "prior_sd"), seed = 1)
```

With `block = "functions"`, `"parameters"` or `"model"` it can add a whole new
prior. [flatcor](https://github.com/dm-k1/flatcor) does this in `R/priors.R`.
Look at the result with `stancode(fit)`, and test a new prior by drawing from it
(`sample_prior = "only"`), which needs every prior to be proper.

Source: <https://paulbuerkner.com/brms/reference/stanvar.html>

### Check a model you wrote: SBC

**Problem.** A mistake in your own prior or Stan code often gives no error, only
wrong answers.

**How it works.** Simulation-based calibration draws the true values from the
prior, simulates data with them, fits the model, and looks at the rank of each
true value among the draws. If everything is right, every rank is equally
likely.

```r
library(SBC)
prior <- set_prior("normal(0, 1)", class = "b") +
  set_prior("normal(0, 1)", class = "Intercept") +
  set_prior("lognormal(0, 1)", class = "sigma")

# the same model, written in R
simulate_one <- function(n) {
  x <- as.numeric(scale(rnorm(n)))
  b_Intercept <- rnorm(1)
  b_x <- rnorm(1)
  sigma <- rlnorm(1)
  list(
    variables = list(b_Intercept = b_Intercept, b_x = b_x, sigma = sigma),
    generated = data.frame(x, y = rnorm(n, b_Intercept + b_x * x, sigma))
  )
}

future::plan(future::multisession, workers = 4)
set.seed(2)
datasets <- generate_datasets(SBC_generator_function(simulate_one, n = 20), 400)
backend <- SBC_backend_brms(
  y ~ x,
  template_data = datasets$generated[[1]],
  prior = prior,
  chains = 2
)
results <- compute_SBC(datasets, backend)
plot_ecdf_diff(results) # the line should stay inside the band
```

**Watch out:**

- **Simulate in R, not with brms.** With the same code on both sides, a mistake
  in it cancels out.
- **The predictor is centred here** because brms puts the prior on the intercept
  of centred predictors. Otherwise the two models differ.
- **Every prior must be proper**, or there is nothing to draw from.
- **Use hundreds of datasets.** With 60, the line for sigma left the band here
  by chance; with 400 all is well (74 seconds with 6 workers). When a line
  leaves the band, run it again with another seed and more datasets before you
  look for a mistake.
- A good result does not prove that the model is right.

Source: <https://hyunjimoon.github.io/SBC/articles/SBC.html>

### Odd failures

| What happens | Cause | Do |
|---|---|---|
| the disk of a worker fills up | CmdStan writes a file per chain, and one with the data that stays until R stops. In a folder you chose, cmdstanr never deletes the draws | give each fit its own folder and delete it after the fit, also when the fit fails: `fit_one()` in [Many fits](#many-fits-compile-once). In a long run also delete `standata-*.json` from `tempdir()` |
| R crashes with `mclapply` on a Mac | forking and Stan do not go together | separate processes: `crew`, `mirai` or `future::multisession` ([parallel.md](parallel.md#not-this)) |
| a draw is exactly on its bound, such as a correlation of 1 | CmdStan writes 8 digits, which rounds it | `sig_figs = 18` in `brm()` |
| running models fail on Linux while another one compiles | compiling can rebuild a library (TBB) that they use | compile everything first |
| every fit stops with "Chain 1 finished unexpectedly" | two processes compiled the same model at once | delete the compiled model and compile it once |

## Not this

- `brms::bayes_factor()` for many cmdstanr fits: it compiles every model again.
  Use `density = dmk::bridgestan_density`.
- More `adapt_delta` or a higher `max_treedepth` as the first answer to a
  warning: look at the model first.
- `threads` for small models: brms calls it experimental, and with many fits
  waiting it has the same drawback as a core per chain.
- Reading a Bayes factor from a fit with brms's default priors.
- BridgeStan for estimates: it gives a density, not draws. Fit the model with
  brms.
