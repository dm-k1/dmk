# Exact Bayes factors for one predictor, against the intercept-only model.
#
# Model: y = alpha + b x + e, e ~ N(0, sigma^2); flat prior on alpha, 1/sigma
# on sigma (the reference priors, shared by both models). The prior
# with shape a, as in the package flatcor: R^2 ~ Beta(a, 1) with a random sign,
# so R has density a |R|^(2a - 1) on (-1, 1). flat_r is a = 1/2, flat_r_squared
# is a = 1 (with one predictor, joint_partial_r is the same prior as flat_r).
# R is turned into b by b = sigma * f / sd(x), with f = R / sqrt(1 - R^2) and
# sd(x) the population-style SD of x (divided by N).
#
# Three ways to the same number, written independently of each other:
#   exact_log_bf10()     alpha and sigma integrated out by hand, then R by
#                        integrate()
#   brute_log_bf10()     alpha by hand, then sigma and R both by integrate()
#   appendix_log_bf10()  a closed formula with the hypergeometric function 1F1

# log of the integral over v > 0 of v^(N-2) exp(-v^2/2 + t v)
log_v_integral <- function(t, N) {
  m <- N - 2
  peak <- (t + sqrt(t^2 + 4 * m)) / 2
  phi <- function(v) m * log(v) - v^2 / 2 + t * v
  width <- 1 / sqrt(1 + m / peak^2)
  lower <- max(0, peak - 40 * width)
  upper <- peak + 40 * width
  phi(peak) +
    log(
      stats::integrate(
        function(v) exp(phi(v) - phi(peak)),
        lower,
        upper,
        rel.tol = 1e-10
      )$value
    )
}

# r: sample correlation of x and y; N: sample size; a: the prior's shape
exact_log_bf10 <- function(r, N, a) {
  log_null <- log_v_integral(0, N)
  log_ratio <- function(R) {
    f <- R / sqrt(1 - R^2)
    log(a) +
      (2 * a - 1) * log(abs(R)) -
      N * f^2 / 2 +
      log_v_integral(sqrt(N) * f * r, N) -
      log_null
  }
  # scale by the largest value so that big Bayes factors do not overflow
  grid <- c(
    seq(-0.999, -0.001, length.out = 400),
    seq(0.001, 0.999, length.out = 400)
  )
  top <- max(vapply(grid, log_ratio, 0))
  integrand <- function(R) {
    vapply(
      R,
      function(R1) {
        if (abs(R1) >= 1 || R1 == 0) {
          return(0)
        }
        exp(log_ratio(R1) - top)
      },
      0
    )
  }
  breaks <- sort(unique(c(-1, -abs(r), 0, abs(r), 1)))
  total <- 0
  for (i in seq_len(length(breaks) - 1)) {
    total <- total +
      stats::integrate(
        integrand,
        breaks[i],
        breaks[i + 1],
        rel.tol = 1e-9,
        subdivisions = 1000
      )$value
  }
  top + log(total)
}

# y, x: the data. Slow: two nested integrate() calls.
brute_log_bf10 <- function(y, x, a) {
  N <- length(y)
  xc <- x - mean(x)
  yc <- y - mean(y)
  sd_x <- sqrt(sum(xc^2) / N)
  s_hat <- sqrt(sum(yc^2) / N)
  # log likelihood with alpha integrated out (flat prior), constants dropped
  log_lik <- function(b, s) -(N - 1) * log(s) - sum((yc - b * xc)^2) / (2 * s^2)
  reference <- log_lik(0, s_hat)
  # the prior 1/sigma is flat in log sigma
  over_log_sigma <- function(fun) {
    stats::integrate(
      Vectorize(fun),
      log(s_hat) - 8,
      log(s_hat) + 8,
      rel.tol = 1e-10
    )$value
  }
  null <- over_log_sigma(function(ls) exp(log_lik(0, exp(ls)) - reference))
  given_R <- function(R) {
    if (abs(R) >= 1 || R == 0) {
      return(0)
    }
    f <- R / sqrt(1 - R^2)
    a *
      abs(R)^(2 * a - 1) *
      over_log_sigma(function(ls) {
        s <- exp(ls)
        exp(log_lik(s * f / sd_x, s) - reference)
      })
  }
  integrand <- function(R) vapply(R, given_R, 0)
  alternative <- stats::integrate(integrand, -1, 0, rel.tol = 1e-8)$value +
    stats::integrate(integrand, 0, 1, rel.tol = 1e-8)$value
  log(alternative) - log(null)
}

# log of the confluent hypergeometric function 1F1(A; B; z), by its series
log_1F1 <- function(A, B, z) {
  if (z == 0) {
    return(0)
  }
  j <- 0:ceiling(z + 30 * sqrt(z) + 300)
  terms <- lgamma(A + j) -
    lgamma(A) -
    lgamma(B + j) +
    lgamma(B) +
    j * log(z) -
    lgamma(j + 1)
  top <- max(terms)
  top + log(sum(exp(terms - top)))
}

# The appendix formula:
#   BF = int_0^inf exp(-N f^2/2) 1F1((N-1)/2; k/2; N R^2 f^2/2) p_a(f) df,
# with p_a(f) = 2a f^(2a-1) / (1 + f^2)^(a+1); here k = 1 and R^2 = r^2.
appendix_log_bf10 <- function(r, N, a) {
  log_term <- function(f) {
    -N *
      f^2 /
      2 +
      log_1F1((N - 1) / 2, 1 / 2, N * r^2 * f^2 / 2) +
      log(2 * a) +
      (2 * a - 1) * log(f) -
      (a + 1) * log1p(f^2)
  }
  # integrate over log f, scaled by the largest value
  grid <- seq(-12, 6, length.out = 600)
  values <- vapply(grid, function(u) log_term(exp(u)) + u, 0)
  top <- max(values)
  peak <- grid[which.max(values)]
  integrand <- function(u) {
    vapply(
      u,
      function(u1) {
        value <- exp(log_term(exp(u1)) + u1 - top)
        if (is.finite(value)) value else 0
      },
      0
    )
  }
  # below f = e^-40 and above f = e^6 nothing is left (a > 0, N >= 3)
  top +
    log(
      stats::integrate(
        integrand,
        -40,
        peak,
        rel.tol = 1e-9,
        subdivisions = 1000
      )$value +
        stats::integrate(
          integrand,
          peak,
          6,
          rel.tol = 1e-9,
          subdivisions = 1000
        )$value
    )
}
