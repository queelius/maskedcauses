# likelihood_interval() for the components of a series system

general <- wei_series_md_c1_c2_c3()

test_that("each finite limit is where the profile likelihood says it is", {
  level <- 0.9
  intervals <- likelihood_interval(general, usher_guess, component = 1,
                                   level = level)
  ll <- loglik(general)
  at_most <- function(quantity, value) {
    # Best log-likelihood with that quantity of component 1 held at `value`
    to_par <- function(v) {
      shape <- if (quantity == "shape") value else exp(v[1])
      scale <- switch(quantity, shape = exp(v[1]), scale = value,
                      mean = value / gamma(1 + 1 / shape))
      c(shape, scale, exp(v[2:3]))
    }
    start <- c(if (quantity == "shape") log(15) else log(2.5), log(c(2.2, 12.5)))
    -optim(start, function(v) -ll(usher_guess, to_par(v)), method = "BFGS",
           control = list(reltol = 1e-12))$value
  }
  best <- drop1(general, data = usher_guess)$loglik[1]
  for (i in seq_len(nrow(intervals))) {
    for (limit in c(intervals$lower[i], intervals$upper[i])) {
      expect_equal(2 * (best - at_most(intervals$quantity[i], limit)),
                   qchisq(level, 1), tolerance = 1e-3)
    }
  }
})

test_that("a component that plays no part does not break the search", {
  # One start leaves component 1 idle, and its shape has a gradient near 1e-157
  data <- data.frame(
    t = c(.06, .12, .17, .20, .091, .12, .21, .21, .17, .20, rep(.22, 10)),
    omega = rep(c("exact", "right"), each = 10),
    x1 = seq_len(20) == 4, x2 = rep(c(TRUE, FALSE), each = 10)
  )
  interval <- likelihood_interval(general, data, component = 2, quantity = "scale")
  expect_true(interval$lower < interval$estimate && interval$estimate < interval$upper)
  expect_lt(interval$upper, 1)
})

test_that("there is no upper limit when the data do not need the component", {
  data <- ibm_ps2
  data$x2[data$omega == "exact" & data$t == 16] <- TRUE
  interval <- likelihood_interval(general, data, component = 3)
  expect_equal(interval$quantity, c("shape", "scale", "mean"))
  expect_equal(interval$upper, rep(Inf, 3))
  # Any shape will do, but the longest test does limit scale and mean from below
  expect_equal(interval$lower, c(0, 4000, 4000))
  expect_equal(interval$estimate, rep(NA_real_, 3))
})

test_that("an upper limit exists only if leaving the component out costs enough", {
  set.seed(11)
  data <- rdata(general)(c(1.3, 100, 1.1, 120, 1.2, 90), n = 30, tau = 60, p = 0.7)
  # Leaving out component 3 costs 1.64: more than the 1.35 that a 90% interval
  # allows, and less than the 1.92 that a 95% interval allows
  expect_equal(drop1(general, data = data)["component 3", "drop"], 1.6367,
               tolerance = 1e-4)
  upper <- function(level) {
    likelihood_interval(general, data, 3, c("scale", "mean"), level)$upper
  }
  expect_true(all(is.finite(upper(0.90))))
  expect_equal(upper(0.95), c(Inf, Inf))
})

test_that("the interval holds values that only a second search finds", {
  data <- ibm_ps2
  data$x2[data$omega == "exact" & data$t == 16] <- TRUE
  # At the best fit component 3 never fails. As the shape of component 1 moves
  # away from its estimate, component 3 becomes useful again. A search that
  # leaves it idle stops at 0.439, but this point is inside the interval.
  par <- c(0.4405, 4.478e7, 0.376, 1.369e8, 0.2307, 1.104e16)
  best <- drop1(general, data = data)$loglik[1]
  expect_lt(best - loglik(general)(data, par), qchisq(0.95, 1) / 2)
  expect_gt(likelihood_interval(general, data, 1, "shape")$upper, par[1])
})

test_that("the interval for an exponential rate matches its closed form", {
  data <- data.frame(t = c(3, 5, 9, 10), x1 = c(TRUE, TRUE, TRUE, FALSE),
                     omega = c("exact", "exact", "exact", "right"))
  # 3 failures in 27 units of time
  deviance <- function(rate) 2 * (3 * log(3 / 27 / rate) - 3 + 27 * rate)
  root <- function(range) {
    uniroot(function(r) deviance(r) - qchisq(0.95, 1), range, tol = 1e-12)$root
  }
  interval <- likelihood_interval(exp_series_md_c1_c2_c3(), data)
  expect_equal(interval$quantity, c("rate", "mean"))
  expect_equal(c(interval$lower[1], interval$upper[1]),
               c(root(c(1e-4, 3 / 27)), root(c(3 / 27, 1))), tolerance = 1e-4)
  expect_equal(interval$upper[2], 1 / interval$lower[1], tolerance = 1e-3)
})
