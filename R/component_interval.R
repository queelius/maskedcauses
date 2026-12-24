#' Profile likelihood intervals for one component
#'
#' Confidence intervals for the shape, scale and mean life of the components of a
#' masked series system. An end of an interval is `Inf`, or 0, when the data set
#' no limit.
#'
#' The interval holds every value whose profile log-likelihood is within
#' `qchisq(level, 1) / 2` of the maximum. The profile of a scale or mean life
#' does not fall to zero as the value grows. It falls to the maximum of a system
#' without that component. If the data are nearly as well explained without the
#' component, no value is large enough to be ruled out, and the upper limit is
#' `Inf`. This is decided by refitting without the component, as
#' [drop1()][drop1.wei_series_md_c1_c2_c3()] does, not by following the profile
#' outwards, which can report a false limit.
#'
#' In the general Weibull model the same holds for the shape, on both sides: any
#' shape fits well if the scale is huge. The interval for the shape is then all of
#' `(0, Inf)`. Limits that are finite can still be too far out to be useful,
#' because a Weibull distribution with a small shape has a very long tail. Limits
#' above about 1e308 are also returned as `Inf`.
#'
#' Wald intervals, such as [confint()] gives for a fit, are always finite. In
#' this model that is a fault. Some data sets cannot tell a component that seldom
#' fails from one that never does, and an interval that is finite for every data
#' set must then have poor coverage for some systems. This follows from general
#' results of Gleser and Hwang (1987) and Dufour (1997). Flehinger, Reiser and
#' Yashchin (2002) fitted Weibull models to masked data by maximum likelihood.
#'
#' The level is approximate. It rests on the chi-squared distribution of the
#' likelihood ratio in large samples.
#'
#' Each limit takes many refits. In the general Weibull model with left-censored
#' or interval-censored rows, one quantity of one component usually takes from a
#' few seconds to half a minute. A handful of distinct rows can take minutes,
#' because the likelihood is then nearly flat.
#'
#' With left-censored rows the upper limit of a scale or mean life can be `Inf`
#' even for a component that the data do need. A component with a tiny shape and a
#' huge scale either fails almost at once or never, which can explain failures
#' found at the first inspection.
#'
#' @param x likelihood model object, such as [wei_series_md_c1_c2_c3()]
#' @param data masked data frame, in the format described for `x`
#' @param component indices of the components; the default is all of them
#' @param quantity any of `"shape"`, `"scale"` and `"mean"`, or of `"rate"` and
#'   `"mean"` for exponential components; the default is all of them. If all
#'   components share a shape, its interval is repeated for each.
#' @param level confidence level
#' @param n_starts number of starting points for each fit
#' @param ... ignored
#' @return A data frame with one row per component and quantity, and the columns
#'   `component`, `quantity`, `estimate`, `lower` and `upper`. `estimate` is `NA`
#'   if the data do not need the component, because no maximum likelihood estimate
#'   exists. All three are `NA`, with a warning, if the likelihood is unbounded.
#' @references
#' Dufour, J.-M. (1997). Some impossibility theorems in econometrics with
#' applications to structural and dynamic models. *Econometrica*, 65(6),
#' 1365-1388. \doi{10.2307/2171740}
#'
#' Flehinger, B. J., Reiser, B. and Yashchin, E. (2002). Parametric modeling for
#' survival with competing risks and masked failure causes. *Lifetime Data
#' Analysis*, 8, 177-203. \doi{10.1023/A:1014891707936}
#'
#' Gleser, L. J. and Hwang, J. T. (1987). The nonexistence of 100(1-alpha)%
#' confidence sets of finite expected diameter in errors-in-variables and related
#' models. *Annals of Statistics*, 15(4), 1351-1362.
#' \doi{10.1214/aos/1176350597}
#' @importFrom likelihood.model likelihood_interval
#' @importFrom stats qchisq
#' @method likelihood_interval wei_series_md_c1_c2_c3
#' @export
#' @examples
#' model <- wei_series_md_c1_c2_c3()
#' likelihood_interval(model, usher_guess, component = 1)
likelihood_interval.wei_series_md_c1_c2_c3 <- function(
    x, data, component = NULL, quantity = c("shape", "scale", "mean"),
    level = 0.95, n_starts = 12, ...) {
  component_intervals(x, data, component, match.arg(quantity, several.ok = TRUE),
                      level, n_starts)
}

#' @rdname likelihood_interval.wei_series_md_c1_c2_c3
#' @method likelihood_interval wei_series_homogeneous_md_c1_c2_c3
#' @export
likelihood_interval.wei_series_homogeneous_md_c1_c2_c3 <-
  likelihood_interval.wei_series_md_c1_c2_c3

#' @rdname likelihood_interval.wei_series_md_c1_c2_c3
#' @method likelihood_interval exp_series_md_c1_c2_c3
#' @export
likelihood_interval.exp_series_md_c1_c2_c3 <- function(
    x, data, component = NULL, quantity = c("rate", "mean"),
    level = 0.95, n_starts = 12, ...) {
  component_intervals(x, data, component, match.arg(quantity, several.ok = TRUE),
                      level, n_starts)
}

component_intervals <- function(model, data, component, quantity, level,
                                n_starts) {
  if (!is.numeric(level) || length(level) != 1 || !isTRUE(level > 0 && level < 1)) {
    stop("'level' must be a number between 0 and 1")
  }
  problem <- checked_problem(model, data)
  group <- problem$shape_group
  component <- component %||% seq_along(group)
  if (!all(component %in% seq_along(group))) {
    stop("'component' must be indices of components, from 1 to ", length(group))
  }
  rows <- expand.grid(quantity = quantity, component = component,
                      stringsAsFactors = FALSE)[c("component", "quantity")]
  if (warn_if_unbounded(problem)) {
    return(cbind(rows, estimate = NA_real_, lower = NA_real_, upper = NA_real_))
  }

  fits <- fit_components(problem, n_starts)
  best <- component_parameters(problem, fits$u)
  ends <- mapply(function(j, quantity) {
    # A rate is the reciprocal of a scale
    is_rate <- quantity == "rate"
    if (is_rate) quantity <- "scale"
    estimate <- log_quantity(best, j, quantity)
    # The likelihood still rises at the end of the range of shapes
    if (quantity == "shape" && !best$moves[j]) estimate <- sign(estimate) * Inf
    shared <- quantity == "shape" && max(group) < length(group)
    if (!shared && fits$loglik - fits$without[[j]]$loglik <= 0.01) {
      estimate <- NA
    }
    limits <- profile_limits(problem, fits, j, quantity,
                             drop = qchisq(level, 1) / 2)
    exp(if (is_rate) -c(estimate, rev(limits)) else c(estimate, limits))
  }, rows$component, rows$quantity)
  cbind(rows, estimate = ends[1, ], lower = ends[2, ], upper = ends[3, ])
}
