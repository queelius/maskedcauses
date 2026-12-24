# drop1(): refits without each component, and the warning for an unbounded
# likelihood. The two published data sets are checked here as well.

general <- wei_series_md_c1_c2_c3()

# The PS/2 test, had the only failure traced to the power supply alone been
# traced to "disc drives or power supply" instead
ps2_without_diagnosis <- function() {
  data <- ibm_ps2
  data$x2[data$omega == "exact" & data$t == 16] <- TRUE
  data
}

test_that("the estimates printed by Usher (1996) are reproduced", {
  printed <- c(2.543, 15.372, 2.187, 12.540)
  mle <- fit(general)(usher_guess, par = c(1, 10, 1, 10), method = "BFGS")
  # To within the rounding of the printed values and of the paper's arithmetic
  expect_equal(unname(coef(mle)), printed, tolerance = 5e-4)
  expect_equal(loglik(general)(usher_guess, printed), -93.97765,
               tolerance = 5e-5)
})

test_that("a component is needed only if some failure calls for it", {
  as_published <- drop1(general, data = ibm_ps2)
  expect_equal(as_published$drop, c(NA, Inf, Inf, Inf))
  expect_equal(as_published$needed, c(NA, TRUE, TRUE, TRUE))

  for (model in list(general, wei_series_homogeneous_md_c1_c2_c3(),
                     exp_series_md_c1_c2_c3())) {
    what_if <- drop1(model, data = ps2_without_diagnosis())
    expect_equal(what_if$needed, c(NA, TRUE, TRUE, FALSE))
    expect_equal(what_if$drop[4], 0, tolerance = 1e-6)
  }
})

test_that("the maximum that drop1() reports is attained at every type of row", {
  set.seed(4)
  theta <- c(1.4, 100, 0.8, 150)
  data <- rdata(general)(theta, n = 40, p = 0.3, observe = observe_mixture(
    observe_right_censor(60), observe_left_censor(60), observe_periodic(20, 60)
  ))
  expect_setequal(data$omega, c("exact", "right", "left", "interval"))

  best <- drop1(general, data = data, n_starts = 3)$loglik[1]
  solution <- optim(log(theta), function(u) -loglik(general)(data, exp(u)),
                    function(u) -score(general)(data, exp(u)) * exp(u),
                    method = "BFGS")
  expect_equal(best, -solution$value, tolerance = 1e-6)
})

test_that("an inspection long after the failure does not mislead the search", {
  # The last system failed at some time after its last good inspection
  late <- function(end) {
    data <- usher_guess
    data$omega[30] <- "interval"
    data$t_upper <- replace(rep(NA_real_, 30), 30, end)
    data
  }
  for (end in c(1e6, Inf)) {
    mle <- fit(general)(late(end), par = c(2.5, 15, 2.2, 12.5), method = "BFGS")
    expect_equal(drop1(general, data = late(end))$loglik[1],
                 as.numeric(logLik(mle)), tolerance = 1e-6)
  }
})

test_that("the maximum for systems inspected only once is attained", {
  # A search that let the shapes fall towards 0 reported -6.997 here, more than
  # any parameters give
  data <- data.frame(
    t = c(20, 40, 40, 60, 60, 80, 80, 100, 100, 120, 120, 140),
    x1 = seq_len(12) %in% c(3, 6, 8, 11), x2 = seq_len(12) %in% c(4, 9, 11, 12)
  )
  data$omega <- ifelse(data$x1 | data$x2, "left", "right")
  solution <- optim(log(c(1, 100, 1, 100)),
                    function(u) -loglik(general)(data, exp(u)), method = "BFGS")
  expect_equal(drop1(general, data = data)$loglik[1], -solution$value,
               tolerance = 1e-6)
})

test_that("the likelihood is called unbounded exactly when it is", {
  failures <- function(t, sets, omega = "exact") {
    data <- data.frame(t = t, omega = omega)
    for (j in 1:2) data[[paste0("x", j)]] <- vapply(sets, function(s) j %in% s, NA)
    data
  }
  # Components that can take the likelihood to infinity in the general model
  cases <- list(
    list(failures(c(1, 2, 3), list(1, 1:2, 2)), 2L),
    list(failures(c(1, 2, 3), list(1, 2, 1:2)), integer(0)),
    list(failures(c(1, 2, 3), list(1, 1, 1:2)), 2L),
    # Only failures strictly before the last time hold a component back
    list(failures(c(1, 3, 3), list(1, 2, 1:2)), 2L),
    # A system censored at the last time does not
    list(failures(c(1, 3, 3), list(1, 2, NULL), c("exact", "exact", "right")), 2L),
    # but one censored later does
    list(failures(c(1, 3, 4), list(1, 2, NULL), c("exact", "exact", "right")),
         integer(0))
  )
  for (case in cases) {
    caught <- NULL
    result <- withCallingHandlers(
      drop1(general, data = case[[1]]),
      unbounded_likelihood = function(w) {
        caught <<- w$components
        invokeRestart("muffleWarning")
      }
    )
    expect_identical(as.integer(caught), case[[2]])
    expect_identical(is.infinite(result$loglik[1]), length(case[[2]]) > 0)
  }

  expect_warning(fit(general)(cases[[1]][[1]], c(1, 2, 1, 2)),
                 class = "unbounded_likelihood")
  # With a shared shape one earlier failure is enough
  expect_no_warning(drop1(wei_series_homogeneous_md_c1_c2_c3(),
                          data = cases[[1]][[1]]))
})
