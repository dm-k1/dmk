# Inbox

Dump first, sort later. What goes here and when it moves up: [README.md](README.md).

## Exact Bayes factor for one predictor (December 2026)

`exact_bf_one_predictor.R`: exact log Bayes factors for a regression with one
predictor against the intercept-only model, with reference priors on alpha and
sigma and the prior R² ~ Beta(a, 1) (random sign) on the correlation. Three
independent routes to the same number, useful as a reference to check bridge
sampling or MCMC against:

- `exact_log_bf10(r, N, a)`: fast, from the sample correlation alone.
- `brute_log_bf10(y, x, a)`: from the data, by nested `integrate()`; slow.
- `appendix_log_bf10(r, N, a)`: by the 1F1 formula (with `log_1F1()`).

They agreed to 1e-12. `log_v_integral()` and `log_1F1()` are
general helpers: a log-scaled 1D integral of a peaked integrand, and the log of
the confluent hypergeometric function by its series.

## Never leave half a file (December 2026)

```r
save_whole <- function(object, file) {
  partial <- tempfile(tmpdir = dirname(file), fileext = ".partial")
  on.exit(unlink(partial))
  saveRDS(object, partial)
  if (!file.rename(partial, file)) stop("Could not write ", file)
}
```

If R stops while it saves, `saveRDS()` leaves a file that cannot be read. This saves under
another name in the same folder and then renames it, so the old file stays until the new
one is complete. A run that is killed can leave a `.partial` file, which may be deleted.

## Try new CI rules on old commits (December 2026)

`replay_ci_choices.py`: which checks would the CI rules choose for changes of the past? It
compares the rules of two commits, and works for a repo with `paths-filter`, with mise, or
with both. With both, it also checks that the two agree. Run it from the repo, with the new
rules committed:

```sh
uv run path/to/dmk/snippets/replay_ci_choices.py origin/main HEAD 30
```

It prints only the changes where something differs. Old commits do not have every case, so
also try made-up ones, such as a deleted file.

## Let brms use another density for a Bayes factor (December 2026)

`brms-density-argument.R`: sketch of a change to brms, so that bridge sampling does not compile
the model again with rstan. `source()` it to try it. For
[brms issue 1867](https://github.com/paul-buerkner/brms/issues/1867).

## Plant mistakes to test the tests (December 2026)

`plant_mistakes.R`: puts one mistake at a time in a copy of a package, runs the tests there, and says
which mistakes no test noticed. How and when: [testing.md](../howto/testing.md#test-the-tests-with-planted-mistakes).
Tried on dmk.
