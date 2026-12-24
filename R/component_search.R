# Finding the maximum of a masked series likelihood when a component may vanish.
# drop1() and likelihood_interval() are built on these functions.
#
# All three models are series of Weibull components, so one likelihood serves
# them: shapes are fixed at 1, shared, or free (`shape_group`). Repeated rows are
# counted once with a weight.
#
# The search vector `u` holds the log shapes (one per shape parameter), then one
# number per component: the square root of its count, the number of failures the
# model expects from that component over the recorded times, the sum of
# (t / scale)^shape. A count is much less tied to the shape than the scale is. The
# count of a component that never fails goes to zero, and the square root lets
# the search get there in a few steps, where a log scale would run off to
# infinity. A search cannot leave zero again by itself, so wake_component() looks
# for a component that would help.

#' Which components share a shape parameter
#'
#' @param model likelihood model object
#' @param m number of components
#' @return integer vector with one entry per component: the shape parameter it
#'   uses, or 0 for a shape fixed at 1
#' @noRd
shape_group <- function(model, m) UseMethod("shape_group")

#' @export
shape_group.exp_series_md_c1_c2_c3 <- function(model, m) integer(m)

#' @export
shape_group.wei_series_homogeneous_md_c1_c2_c3 <- function(model, m) rep(1L, m)

#' @export
shape_group.wei_series_md_c1_c2_c3 <- function(model, m) seq_len(m)


#' Prepare masked data for the search functions
#'
#' @param model likelihood model object
#' @param data masked data frame
#' @return list with one entry per distinct row: `lower` (a time the system is
#'   known to have survived), `upper` (a time by which it is known to have
#'   failed, or `Inf`), `exact`, `failed`, `log_time` (log of a typical time for
#'   the row, which sets the scale of the search), `weight` (number of rows) and
#'   `cand` (candidate sets), together with `log_end` (log of the largest finite
#'   time in the data), `cap` (the largest log shape and log scale the search may
#'   use) and `shape_group`
#' @noRd
component_problem <- function(model, data) {
  defaults <- extract_model_defaults(model)
  d <- extract_model_data(data, defaults$lifetime, defaults$omega,
                          defaults$candset, defaults$lifetime_upper)
  exact <- d$omega == "exact"
  lower <- ifelse(d$omega == "left", 0, d$t)
  upper <- ifelse(d$omega == "right", Inf, d$t)
  interval <- d$omega == "interval"
  upper[interval] <- d$t_upper[interval]
  if (anyNA(c(lower, upper))) stop("recorded times must not be missing")
  if (any(lower < 0)) stop("recorded times must not be negative")

  failed <- d$omega != "right"

  # A late inspection says little about when the system failed. Its time counts
  # only up to the longest time that any system is known to have survived.
  reach <- max(lower, 0)
  if (reach == 0) reach <- min(upper)
  if (reach == Inf) reach <- 1
  time <- ifelse(failed, pmin(upper, reach), lower)

  cand <- unname(d$C)
  cand[!failed, ] <- FALSE
  key <- do.call(paste, c(
    list(match(lower, lower), match(upper, upper), d$omega), as.data.frame(cand)
  ))
  # A unit watched for no time at all says nothing
  first <- which(!duplicated(key) & (failed | lower > 0))
  recorded <- c(lower, upper)
  # The integrals for left and interval rows need a scale that a double can hold,
  # and fail for shapes above about 1e6. Exact and right rows have no such limits,
  # but all rows must see the same parameters.
  integrated <- any(failed & !exact)
  list(
    lower = lower[first], upper = upper[first], exact = exact[first],
    failed = failed[first], log_time = log(time)[first],
    weight = as.numeric(table(factor(key, levels = key[first]))),
    cand = cand[first, , drop = FALSE],
    log_end = log(max(recorded[is.finite(recorded)])),
    cap = if (integrated) c(shape = log(1e5), scale = 690) else c(shape = Inf, scale = Inf),
    shape_group = shape_group(model, d$m)
  )
}


#' Components that make the likelihood unbounded
#'
#' See the section on unbounded likelihoods in [drop1.wei_series_md_c1_c2_c3()].
#'
#' @param problem result of `component_problem()`
#' @return indices of the components whose shape can grow without limit and take
#'   the likelihood with it; none if the likelihood is bounded
#' @noRd
unbounded_components <- function(problem) {
  group <- problem$shape_group
  last <- max(problem$lower)
  at_last <- problem$exact & problem$lower == last
  if (!any(at_last) || all(group == 0)) return(integer(0))
  named <- which(colSums(problem$cand[at_last, , drop = FALSE]) > 0)

  # A failure before the last time holds back the shape of the only component
  # that can explain it. With one shape for all, any earlier failure does.
  earlier <- problem$upper < last
  if (max(group) < length(group)) {
    return(if (any(earlier)) integer(0) else named)
  }
  alone <- earlier & rowSums(problem$cand) == 1
  named[colSums(problem$cand[alone, named, drop = FALSE]) == 0]
}

#' Warn if the likelihood has no maximum
#'
#' @param problem result of `component_problem()`
#' @return `TRUE` if the likelihood is unbounded, invisibly
#' @noRd
warn_if_unbounded <- function(problem) {
  components <- unbounded_components(problem)
  if (length(components) == 0) return(invisible(FALSE))
  warning(warningCondition(
    paste0(
      "The likelihood has no maximum. The last recorded time, ",
      format(max(problem$lower)), ", is a failure that component ",
      paste(components, collapse = " or "), " may have caused, and nothing ",
      "stops the shape of that component from growing without limit. ",
      "Estimates from these data are not maximum likelihood estimates. See the ",
      "section on unbounded likelihoods in ?drop1.wei_series_md_c1_c2_c3."
    ),
    class = "unbounded_likelihood", components = components
  ))
  invisible(TRUE)
}


#' Remove one component from a problem
#'
#' @param problem result of `component_problem()`
#' @param j component index
#' @return the problem for the system in which component `j` never fails
#' @noRd
drop_component <- function(problem, j) {
  problem$cand <- problem$cand[, -j, drop = FALSE]
  group <- problem$shape_group[-j]
  problem$shape_group <- if (any(group > 0)) match(group, unique(group)) else group
  problem
}


#' Log-likelihood and its gradient in log shapes and log scales
#'
#' @param problem result of `component_problem()`
#' @param log_shape,log_scale vectors with one entry per component
#' @return list with `value` and the gradients `d_shape` and `d_scale`. Where the
#'   value is so low that a step along the gradient could overflow, `value` is
#'   `-Inf`, which makes a search turn back.
#' @noRd
component_loglik <- function(problem, log_shape, log_scale) {
  shape <- exp(log_shape)
  point <- problem$exact | !problem$failed
  exact <- which(problem$exact)

  # Weighted cumulative hazards, w * (t / scale)^shape
  rows <- length(problem$lower)
  log_cum <- outer(log(problem$lower), log_scale, "-") * rep(shape, each = rows)
  cum <- exp(log_cum) * (problem$weight * point)
  slope <- cum * log_cum
  slope[cum == 0] <- 0
  value <- -sum(cum)
  if (!isTRUE(value > -1e100)) return(list(value = -Inf))
  d_shape <- -colSums(slope)
  d_scale <- colSums(cum) * shape

  if (length(exact) > 0) {
    log_cum <- log_cum[exact, , drop = FALSE]
    log_h <- log_cum + rep(log_shape, each = length(exact)) -
      log(problem$lower[exact])
    log_h[!problem$cand[exact, ]] <- -Inf
    top <- log_h[cbind(seq_along(exact), max.col(log_h, "first"))]
    if (!all(is.finite(top))) return(list(value = -Inf))
    share <- exp(log_h - top)
    total <- rowSums(share)
    weight <- problem$weight[exact]
    value <- value + sum(weight * (top + log(total)))
    share <- share / total * weight
    slope <- share * log_cum
    slope[share == 0] <- 0
    d_shape <- d_shape + colSums(share + slope)
    d_scale <- d_scale - colSums(share) * shape
  }

  if (!all(point)) {
    window <- window_loglik(problem, which(!point), shape, log_scale)
    value <- value + window$value
    d_shape <- d_shape + window$d_shape
    d_scale <- d_scale + window$d_scale
  }
  list(value = value, d_shape = d_shape, d_scale = d_scale)
}


# Nodes and weights of the 12-point Gauss-Legendre rule on (-1, 1)
gauss_legendre <- local({
  k <- 1:11
  jacobi <- matrix(0, 12, 12)
  jacobi[cbind(k, k + 1)] <- jacobi[cbind(k + 1, k)] <- k / sqrt(4 * k^2 - 1)
  e <- eigen(jacobi, symmetric = TRUE)
  list(node = e$values, weight = 2 * e$vectors[1, ]^2)
})

#' Log-likelihood and gradient of left-censored and interval-censored rows
#'
#' The same probabilities as [wei_series_prob()], for all rows at once. In log
#' time the density of a failure from component j is k_j H_j S, where H_j is the
#' cumulative hazard exp(k_j (x - log scale_j)). It changes quickly only near
#' log scale_j, where S falls, and at the ends of a row's window, over distances
#' of order 1 / k_j. The panels are cut finely there. They are shared by all
#' rows, so each function is evaluated once per node.
#'
#' @param problem result of `component_problem()`
#' @param rows indices of the rows
#' @param shape,log_scale vectors with one entry per component
#' @return as `component_loglik()`
#' @noRd
window_loglik <- function(problem, rows, shape, log_scale) {
  m <- length(shape)
  impossible <- list(value = -Inf, d_shape = numeric(m), d_scale = numeric(m))
  start <- log(problem$lower[rows])
  # Survival is zero in floating point once a cumulative hazard passes 750
  end <- pmin(log(problem$upper[rows]), min(log_scale + log(750) / shape))
  if (!all(end > start)) return(impossible)

  # A row that starts at time 0 starts where every component is still negligible,
  # next to its own probability of failing by the end
  zero <- start == -Inf
  if (any(zero)) {
    onset <- outer(end[zero], log_scale, pmin) - rep(37 / shape, each = sum(zero))
    start[zero] <- do.call(pmin, as.data.frame(onset))
  }

  onset <- c(-37, -24, -16, -11, -8, -6, -4.5, -3, -2, -1, 0, 0.7, 1.3, 1.9, 2.5,
             3.1, 3.7, 4.4, 5.2, 6)
  before <- c(-24, -16, -11, -8, -5.5, -3.5, -1.7)
  after <- c(1.5, 4, 9, 18, 37)
  last <- unique(end)
  first <- unique(start)
  cuts <- lapply(seq_len(m), function(j) {
    # Between -3 and 1 the cuts around log scale_j are fine enough for the ends
    early <- last[shape[j] * (last - log_scale[j]) < -3]
    hazard <- exp(shape[j] * (first - log_scale[j]))
    late <- hazard > 1
    c(log_scale[j] + onset / shape[j], outer(before / shape[j], early, "+"),
      outer(after / shape[j], hazard[late], "/") + rep(first[late], each = length(after)))
  })
  cuts <- unlist(cuts)
  cuts <- sort(unique(c(first, last, cuts[cuts > min(first) & cuts < max(last)])))
  n <- length(cuts) - 1
  half <- diff(cuts) / 2
  nodes <- length(gauss_legendre$node)
  x <- rep(cuts[-1] - half, each = nodes) + as.vector(outer(gauss_legendre$node, half))

  y <- outer(x, log_scale, "-") * rep(shape, each = length(x))
  cum <- exp(y)
  mass <- cum * (exp(-rowSums(cum)) * as.vector(outer(gauss_legendre$weight, half))) *
    rep(shape, each = length(x))

  # Sum over the nodes in each row's window
  inside <- (outer(start, cuts[-(n + 1)], "<=") & outer(end, cuts[-1], ">=")) + 0
  over_window <- function(f) inside %*% colSums(array(f, c(nodes, n, NCOL(f))))
  cand <- problem$cand[rows, , drop = FALSE]
  cause <- over_window(mass)
  prob <- rowSums(cause * cand)
  if (!all(prob > 0)) return(impossible)

  weight <- problem$weight[rows] / prob
  tilt <- over_window(mass * y)
  d_shape <- d_scale <- numeric(m)
  for (j in seq_len(m)) {
    lost <- mass * cum[, j]
    d_shape[j] <- sum(weight * (cand[, j] * (cause[, j] + tilt[, j]) -
                                  rowSums(over_window(lost * y[, j]) * cand)))
    d_scale[j] <- shape[j] * sum(weight * (rowSums(over_window(lost) * cand) -
                                             cand[, j] * cause[, j]))
  }
  list(value = sum(problem$weight[rows] * log(prob)), d_shape = d_shape,
       d_scale = d_scale)
}


#' Hold one quantity of one component fixed during a search
#'
#' @param problem result of `component_problem()`
#' @param j component index
#' @param quantity `"shape"`, `"scale"` or `"mean"`
#' @param value the fixed value, on the log scale
#' @return list with these values and `index`, the element of the search vector
#'   that is then no longer free
#' @noRd
pin_quantity <- function(problem, j, quantity, value) {
  group <- problem$shape_group
  list(j = j, quantity = quantity, value = value,
       index = if (quantity == "shape") group[j] else max(group) + j)
}


#' Turn a search vector into component parameters
#'
#' @param problem result of `component_problem()`
#' @param u search vector
#' @param pin `NULL` or a result of `pin_quantity()`
#' @return list with `log_shape`, `log_scale`, the derivative `scale_slope` of
#'   each log scale in its log shape, `moves` (a list of two logical vectors:
#'   which shapes and scales are below their cap and so respond to `u`), and `u`
#'   with the pinned element filled in
#' @noRd
component_parameters <- function(problem, u, pin = NULL) {
  group <- problem$shape_group
  if (!is.null(pin) && pin$quantity == "shape") u[pin$index] <- pin$value
  log_shape <- pmin(c(0, u)[group + 1], problem$cap[["shape"]])
  shape <- exp(log_shape)

  # log of the sum of w * t^shape, and the mean of log(t) under those weights
  last_time <- max(problem$log_time)
  terms <- exp(outer(problem$log_time - last_time, shape)) * problem$weight
  total <- colSums(terms)
  log_total <- shape * last_time + log(total)
  root <- u[max(group) + seq_along(group)]
  log_scale <- (log_total - 2 * log(pmax(abs(root), 1e-100))) / shape
  scale_slope <- colSums(terms * problem$log_time) / total - log_scale

  if (!is.null(pin) && pin$quantity != "shape") {
    j <- pin$j
    mean_life <- pin$quantity == "mean"
    log_scale[j] <- pin$value - if (mean_life) log_mean_ratio(log_shape[j]) else 0
    scale_slope[j] <- if (mean_life) digamma(1 + 1 / shape[j]) / shape[j] else 0
    u[pin$index] <- exp((log_total[j] - shape[j] * log_scale[j]) / 2)
  }
  cap <- problem$cap
  moves <- list(shape = log_shape < cap[["shape"]], scale = log_scale < cap[["scale"]])
  list(log_shape = log_shape, log_scale = pmin(log_scale, cap[["scale"]]),
       scale_slope = scale_slope, moves = moves, u = u)
}

# log(mean life / scale) of a Weibull component
log_mean_ratio <- function(log_shape) lgamma(1 + exp(-log_shape))

# One quantity of component j, on the log scale
log_quantity <- function(parameters, j, quantity) {
  log_shape <- parameters$log_shape[j]
  log_scale <- parameters$log_scale[j]
  switch(quantity,
    shape = log_shape,
    scale = log_scale,
    mean = log_scale + log_mean_ratio(log_shape)
  )
}


#' Maximize a masked series likelihood from several starting points
#'
#' @param problem result of `component_problem()`
#' @param starts list of search vectors
#' @param pin `NULL` or a result of `pin_quantity()`
#' @return list with the best `loglik` found, the search vector `u` that gives
#'   it (`NULL` if no start had a finite log-likelihood), and `modes`, a list of
#'   all the distinct maxima found, each with its own `loglik` and `u`
#' @importFrom stats optim
#' @noRd
maximize_problem <- function(problem, starts, pin = NULL) {
  group <- problem$shape_group
  m <- length(group)
  if (m == 0) {
    # Nothing is left that could fail
    failed <- any(problem$failed)
    return(list(loglik = if (failed) -Inf else 0, u = numeric(0), modes = list()))
  }
  n_shapes <- max(group)
  free <- setdiff(seq_len(n_shapes + m), pin$index)
  # The first step of BFGS is as long as the gradient, which grows with the number
  # of systems. Without this scale it can throw every shape to zero.
  systems <- sum(problem$weight)
  # Evaluations with integrals are slow. The looser rule gives up about 1e-5 of the
  # log-likelihood when a shape heads for infinity, and nothing to speak of otherwise.
  effort <- if (any(problem$failed & !problem$exact)) {
    list(maxit = 500, reltol = 1e-9)
  } else {
    list(maxit = 1000, reltol = 1e-12)
  }

  last <- NULL
  evaluate <- function(v) {
    if (!identical(v, last$v)) {
      u <- numeric(n_shapes + m)
      u[free] <- v
      at <- component_parameters(problem, u, pin)
      last <<- c(list(v = v), at,
                 component_loglik(problem, at$log_shape, at$log_scale))
    }
    last
  }
  gradient <- function(v) {
    at <- evaluate(v)
    d_scale <- at$d_scale * at$moves$scale
    by_shape <- (at$d_shape + d_scale * at$scale_slope) * at$moves$shape
    root <- at$u[n_shapes + seq_len(m)]
    by_root <- ifelse(root == 0, 0, -2 * d_scale / exp(at$log_shape) / root)
    g <- c(vapply(seq_len(n_shapes), function(s) sum(by_shape[group == s]),
                  numeric(1)), by_root)
    # The shape of an idle component has a gradient like 1e-160. BFGS divides by
    # products of such numbers, which underflow.
    g[abs(g) < 1e-50] <- 0
    -g[free]
  }

  climb <- function(u) {
    v <- u[free]
    if (length(v) > 0) {
      # A search that breaks down costs one starting point, not the whole result
      v <- tryCatch(
        optim(v, function(v) -evaluate(v)$value, gradient, method = "BFGS",
              control = c(effort, fnscale = systems))$par,
        error = function(e) v
      )
    }
    evaluate(v)
  }

  modes <- list()
  for (start in starts) {
    if (!is.finite(evaluate(start[free])$value)) next
    at <- climb(start)
    for (i in seq_len(m)) {
      awake <- wake_component(problem, at, pin)
      if (is.null(awake)) break
      higher <- climb(awake)
      if (!isTRUE(higher$value > at$value + 1e-9)) break
      at <- higher
    }
    known <- vapply(modes, function(mode) abs(mode$loglik - at$value) < 1e-3,
                    logical(1))
    if (!any(known)) modes <- c(modes, list(list(loglik = at$value, u = at$u)))
    else if (at$value > modes[[which(known)[1]]]$loglik) {
      modes[[which(known)[1]]] <- list(loglik = at$value, u = at$u)
    }
  }
  best_mode(modes)
}


#' Find a component that never fails but would raise the likelihood if it did
#'
#' Adding hazard \eqn{b k t^{k-1}} for component j to a system in which j never
#' fails gives a log-likelihood that is concave in b. The slope at b = 0 shows
#' whether any shape k would help.
#'
#' @param problem result of `component_problem()`
#' @param at result of `component_parameters()` at the end of a search
#' @param pin `NULL` or a result of `pin_quantity()`
#' @return a search vector in which the most promising component fails now and
#'   then, or `NULL` if none would help
#' @noRd
wake_component <- function(problem, at, pin = NULL) {
  group <- problem$shape_group
  roots <- max(group) + seq_along(group)
  idle <- which(abs(at$u[roots]) < 1e-2 & !roots %in% pin$index)
  failed <- problem$failed
  if (length(idle) == 0 || !any(failed)) return(NULL)

  log_t <- problem$log_time - max(problem$log_time)
  hazard <- exp(rep(at$log_shape, each = sum(failed)) - problem$log_time[failed] +
                  outer(problem$log_time[failed], at$log_scale, "-") *
                    rep(exp(at$log_shape), each = sum(failed)))
  per_hazard <- problem$weight[failed] / exp(problem$log_time[failed]) /
    rowSums(hazard * problem$cand[failed, , drop = FALSE])

  best <- list(slope = 1e-6)
  for (j in idle) {
    fixed_shape <- max(group) < length(group) || group[j] %in% pin$index
    log_shapes <- if (fixed_shape) at$log_shape[j] else log(50) * seq(-1, 1, by = 0.08)
    # Failures explained per failure expected, less one, for each shape
    power <- exp(outer(log_t, exp(log_shapes)))
    slope <- exp(log_shapes) *
      colSums(power[failed, , drop = FALSE] * per_hazard * problem$cand[failed, j]) /
      colSums(power * problem$weight) - 1
    top <- which.max(slope)
    if (isTRUE(slope[top] > best$slope)) {
      best <- list(slope = slope[top], j = j, log_shape = log_shapes[top])
    }
  }
  if (is.null(best$j)) return(NULL)
  u <- at$u
  u[roots[best$j]] <- sqrt(0.5)
  if (group[best$j] > 0) u[group[best$j]] <- best$log_shape
  u
}

# The highest of several maxima, together with the list of them
best_mode <- function(modes) {
  if (length(modes) == 0) return(list(loglik = -Inf, u = NULL, modes = modes))
  top <- which.max(vapply(modes, `[[`, numeric(1), "loglik"))
  c(modes[[top]], list(modes = modes))
}


#' Starting points spread over the parameter space
#'
#' Every start splits the masked failures between their candidates in its own
#' proportions, draws shapes around the pooled one, and sets the scales to match.
#' The points follow a fixed low-discrepancy sequence, so results do not depend
#' on the random seed, and do not change it.
#'
#' @param problem result of `component_problem()`
#' @param n number of starting points
#' @return list of search vectors
#' @importFrom stats optimize uniroot
#' @noRd
spread_starts <- function(problem, n) {
  group <- problem$shape_group
  m <- length(group)
  if (m == 0) return(list())
  n_shapes <- max(group)
  failed <- problem$failed
  weight <- problem$weight

  # Shape of a single Weibull fitted to the system lifetimes
  pooled <- 0
  if (any(failed) && n_shapes > 0) {
    pooled <- optimize(function(log_k) {
      k <- exp(log_k)
      sum(weight[failed] * (log_k + k * problem$log_time[failed])) -
        sum(weight[failed]) * log_sum_exp(log(weight) + k * problem$log_time)
    }, log(c(0.05, 20)), maximum = TRUE)$maximum
  }

  dims <- n_shapes + m
  ratio <- uniroot(function(x) x^(dims + 1) - x - 1, c(1, 2), tol = 1e-12)$root
  lapply(seq_len(n) - 1, function(i) {
    point <- (0.5 + i * ratio^-seq_len(dims)) %% 1
    # The first start is the pooled shape with masked failures split evenly. The
    # others have shapes from 0.3 to 6 times the pooled one.
    log_shape <- if (i == 0) rep(pooled, n_shapes) else {
      pooled + log(0.3) + log(20) * point[seq_len(n_shapes)]
    }
    share <- sweep(problem$cand, 2,
                   exp(4 * (point[n_shapes + seq_len(m)] - 0.5)), "*")
    count <- colSums(weight * share / pmax(rowSums(share), 1e-300))
    c(log_shape, sqrt(pmax(count, 0.2)))
  })
}


#' Fit a system with all its components, and without each one
#'
#' @param problem result of `component_problem()`
#' @param n_starts number of starting points for each fit
#' @return list with `loglik`, `u` and `modes` for the full system, see
#'   `maximize_problem()`, and `without`, a list with the same elements for each
#'   component left out
#' @noRd
fit_components <- function(problem, n_starts) {
  m <- length(problem$shape_group)
  n_shapes <- max(problem$shape_group)
  own_shape <- n_shapes == m
  full <- maximize_problem(problem, spread_starts(problem, n_starts))

  without <- lapply(seq_len(m), function(j) {
    reduced <- drop_component(problem, j)
    if (any(problem$failed & rowSums(reduced$cand) == 0)) {
      return(best_mode(list()))
    }
    keep <- setdiff(seq_along(full$u), c(if (own_shape) j, n_shapes + j))
    maximize_problem(reduced, c(if (m > 1) list(full$u[keep]),
                                spread_starts(reduced, n_starts)))
  })

  # A component that helps a little is easy to miss from starting points where it
  # does a lot. Start again from each reduced system, with the component idle.
  for (j in seq_len(m)) {
    u <- without[[j]]$u
    if (is.null(u) || m == 1) next
    shapes <- u[seq_len(length(u) - (m - 1))]
    if (own_shape) shapes <- append(shapes, 0, j - 1)
    roots <- append(u[length(u) - (m - 1) + seq_len(m - 1)], 0, j - 1)
    full <- best_mode(c(full$modes,
                        maximize_problem(problem, list(c(shapes, roots)))$modes))
  }
  # A system without a component is a limit of the full system, which can
  # therefore always do at least as well
  full$loglik <- max(full$loglik, vapply(without, `[[`, numeric(1), "loglik"))
  c(full, list(without = without))
}


#' Profile likelihood limits of one quantity of one component
#'
#' @param problem result of `component_problem()`
#' @param fits result of `fit_components()`
#' @param j component index
#' @param quantity `"shape"`, `"scale"` or `"mean"`
#' @param drop how far the log-likelihood may fall below its maximum
#' @return vector of the lower and upper limit, both on the log scale
#' @importFrom stats uniroot
#' @noRd
profile_limits <- function(problem, fits, j, quantity, drop) {
  group <- problem$shape_group
  m <- length(group)
  n_shapes <- max(group)
  own_shape <- n_shapes == m
  cutoff <- fits$loglik - drop

  # As a scale or mean life grows without limit the component stops failing, so
  # its profile tends to the best fit without the component. A component with a
  # shape of its own can also be put out of the way at any fixed shape, by a huge
  # scale, and at any fixed scale or mean life past the last recorded time, by a
  # huge shape. There the profile is never below that value.
  limit <- fits$without[[j]]$loglik
  unlimited <- limit >= cutoff && (quantity != "shape" || own_shape)
  # With an open-ended interval there is no such time: any failure cuts it short
  last_time <- if (any(problem$failed & problem$upper == Inf)) Inf else problem$log_end
  if (quantity == "shape" && unlimited) return(c(-Inf, Inf))

  profile <- function(x, starts) {
    best <- maximize_problem(problem, starts,
                             pin_quantity(problem, j, quantity, x))
    if (own_shape && (quantity == "shape" || x > last_time)) {
      best$loglik <- max(best$loglik, limit)
    }
    best
  }
  # Every maximum above the cutoff belongs to the interval, and any maximum may be
  # the one from which the profile is best reached
  modes <- c(list(list(loglik = fits$loglik, u = fits$u)), fits$modes)
  value_at <- vapply(modes, function(mode) {
    log_quantity(component_parameters(problem, mode$u), j, quantity)
  }, numeric(1))
  above <- vapply(modes, `[[`, numeric(1), "loglik") >= cutoff
  # Is the profile high enough at x? Following the path from nearby solutions can
  # miss a better one, so "no" is accepted only after fresh starts.
  fresh <- c(lapply(modes, `[[`, "u"), if (quantity != "shape" && n_shapes > 0) {
    lapply(log(c(0.1, 0.3, 1, 3, 10, 30)), function(k) replace(fits$u, group[j], k))
  })
  try_value <- function(x, near) {
    at <- profile(x, near)
    if (at$loglik < cutoff) {
      other <- profile(x, fresh)
      if (other$loglik > at$loglik) at <- other
    }
    list(x = x, u = at$u, inside = at$loglik >= cutoff)
  }

  walk <- function(inside, direction) {
    repeat {
      # Look some way past the first value that is too low, in case the profile
      # comes back up
      outside <- NULL
      at <- inside
      step <- 0.2
      misses <- 0
      while (misses < 3) {
        if (abs(at$x) > 1e4) return(direction * Inf)
        at <- try_value(at$x + direction * step, list(at$u %||% fits$u))
        step <- 1.6 * step
        misses <- if (at$inside) 0 else misses + 1
        if (at$inside) inside <- at
        if (misses == 1) outside <- at
      }
      ends <- Filter(Negate(is.null), list(inside$u, outside$u))
      root <- uniroot(function(x) max(profile(x, ends)$loglik - cutoff, -1e3),
                      sort(c(inside$x, outside$x)), tol = 1e-4)$root
      beyond <- try_value(root + direction * 0.01, ends)
      if (!beyond$inside) return(root)
      inside <- beyond
    }
  }

  inside <- function(k) list(x = value_at[k], u = modes[[k]]$u)
  from <- inside(which(above)[which.min(value_at[above])])
  if (own_shape && unlimited) from$x <- min(from$x, last_time + 1e-6)
  lower <- walk(from, -1)
  # The profile often jumps there, and the root finder stops just short of it
  if (abs(lower - last_time) < 2e-4) lower <- last_time
  c(lower, if (unlimited) Inf else {
    walk(inside(which(above)[which.max(value_at[above])]), 1)
  })
}
