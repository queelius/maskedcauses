#!/usr/bin/env Rscript
# Simulate the power study shown in the model_selection vignette.
# Run from the maskedcauses package root:
#   Rscript vignettes/generate_model_selection_data.R
#
# Fitting 1200 data sets through fit() takes about a day of CPU time, so the
# three models are fitted here with a vectorised log-likelihood and its
# gradient. Every maximum is then checked against the package: loglik() must
# return the same value there, and score() must be zero to within a small
# fraction of a standard error.

library(maskedcauses)
library(parallel)

m <- 5
base_k <- 1.5
base_scales <- c(300, 400, 500, 600, 700)
cv_levels <- c(0, 0.05, 0.10, 0.20, 0.30, 0.50)
n_reps <- 200
n_obs <- 500
p_mask <- 0.2
alpha <- 0.05
n_random_starts <- 6
ncores <- as.integer(Sys.getenv("MC_CORES", "4"))

# Fixed offsets: mean 0, sd 1
offsets <- c(-2, -1, 0, 1, 2)
offsets <- offsets / sd(offsets)

# Right-censoring time (based on homogeneous baseline at CV = 0)
beta_sys <- wei_series_system_scale(base_k, base_scales)
tau <- qweibull(0.8, shape = base_k, scale = beta_sys)

gen_het <- rdata(wei_series_md_c1_c2_c3())

# The three models share one likelihood in (log shapes, log scales) and differ
# only in how their free parameters map to it. `expand` gives the shapes and
# scales; `reduce` turns the full gradient into the gradient for the free
# parameters; `natural` gives the parameters the package's functions expect.
models <- list(
  exp = list(
    np = m,
    expand = function(p) list(shape = rep(0, m), scale = p),
    reduce = function(g) g$scale,
    natural = function(p) exp(-p),
    model = exp_series_md_c1_c2_c3()
  ),
  hom = list(
    np = m + 1,
    expand = function(p) list(shape = rep(p[1], m), scale = p[-1]),
    reduce = function(g) c(sum(g$shape), g$scale),
    natural = function(p) exp(p),
    model = wei_series_homogeneous_md_c1_c2_c3()
  ),
  het = list(
    np = 2 * m,
    expand = function(p) list(shape = p[1:m], scale = p[m + 1:m]),
    reduce = function(g) c(g$shape, g$scale),
    natural = function(p) as.numeric(rbind(exp(p[1:m]), exp(p[m + 1:m]))),
    model = wei_series_md_c1_c2_c3()
  )
)

# Log-likelihood and gradient for exact and right-censored rows
make_likelihood <- function(df) {
  log_t <- log(df$t)
  exact <- df$omega == "exact"
  cand <- as.matrix(df[exact, paste0("x", 1:m)])

  function(log_shape, log_scale) {
    shape <- exp(log_shape)
    log_cum <- sweep(outer(log_t, log_scale, "-"), 2, shape, "*")
    cum_haz <- exp(log_cum)
    # from log_cum, because log(cum_haz) is -Inf where cum_haz underflows
    cum_log_cum <- colSums(cum_haz * log_cum)
    log_cum <- log_cum[exact, , drop = FALSE]
    # log(t * hazard), with components outside the candidate set removed
    log_haz <- sweep(log_cum, 2, log_shape, "+")
    log_haz[!cand] <- -Inf
    top <- apply(log_haz, 1, max)
    share <- exp(log_haz - top)
    total <- rowSums(share)
    share <- share / total

    list(
      value = sum(top + log(total) - log_t[exact]) - sum(cum_haz),
      shape = colSums(share * (1 + log_cum)) - cum_log_cum,
      scale = shape * (colSums(cum_haz) - colSums(share))
    )
  }
}

# How far a point is from the maximum, in standard errors, for a surface with
# this gradient and information. A component that is never the only suspect can
# get a hazard of zero in the best fit. Its shape and scale then have no finite
# estimate and the surface is flat in that direction, so only a negligible slope
# is asked for there.
distance <- function(gradient, info) {
  e <- eigen(info, symmetric = TRUE)
  slope <- drop(crossprod(e$vectors, gradient))
  flat <- e$values < 1e-8 * e$values[1]
  if (any(e$values < -1e-8 * e$values[1]) || any(abs(slope[flat]) > 1e-4)) {
    return(Inf)
  }
  sqrt(sum(slope[!flat]^2 / e$values[!flat]))
}

# Best of several starts, with a check that it is a maximum
maximise <- function(lik, spec, starts) {
  value <- function(p) {
    u <- spec$expand(p)
    lik(u$shape, u$scale)$value
  }
  gradient <- function(p) {
    u <- spec$expand(p)
    spec$reduce(lik(u$shape, u$scale))
  }
  runs <- lapply(starts, function(s) {
    tryCatch(
      nlminb(s, function(p) -value(p), function(p) -gradient(p),
             control = list(iter.max = 1000, eval.max = 2000, rel.tol = 1e-13)),
      error = function(e) NULL
    )
  })
  runs <- Filter(function(r) !is.null(r) && is.finite(r$objective), runs)
  values <- -vapply(runs, `[[`, numeric(1), "objective")
  par <- runs[[which.max(values)]]$par

  info <- -numDeriv::jacobian(gradient, par)
  info <- (info + t(info)) / 2
  curvature <- eigen(info, symmetric = TRUE, only.values = TRUE)$values
  list(
    par = par, value = max(values), info = info,
    error = distance(gradient(par), info),
    flat = min(curvature) < 1e-8 * max(curvature),
    starts_agree = mean(values > max(values) - 1e-4)
  )
}

run_one <- function(task) {
  shapes <- base_k * (1 + task$cv * offsets)
  set.seed(task$seed)
  df <- gen_het(as.numeric(rbind(shapes, base_scales)), n = n_obs, p = p_mask,
                observe = observe_right_censor(tau = tau))
  lik <- make_likelihood(df)

  log_true <- list(shape = log(shapes), scale = log(base_scales))
  jitter <- function(p) {
    lapply(seq_len(n_random_starts), function(i) p + rnorm(length(p), sd = 0.5))
  }

  # Each larger model also starts from the fit of the model nested in it
  fits <- list()
  exp_start <- rep(log(500), m)
  fits$exp <- maximise(lik, models$exp, c(list(exp_start), jitter(exp_start)))
  hom_start <- c(0, fits$exp$par)
  fits$hom <- maximise(
    lik, models$hom,
    c(list(hom_start, c(log(base_k), log_true$scale)), jitter(hom_start))
  )
  het_start <- c(rep(fits$hom$par[1], m), fits$hom$par[-1])
  fits$het <- maximise(
    lik, models$het,
    c(list(het_start, unlist(log_true)), jitter(het_start))
  )

  # What the package says at each of these estimates
  check <- vapply(names(models), function(name) {
    spec <- models[[name]]
    fit <- fits[[name]]
    par <- spec$natural(fit$par)
    # score with respect to the log parameters, in the package's order
    s <- score(spec$model)(df, par) * par
    if (name == "exp") s <- -s
    if (name == "het") s <- s[c(seq(1, 2 * m, 2), seq(2, 2 * m, 2))]
    c(loglik = abs(loglik(spec$model)(df, par) - fit$value),
      score = distance(s, fit$info))
  }, numeric(2))

  ll <- vapply(fits, `[[`, numeric(1), "value")
  np <- vapply(models, `[[`, numeric(1), "np")
  aic <- -2 * ll + 2 * np
  bic <- -2 * ll + log(n_obs) * np
  p_value <- pchisq(2 * diff(ll), df = diff(np), lower.tail = FALSE)

  data.frame(
    cv = task$cv, rep = task$r, seed = task$seed,
    reject_het_vs_hom = p_value[["het"]] < alpha,
    reject_hom_vs_exp = p_value[["hom"]] < alpha,
    ll_exp = ll[["exp"]], ll_hom = ll[["hom"]], ll_het = ll[["het"]],
    aic_exp = aic[["exp"]], aic_hom = aic[["hom"]], aic_het = aic[["het"]],
    bic_exp = bic[["exp"]], bic_hom = bic[["hom"]], bic_het = bic[["het"]],
    converged_all = all(vapply(fits, `[[`, numeric(1), "error") < 1e-3) &&
      all(check["score", ] < 1e-3) && all(check["loglik", ] < 1e-6),
    starts_agree = fits$het$starts_agree,
    flat_het = fits$het$flat,
    max_error = max(vapply(fits, `[[`, numeric(1), "error"), check["score", ]),
    max_loglik_diff = max(check["loglik", ])
  )
}

# One seed per data set, so any of them can be drawn again on its own
set.seed(42)
tasks <- list()
for (cv in cv_levels) {
  for (r in seq_len(n_reps)) {
    tasks[[length(tasks) + 1]] <-
      list(cv = cv, r = r, seed = sample.int(1e8, 1))
  }
}

cat(sprintf("Running %d tasks on %d cores...\n", length(tasks), ncores))
t_start <- proc.time()
results <- mclapply(tasks, function(task) try(run_one(task), silent = TRUE),
                    mc.cores = ncores, mc.preschedule = FALSE)
failed <- which(!vapply(results, is.data.frame, logical(1)))
if (length(failed) > 0) {
  stop("tasks failed: ", paste(failed, collapse = ", "), "\n",
       paste(unique(unlist(results[failed])), collapse = ""))
}
power_study <- do.call(rbind, results)

mc_data <- list(
  power_study = power_study,
  config = list(m = m, n = n_obs, p = p_mask, tau = tau,
                n_reps = n_reps, alpha = alpha,
                base_k = base_k, base_scales = base_scales,
                offsets = offsets)
)
saveRDS(mc_data, "vignettes/precomputed_model_selection.rds")

cat(sprintf("Done in %.1f minutes\n",
            (proc.time() - t_start)[["elapsed"]] / 60))
cat(sprintf("Replicates at a checked maximum: %d of %d\n",
            sum(power_study$converged_all), nrow(power_study)))
cat(sprintf("Largest distance: %.1e standard errors; log-likelihood: %.1e\n",
            max(power_study$max_error), max(power_study$max_loglik_diff)))
cat(sprintf("Fits that give a component no failures: %d\n",
            sum(power_study$flat_het)))
print(aggregate(cbind(reject_het_vs_hom, reject_hom_vs_exp) ~ cv,
                power_study, mean))
