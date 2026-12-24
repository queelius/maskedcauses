#' Does the data set need all its components?
#'
#' Refits a masked series model without each component in turn, and reports how
#' far the maximum of the log-likelihood falls. If it does not fall, the data are
#' explained just as well by a system in which that component never fails. They
#' then set no upper limit on its scale or mean life, and an estimate for it
#' means nothing, whatever a fit returns.
#'
#' A component that never fails is the limit of a component whose scale grows
#' without bound. The log-likelihood without a component can therefore never be
#' higher than with it, and if the two are equal the model has no maximum
#' likelihood estimate for that component. Optimizers do not notice this. They
#' stop somewhere on a flat stretch of the likelihood and report an estimate.
#'
#' A failure that was traced to component j alone cannot be explained without
#' component j. The log-likelihood without it is then `-Inf` and the drop is
#' `Inf`.
#'
#' Components are left out one at a time. If the data do not need component 1 and
#' do not need component 2, they may still need one of the two, for example when
#' every failure was traced only to the pair. Remove one from the data and check
#' again.
#'
#' A drop that is above the threshold but small is weak evidence that the
#' component fails at all. An upper limit on its scale or mean life at
#' confidence level `level` exists only if the drop is more than
#' `qchisq(level, 1) / 2`, which is 1.92 for 95%. See
#' [likelihood_interval()][likelihood_interval.wei_series_md_c1_c2_c3()].
#'
#' Each maximum is searched for from `n_starts` starting points spread over the
#' parameters by a fixed rule, so the result is the same on every run. With heavy
#' masking the likelihood often has several maxima. A search with few starts can
#' miss the best one and report a component as not needed when it is.
#'
#' Left-censored and interval-censored rows need numerical integration in the
#' general Weibull model. A few dozen of them usually take seconds. A handful of
#' distinct rows can take a minute, because the likelihood is then nearly flat.
#'
#' @section Unbounded likelihoods:
#' In the general Weibull model the likelihood can grow without limit, so that no
#' maximum likelihood estimate exists for any parameter. Let \eqn{t^*} be the
#' largest recorded time, over failures and censored systems together. For exact
#' and right-censored data this happens if and only if some system failed exactly
#' at \eqn{t^*} and its candidate set contains a component j such that no failure
#' before \eqn{t^*} has the candidate set \eqn{\{j\}}. The scale of component j
#' can then be put at \eqn{t^*} while its shape grows. Its hazard at \eqn{t^*}
#' grows with the shape and no other system pays for it. Ties at \eqn{t^*} do not
#' matter, and neither do systems censored exactly at \eqn{t^*}. So this mostly
#' concerns studies in which every system was watched until it failed.
#'
#' The function then gives a warning of class `"unbounded_likelihood"` and
#' returns missing drops, and [fit()] on the general Weibull model gives the same
#' warning. There are two ways out. Fit
#' [wei_series_homogeneous_md_c1_c2_c3()], in which all components share a shape:
#' its likelihood is bounded as soon as one failure came before the last recorded
#' time. Or record failure times as the intervals they were rounded to, with
#' `omega = "interval"`: a likelihood made of probabilities cannot exceed 1.
#'
#' If the data also have left-censored or interval-censored rows, those rows
#' count as failures before \eqn{t^*} when they end before it, and \eqn{t^*} is
#' the largest time any system is known to have survived. The rule can then give a
#' false alarm in one case, an interval that starts exactly at \eqn{t^*}.
#'
#' @param object likelihood model object, such as
#'   [wei_series_md_c1_c2_c3()]
#' @param scope indices of the components to leave out, one at a time. The
#'   default is every component.
#' @param data masked data frame, in the format described for `object`
#' @param n_starts number of starting points for each fit
#' @param threshold the data are said to need a component if the log-likelihood
#'   drops by more than this without it
#' @param ... ignored
#' @return A data frame of class `"component_check"` with one row for the full
#'   system (`<none>`) and one for each component left out. `loglik` is the
#'   maximum of the log-likelihood, `drop` is how far it lies below that of the
#'   full system, and `needed` is `TRUE` if `drop` is above `threshold`. `drop`
#'   and `needed` are missing if the likelihood is unbounded.
#' @references
#' Usher, J. S. (1996). Weibull component reliability-prediction in the presence
#' of masked data. *IEEE Transactions on Reliability*, 45(2), 229-232.
#' \doi{10.1109/24.510806}. It gives the working rule that each component needs
#' at least two failures of known cause.
#' @seealso [likelihood_interval()][likelihood_interval.wei_series_md_c1_c2_c3()]
#'   for the limits the data do set
#' @importFrom stats drop1
#' @method drop1 wei_series_md_c1_c2_c3
#' @export
#' @examples
#' # One failure was traced to the power supply (component 3) alone, so the data
#' # need every component
#' model <- wei_series_md_c1_c2_c3()
#' drop1(model, data = ibm_ps2)
#'
#' # Had that failure been traced only to "disc drives or power supply", nothing
#' # would show that the power supply ever fails
#' what_if <- ibm_ps2
#' what_if$x2[what_if$t == 16] <- TRUE
#' drop1(model, data = what_if)
drop1.wei_series_md_c1_c2_c3 <- function(object, scope, data, n_starts = 12,
                                         threshold = 0.01, ...) {
  problem <- checked_problem(object, data)
  components <- seq_along(problem$shape_group)
  if (missing(scope)) scope <- components
  if (!all(scope %in% components)) {
    stop("'scope' must be indices of components, from 1 to ", max(components))
  }

  if (warn_if_unbounded(problem)) {
    loglik <- c(Inf, rep(NA, length(scope)))
  } else {
    fits <- fit_components(problem, n_starts)
    loglik <- c(fits$loglik,
                vapply(fits$without[scope], `[[`, numeric(1), "loglik"))
  }
  drop <- c(NA, loglik[1] - loglik[-1])
  structure(
    data.frame(loglik = loglik, drop = drop, needed = drop > threshold,
               row.names = c("<none>", paste("component", scope))),
    threshold = threshold,
    class = c("component_check", "data.frame")
  )
}

#' @rdname drop1.wei_series_md_c1_c2_c3
#' @method drop1 wei_series_homogeneous_md_c1_c2_c3
#' @export
drop1.wei_series_homogeneous_md_c1_c2_c3 <- drop1.wei_series_md_c1_c2_c3

#' @rdname drop1.wei_series_md_c1_c2_c3
#' @method drop1 exp_series_md_c1_c2_c3
#' @export
drop1.exp_series_md_c1_c2_c3 <- drop1.wei_series_md_c1_c2_c3

#' Print a component check
#'
#' @param x result of [drop1()][drop1.wei_series_md_c1_c2_c3()]
#' @param ... passed to [print.data.frame()]
#' @return `x`, invisibly
#' @export
print.component_check <- function(x, ...) {
  cat("Fits without each component\n\n")
  print.data.frame(x, ...)
  spare <- rownames(x)[which(!x$needed)]
  cat("\n")
  if (x$loglik[1] == Inf) {
    cat("The likelihood is unbounded. There is nothing to compare.\n")
  } else if (x$loglik[1] == -Inf) {
    cat("No system with these components can produce these data.\n",
        "Check the recorded times and candidate sets.\n", sep = "")
  } else if (length(spare) == 0) {
    cat("Every component is needed.\n")
  } else {
    cat(sprintf("The data do not need %s.\n", spare), sep = "")
    cat(sprintf("Without it the log-likelihood falls by no more than %s.\n",
                format(attr(x, "threshold"))))
    if (length(spare) > 1) {
      cat("This is about leaving out one of them, not all.\n")
    }
  }
  invisible(x)
}

# Masked data that the search functions can use
checked_problem <- function(model, data) {
  problem <- component_problem(model, data)
  if (length(problem$weight) == 0) stop("no system was observed for any time")
  if (any(problem$lower < 0) || any(problem$upper <= 0)) {
    stop("recorded failure times must be positive")
  }
  if (any(problem$lower == Inf)) stop("recorded times must be finite")
  problem
}

#' Fit the general Weibull series model
#'
#' Fits with the solver of [likelihood.model::fit.likelihood_model()], and warns
#' if the likelihood has no maximum. The solver itself cannot tell. It may stop at
#' a local maximum, or on the way up, and report convergence.
#'
#' @param object likelihood model object from [wei_series_md_c1_c2_c3()]
#' @param ... passed on to [likelihood.model::fit.likelihood_model()]
#' @return a function of the data, the starting values and further solver
#'   arguments that returns a `fisher_mle` object
#' @seealso [drop1()][drop1.wei_series_md_c1_c2_c3()] for when the likelihood is
#'   unbounded, and for estimates that mean nothing although it is bounded
#' @method fit wei_series_md_c1_c2_c3
#' @export
#' @examples
#' model <- wei_series_md_c1_c2_c3()
#' mle <- fit(model)(usher_guess, par = c(2, 15, 2, 15), method = "BFGS")
#' coef(mle)
fit.wei_series_md_c1_c2_c3 <- function(object, ...) {
  solver <- NextMethod()
  function(df, par, ...) {
    columns <- names(extract_model_defaults(object))
    renamed <- list(...)
    renamed <- renamed[intersect(names(renamed), columns)]
    model <- object
    model[names(renamed)] <- renamed
    warn_if_unbounded(component_problem(model, df))
    solver(df, par, ...)
  }
}
