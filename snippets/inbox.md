# Inbox

Dump first, sort later. Anything unsorted goes in `snippets/`: lines, notes,
whole files. Sorted guides live in `howto/`, finished code in `R/`.

## Exact Bayes factor for one predictor (December 2026)

`exact_bf_one_predictor.R`: exact log Bayes factors for a regression with one
predictor against the intercept-only model, with reference priors on alpha and
sigma and the prior R² ~ Beta(a, 1) (random sign) on the correlation. Three
independent routes to the same number, useful as a reference to check bridge
sampling or MCMC against:

- `exact_log_bf10(r, N, a)`: fast, from the sample correlation alone.
- `brute_log_bf10(y, x, a)`: from the data, by nested `integrate()`; slow.
- `appendix_log_bf10(r, N, a)`: by the 1F1 formula (with `log_1F1()`).

They agreed to 1e-12 in the flatcor check (Objective-bayes,
`notes/validation/k1_flat_r_squared/`). `log_v_integral()` and `log_1F1()` are
general helpers: a log-scaled 1D integral of a peaked integrand, and the log of
the confluent hypergeometric function by its series.
