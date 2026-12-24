# Model Selection for Masked Series Systems via Likelihood Ratio Tests

## Introduction

When analyzing masked series system data, a fundamental question
precedes parameter estimation: which parametric family should we use for
the component lifetimes? The `maskedcauses` package provides three
models of increasing generality — exponential, homogeneous Weibull, and
heterogeneous Weibull — each nested in the next. This hierarchy forms a
natural scaffold for model selection via the likelihood ratio test
(LRT).

We develop a two-step testing cascade that moves top-down from the most
general model, simplifying only when the data cannot distinguish between
levels. We demonstrate the cascade on worked examples and then assess
the power of the shape heterogeneity test through Monte Carlo
simulation.

## The Weibull Nesting Chain

### Three levels of complexity

The three models form a strict nesting chain:
$$\underset{\lambda_{1},\ldots,\lambda_{m}}{\underbrace{\text{Exponential}}}\; \subset \;\underset{k,\,\beta_{1},\ldots,\beta_{m}}{\underbrace{\text{Hom. Weibull}}}\; \subset \;\underset{k_{1},\beta_{1},\ldots,k_{m},\beta_{m}}{\underbrace{\text{Het. Weibull}}}$$

| Model        | Constructor                                                                                                                       | Parameters                               |  Count  |
|--------------|-----------------------------------------------------------------------------------------------------------------------------------|------------------------------------------|:-------:|
| Exponential  | [`exp_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/exp_series_md_c1_c2_c3.md)                         | $\lambda_{1},\ldots,\lambda_{m}$         |   $m$   |
| Hom. Weibull | [`wei_series_homogeneous_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_homogeneous_md_c1_c2_c3.md) | $k,\beta_{1},\ldots,\beta_{m}$           | $m + 1$ |
| Het. Weibull | [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)                         | $k_{1},\beta_{1},\ldots,k_{m},\beta_{m}$ |  $2m$   |

### The two LRT steps

Each nesting defines a hypothesis test:

**Step 1: Shape heterogeneity.** Does the data support different shapes
for different components?
$$H_{0}:k_{1} = k_{2} = \cdots = k_{m}\quad\text{(homogeneous)}\quad\text{vs}\quad H_{1}:\text{shapes unrestricted (heterogeneous)}$$
The LRT statistic is
$\Lambda = - 2\left\lbrack \ell\left( {\widehat{\theta}}_{\text{hom}} \right) - \ell\left( {\widehat{\theta}}_{\text{het}} \right) \right\rbrack$,
which under $H_{0}$ follows $\chi_{m - 1}^{2}$ asymptotically.

**Step 2: Aging.** If the homogeneous model is retained, does the common
shape differ from 1 (exponential)?
$$H_{0}:k = 1\quad\text{(exponential)}\quad\text{vs}\quad H_{1}:k \neq 1\quad\text{(homogeneous Weibull)}$$
The LRT statistic follows $\chi_{1}^{2}$ under $H_{0}$.

### Physical interpretation

The nesting chain reflects increasing physical realism:

- **Exponential $\rightarrow$ Homogeneous Weibull** tests whether
  components *age* ($k > 1$, increasing hazard) or exhibit infant
  mortality ($k < 1$, decreasing hazard). Rejecting $k = 1$ means the
  constant-hazard assumption is inadequate.

- **Homogeneous $\rightarrow$ Heterogeneous Weibull** tests whether
  components have *different aging patterns*. Rejecting equal shapes
  indicates at least one component has a fundamentally different failure
  mechanism — for example, an electronic component with infant mortality
  alongside a bearing with wear-out.

### Top-down testing cascade

We recommend a **top-down** approach: start with the most general model
and simplify until a restriction is rejected:

1.  Fit all three models to the data.
2.  Test heterogeneous vs homogeneous. If we cannot reject $H_{0}$,
    adopt the homogeneous model.
3.  Test homogeneous vs exponential. If we cannot reject $H_{0}$, adopt
    the exponential model.

This approach controls the risk of prematurely simplifying the model.

## Worked Example: Homogeneous True Model

We generate data from a 5-component homogeneous Weibull system — the
“middle” model in the chain — and show that the LRT correctly identifies
it.

### Setup and data generation

``` r
m <- 5
theta_hom <- c(k = 1.5, beta1 = 300, beta2 = 400, beta3 = 500,
               beta4 = 600, beta5 = 700)

model_hom <- wei_series_homogeneous_md_c1_c2_c3()

# Right-censoring time at the 80th percentile of the system lifetime
beta_sys <- wei_series_system_scale(theta_hom[1], theta_hom[-1])
tau <- qweibull(0.8, shape = theta_hom[1], scale = beta_sys)

cat("System scale:", round(beta_sys, 1), "\n")
#> System scale: 152.9
cat("Right-censoring time (q = 0.8):", round(tau, 1), "\n")
#> Right-censoring time (q = 0.8): 210
```

``` r
set.seed(2024)
gen_hom <- rdata(model_hom)

df <- gen_hom(theta_hom, n = 300, p = 0.2,
              observe = observe_right_censor(tau = tau))

cat("Observation types:\n")
#> Observation types:
print(table(df$omega))
#> 
#> exact right 
#>   246    54
```

### Fitting all three models

``` r
# Exponential (m params)
model_exp <- exp_series_md_c1_c2_c3()
fit_e <- fit(model_exp)(df, par = rep(0.002, m), method = "Nelder-Mead")

# Homogeneous Weibull (m+1 params)
fit_h <- fit(model_hom)(df, par = c(1, rep(500, m)),
             method = "Nelder-Mead", control = list(maxit = 5000))

# Heterogeneous Weibull (2m params) — warm-start from hom fit
model_het <- wei_series_md_c1_c2_c3()
het_start <- as.numeric(rbind(rep(fit_h$par[1], m), fit_h$par[-1]))
fit_w <- fit(model_het)(df, par = het_start,
             method = "Nelder-Mead", control = list(maxit = 10000))
```

### Likelihood ratio tests

``` r
np_exp <- m
np_hom <- m + 1
np_het <- 2 * m
n_obs <- nrow(df)

# LRT: heterogeneous vs homogeneous
LRT_shape <- -2 * (fit_h$loglik - fit_w$loglik)
df_shape <- np_het - np_hom   # m - 1 = 4
p_shape <- pchisq(LRT_shape, df = df_shape, lower.tail = FALSE)

# LRT: homogeneous vs exponential
LRT_aging <- -2 * (fit_e$loglik - fit_h$loglik)
df_aging <- np_hom - np_exp   # 1
p_aging <- pchisq(LRT_aging, df = df_aging, lower.tail = FALSE)

# AIC and BIC
aic_val <- function(ll, k) -2 * ll + 2 * k
bic_val <- function(ll, k, n) -2 * ll + log(n) * k

comparison <- data.frame(
  Model = c("Exponential", "Hom. Weibull", "Het. Weibull"),
  Params = c(np_exp, np_hom, np_het),
  LogLik = c(fit_e$loglik, fit_h$loglik, fit_w$loglik),
  AIC = c(aic_val(fit_e$loglik, np_exp),
          aic_val(fit_h$loglik, np_hom),
          aic_val(fit_w$loglik, np_het)),
  BIC = c(bic_val(fit_e$loglik, np_exp, n_obs),
          bic_val(fit_h$loglik, np_hom, n_obs),
          bic_val(fit_w$loglik, np_het, n_obs))
)

knitr::kable(comparison, digits = 2,
             caption = "Model comparison (true model: homogeneous Weibull)",
             col.names = c("Model", "# Params", "Log-Lik", "AIC", "BIC"))
```

| Model        | \# Params | Log-Lik |  AIC |  BIC |
|:-------------|----------:|--------:|-----:|-----:|
| Exponential  |         5 |   -1728 | 3465 | 3484 |
| Hom. Weibull |         6 |   -1698 | 3407 | 3430 |
| Het. Weibull |        10 |   -1697 | 3414 | 3451 |

Model comparison (true model: homogeneous Weibull)

``` r
cat("Step 1: Het vs Hom (shape heterogeneity)\n")
#> Step 1: Het vs Hom (shape heterogeneity)
cat(sprintf("  LRT = %.2f, df = %d, p = %.4f\n", LRT_shape, df_shape, p_shape))
#>   LRT = 1.38, df = 4, p = 0.8485
if (p_shape < 0.05) {
  cat("  Decision: Reject homogeneous -> adopt heterogeneous model\n\n")
} else {
  cat("  Decision: Fail to reject -> retain homogeneous model\n\n")
}
#>   Decision: Fail to reject -> retain homogeneous model

cat("Step 2: Hom vs Exp (aging)\n")
#> Step 2: Hom vs Exp (aging)
cat(sprintf("  LRT = %.2f, df = %d, p = %.4f\n", LRT_aging, df_aging, p_aging))
#>   LRT = 59.58, df = 1, p = 0.0000
if (p_aging < 0.05) {
  cat("  Decision: Reject exponential -> adopt homogeneous model\n")
} else {
  cat("  Decision: Fail to reject -> retain exponential model\n")
}
#>   Decision: Reject exponential -> adopt homogeneous model
```

Since the true model is homogeneous Weibull with $k = 1.5$, we expect:

1.  The heterogeneous vs homogeneous test to **fail to reject** — the
    additional shape parameters do not significantly improve the fit.
2.  The homogeneous vs exponential test to **reject** — the data shows
    clear evidence of $k \neq 1$.

The cascade correctly identifies the homogeneous model. Both AIC and BIC
should agree, with the homogeneous model having the smallest values.

## Worked Example: Heterogeneous True Model

We now generate data from a system where components have meaningfully
different shapes, and show that the LRT detects this.

``` r
# Shapes span DFR to strong IFR
theta_het_true <- c(0.8, 300,    # DFR (electronics)
                    1.0, 400,    # CFR (random)
                    1.5, 500,    # mild IFR (seals)
                    2.0, 600,    # moderate IFR (bearings)
                    2.5, 700)    # strong IFR (wear-out)

model_het <- wei_series_md_c1_c2_c3()
gen_het <- rdata(model_het)

set.seed(7231)
df_het <- gen_het(theta_het_true, n = 300, p = 0.2,
                  observe = observe_right_censor(tau = tau))

cat("Observation types:\n")
#> Observation types:
print(table(df_het$omega))
#> 
#> exact right 
#>   239    61
```

``` r
fit_e2 <- fit(model_exp)(df_het, par = rep(0.002, m), method = "Nelder-Mead")
fit_h2 <- fit(model_hom)(df_het, par = c(1, rep(500, m)),
              method = "Nelder-Mead", control = list(maxit = 5000))
het_start2 <- as.numeric(rbind(rep(fit_h2$par[1], m), fit_h2$par[-1]))
fit_w2 <- fit(model_het)(df_het, par = het_start2,
              method = "Nelder-Mead", control = list(maxit = 10000))
```

``` r
# LRT: heterogeneous vs homogeneous
LRT_shape2 <- -2 * (fit_h2$loglik - fit_w2$loglik)
p_shape2 <- pchisq(LRT_shape2, df = m - 1, lower.tail = FALSE)

# LRT: homogeneous vs exponential
LRT_aging2 <- -2 * (fit_e2$loglik - fit_h2$loglik)
p_aging2 <- pchisq(LRT_aging2, df = 1, lower.tail = FALSE)

comparison2 <- data.frame(
  Model = c("Exponential", "Hom. Weibull", "Het. Weibull"),
  Params = c(np_exp, np_hom, np_het),
  LogLik = c(fit_e2$loglik, fit_h2$loglik, fit_w2$loglik),
  AIC = c(aic_val(fit_e2$loglik, np_exp),
          aic_val(fit_h2$loglik, np_hom),
          aic_val(fit_w2$loglik, np_het)),
  BIC = c(bic_val(fit_e2$loglik, np_exp, nrow(df_het)),
          bic_val(fit_h2$loglik, np_hom, nrow(df_het)),
          bic_val(fit_w2$loglik, np_het, nrow(df_het)))
)

knitr::kable(comparison2, digits = 2,
             caption = "Model comparison (true model: heterogeneous Weibull)",
             col.names = c("Model", "# Params", "Log-Lik", "AIC", "BIC"))
```

| Model        | \# Params | Log-Lik |  AIC |  BIC |
|:-------------|----------:|--------:|-----:|-----:|
| Exponential  |         5 |   -1617 | 3244 | 3263 |
| Hom. Weibull |         6 |   -1617 | 3246 | 3268 |
| Het. Weibull |        10 |   -1608 | 3236 | 3273 |

Model comparison (true model: heterogeneous Weibull)

``` r

cat(sprintf("\nStep 1: Het vs Hom — LRT = %.2f, df = %d, p = %.4f\n",
            LRT_shape2, m - 1, p_shape2))
#> 
#> Step 1: Het vs Hom — LRT = 17.45, df = 4, p = 0.0016
cat(sprintf("Step 2: Hom vs Exp — LRT = %.2f, df = %d, p = %.4f\n",
            LRT_aging2, 1, p_aging2))
#> Step 2: Hom vs Exp — LRT = 0.29, df = 1, p = 0.5900
```

With true shapes spanning 0.8 to 2.5, the cascade correctly:

1.  **Rejects** the homogeneous constraint (step 1) — the shapes are
    genuinely different. The cascade stops here and adopts the
    heterogeneous model.

Note that the homogeneous vs exponential test (step 2) may *fail to
reject* even though component aging is present. This is because the
pooled shape estimate averages across DFR ($k < 1$) and IFR ($k > 1$)
components, yielding $\widehat{k} \approx 1$ — which is close to
exponential. The top-down cascade avoids this trap by testing
heterogeneity *first*.

## Monte Carlo Study: Power of the Heterogeneity Test

The worked examples show the cascade on individual datasets. We now
assess the *statistical power* of the shape heterogeneity test (step 1)
as a function of how different the component shapes actually are.

### Design

We parameterize shape heterogeneity by the **coefficient of variation
(CV)** of the shape parameters. All $m = 5$ shapes are set to
$k_{j} = \bar{k}\left( 1 + \text{cv} \cdot z_{j} \right)$ where
$\bar{k} = 1.5$ and $z_{1},\ldots,z_{m}$ are fixed offsets with mean 0
and standard deviation 1.

| CV  | Meaning                                                      |
|-----|--------------------------------------------------------------|
| 0%  | All shapes equal: 1.5 each. The homogeneous model is correct |
| 5%  | Shapes from 1.41 to 1.59                                     |
| 10% | Shapes from 1.31 to 1.69                                     |
| 20% | Shapes from 1.12 to 1.88                                     |
| 30% | Shapes from 0.93 to 2.07                                     |
| 50% | Shapes from 0.55 to 2.45                                     |

Other settings: $n = 500$ observations, $p = 0.2$ (masking probability),
right-censoring at the 80th percentile of the system lifetime under the
homogeneous baseline, $\alpha = 0.05$.

There are 200 data sets at each level, 1200 in all, and three models are
fitted to each. The script
[`generate_model_selection_data.R`](https://github.com/queelius/maskedcauses/blob/master/vignettes/generate_model_selection_data.R)
in the package source does this. Fitting so many data sets with
[`fit()`](https://generics.r-lib.org/reference/fit.html) takes about a
day of computing, so the script uses a faster version of the same
likelihood, starts every fit from several points, and then checks each
result against the package:
[`loglik()`](https://queelius.github.io/likelihood.model/reference/loglik.html)
must return the same value at the estimate, and
[`score()`](https://queelius.github.io/likelihood.model/reference/score.html)
must be zero there. The `Converged` column below counts the data sets
that passed.

In 8 of the 200 data sets at CV = 50%, component 5 was never the only
suspect, and the best general fit gives it practically no chance of
failing during the study. Its shape and scale then have no finite
estimate, but the maximised log-likelihood is still defined, and so is
the test.

**Earlier versions of this vignette showed lower power.** Their fits had
often not reached the maximum. At CV = 20%, for example, they gave a
rejection rate of 0.35. The package’s `NEWS.md` explains what was wrong.

The seed of every data set is stored next to the results, in
`precomputed_model_selection.rds`. To draw one again and fit it with the
package:

``` r
ps <- readRDS("precomputed_model_selection.rds")$power_study
row <- subset(ps, cv == 0.20 & rep == 1)

offsets <- c(-2, -1, 0, 1, 2) / sd(c(-2, -1, 0, 1, 2))
theta <- as.numeric(rbind(1.5 * (1 + row$cv * offsets), theta_hom[-1]))
set.seed(row$seed)
df_r <- rdata(model_het)(theta, n = 500, p = 0.2,
                         observe = observe_right_censor(tau = tau))

hom_r <- fit(model_hom)(df_r, par = c(1, rep(500, m)),
                        control = list(maxit = 5000))
het_r <- fit(model_het)(df_r, control = list(maxit = 10000),
                        par = as.numeric(rbind(coef(hom_r)[1], coef(hom_r)[-1])))
c(hom_r$loglik - row$ll_hom, het_r$loglik - row$ll_het)  # both near 0
```

### Rejection rates

``` r
ps <- mc_data$power_study
ps_conv <- ps[ps$converged_all, ]

rej_summary <- do.call(rbind, lapply(split(ps_conv, ps_conv$cv), function(d) {
  data.frame(
    CV_pct = d$cv[1] * 100,
    n_converged = nrow(d),
    reject_het_vs_hom = mean(d$reject_het_vs_hom),
    reject_hom_vs_exp = mean(d$reject_hom_vs_exp)
  )
}))

knitr::kable(rej_summary, digits = 3, row.names = FALSE,
             caption = sprintf(
               "Rejection rates at alpha = %.2f (n = %d, m = %d)",
               mc_data$config$alpha, mc_data$config$n, mc_data$config$m),
             col.names = c("Shape CV (%)", "Converged",
                          "Reject Hom (Het vs Hom)",
                          "Reject Exp (Hom vs Exp)"))
```

| Shape CV (%) | Converged | Reject Hom (Het vs Hom) | Reject Exp (Hom vs Exp) |
|-------------:|----------:|------------------------:|------------------------:|
|            0 |       200 |                   0.055 |                    1.00 |
|            5 |       200 |                   0.080 |                    1.00 |
|           10 |       200 |                   0.235 |                    1.00 |
|           20 |       200 |                   0.675 |                    1.00 |
|           30 |       200 |                   0.965 |                    0.81 |
|           50 |       200 |                   1.000 |                    1.00 |

Rejection rates at alpha = 0.05 (n = 500, m = 5)

### Power curve

``` r
plot(rej_summary$CV_pct, rej_summary$reject_het_vs_hom,
     type = "b", pch = 19, col = "steelblue", lwd = 2,
     xlab = "Coefficient of Variation of Shapes (%)",
     ylab = "Rejection Rate",
     ylim = c(0, 1),
     main = "Power of the LRT Cascade")
lines(rej_summary$CV_pct, rej_summary$reject_hom_vs_exp,
      type = "b", pch = 17, col = "firebrick", lwd = 2, lty = 2)
abline(h = mc_data$config$alpha, lty = 3, col = "gray50")
legend("right",
       c("Het vs Hom (shape heterogeneity)",
         "Hom vs Exp (aging)",
         expression(alpha == 0.05)),
       col = c("steelblue", "firebrick", "gray50"),
       lty = c(1, 2, 3), pch = c(19, 17, NA), lwd = 2, cex = 0.85)
grid()
```

![](model_selection_files/figure-html/mc-power-curve-1.png)

The power of the heterogeneity test rises from 8% at CV = 5% to 24% at
10%, 68% at 20% and 97% at 30%. At 50% it rejected in every data set.
With 200 data sets per level, these figures are uncertain by up to 7
percentage points either way.

The aging test rejects in every data set except at CV = 30%, where it
rejects in 81%. There the shapes run from 0.93 to 2.07. The components
with low shapes also have the shortest scales, so they cause most
failures, and the best common shape comes out near 1. A common shape
near 1 does not mean that nothing ages. In 36 of the 38 data sets where
the aging test did not reject, the heterogeneity test had already
rejected, so the cascade would not have reached this step. At CV = 50%
the best common shape is about 0.75, and the aging test rejects again,
now in the direction of falling hazard.

### Check at CV = 0

When all shapes are equal, the statistic should follow a $\chi_{4}^{2}$
distribution, and the test should reject in 5% of data sets.

``` r
null <- ps_conv[ps_conv$cv == 0, ]
lrt_null <- 2 * (null$ll_het - null$ll_hom)

probs <- c(0.25, 0.50, 0.75, 0.90, 0.95)
knitr::kable(rbind(Simulated = quantile(lrt_null, probs),
                   `Chi-square, 4 df` = qchisq(probs, df = 4)),
             digits = 2, caption = "Quantiles of the LRT statistic at CV = 0")
```

|                  |  25% |  50% |  75% |  90% |  95% |
|:-----------------|-----:|-----:|-----:|-----:|-----:|
| Simulated        | 2.17 | 3.77 | 5.61 | 8.01 | 9.62 |
| Chi-square, 4 df | 1.92 | 3.36 | 5.39 | 7.78 | 9.49 |

Quantiles of the LRT statistic at CV = 0

``` r

cat(sprintf("Mean %.2f (expected 4), rejection rate %.3f (expected 0.05)\n",
            mean(lrt_null), mean(null$reject_het_vs_hom)))
#> Mean 4.35 (expected 4), rejection rate 0.055 (expected 0.05)
cat(sprintf("Kolmogorov-Smirnov p-value: %.2f\n",
            ks.test(lrt_null, "pchisq", df = 4)$p.value))
#> Kolmogorov-Smirnov p-value: 0.07
```

The simulated quantiles are slightly above the $\chi_{4}^{2}$ quantiles.
The difference is within what 200 data sets can show by chance, and the
rejection rate is close to 5%.

### AIC/BIC model selection accuracy

We also evaluate how often each information criterion selects the
correct model. At CV = 0, the correct model is homogeneous Weibull. At
CV \> 0, it is heterogeneous Weibull.

``` r
aic_correct <- do.call(rbind, lapply(split(ps_conv, ps_conv$cv), function(d) {
  cv <- d$cv[1]

  aic_choice <- ifelse(d$aic_het < d$aic_hom & d$aic_het < d$aic_exp, "het",
                ifelse(d$aic_hom < d$aic_exp, "hom", "exp"))
  bic_choice <- ifelse(d$bic_het < d$bic_hom & d$bic_het < d$bic_exp, "het",
                ifelse(d$bic_hom < d$bic_exp, "hom", "exp"))

  correct_model <- if (cv == 0) "hom" else "het"

  data.frame(
    CV_pct = cv * 100,
    AIC_correct = mean(aic_choice == correct_model),
    BIC_correct = mean(bic_choice == correct_model)
  )
}))

knitr::kable(aic_correct, digits = 3, row.names = FALSE,
             caption = "Proportion selecting the correct model",
             col.names = c("Shape CV (%)", "AIC Correct", "BIC Correct"))
```

| Shape CV (%) | AIC Correct | BIC Correct |
|-------------:|------------:|------------:|
|            0 |       0.895 |       1.000 |
|            5 |       0.120 |       0.005 |
|           10 |       0.320 |       0.000 |
|           20 |       0.760 |       0.050 |
|           30 |       0.980 |       0.470 |
|           50 |       1.000 |       1.000 |

Proportion selecting the correct model

AIC finds the heterogeneous model in 76% of data sets at CV = 20% and in
98% at CV = 30%. The price is that it also picks it in about 10% of data
sets when the shapes are equal. BIC never does that here, but it misses
the heterogeneous model in 95% of data sets at CV = 20% and in about
half at 30%. In some of the latter it picks the exponential model.

## Practical Guidelines

Based on the Monte Carlo study and general theory, we offer the
following recommendations for practitioners:

| Shape CV       | LRT power               | Recommended approach                                                                        |
|----------------|-------------------------|---------------------------------------------------------------------------------------------|
| 0% (identical) | 5% (the level $\alpha$) | Homogeneous Weibull: the extra parameters bring nothing                                     |
| Up to 10%      | Low (below 25%)         | The data will usually not show the difference. The homogeneous model is a reasonable choice |
| 10–30%         | From 24% to 97%         | Run the cascade. The outcome depends on $n$, masking and censoring                          |
| Above 30%      | High (above 95%)        | Heterogeneous Weibull: such differences are reliably detected                               |

The power column holds for this design, with $n = 500$ and $m = 5$. The
CV here is that of the true shapes. The CV of estimated shapes is
larger, because it includes estimation error, so do not look it up in
this table.

**A test that does not reject is not evidence of equal shapes.** At CV =
10% the test misses the difference in about three of four data sets.
Larger samples find it: power grows with $n$ at any CV above 0.

**The aging test is clear when all shapes are well away from 1 on the
same side.** At CV up to 20% it rejected in every data set. When some
shapes are below 1 and others above, the common shape can land near 1.
Test heterogeneity first, as the cascade does.

**Try more than one starting point for the heterogeneous fit.** Its
likelihood can have a second, lower maximum in which two components swap
roles. We refitted 504 of the simulated data sets with
[`fit()`](https://generics.r-lib.org/reference/fit.html), starting from
the homogeneous fit. One stopped at such a maximum, 0.5 log-likelihood
units too low. All 504 gave the same test decision as the table above.

**The heterogeneity test is the harder one.** To improve it:

- Increase the sample size if moderate heterogeneity is suspected
- Reduce censoring and masking, so that each observation says more
- Look at AIC and BIC too. BIC favors simpler models, while AIC is more
  sensitive to heterogeneity

For extensive sensitivity analysis varying $n$, $m$, $p$, and censoring
schemes, see the companion paper on model selection for masked series
systems.
