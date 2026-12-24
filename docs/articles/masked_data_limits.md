# What Masked Data Cannot Tell You

A fit to masked failure data always returns numbers. Sometimes the data
say nothing about one of the components, and the numbers for it are an
accident of where the optimizer stopped. This vignette shows how to find
that out, and how to report what the data do say.

## A real test

`ibm_ps2` holds a test of 682 IBM PS/2 system units, published by
Reiser, Guttman, Lin, Guess and Usher (1995). Component 1 is the planar
(motherboard), component 2 the disc drives and component 3 the power
supply. Eight systems failed. The others were removed while working,
after 67 to 4000 hours.

``` r
subset(ibm_ps2, omega == "exact")
#>     t omega    x1    x2    x3
#> 1   1 exact  TRUE FALSE FALSE
#> 2   1 exact  TRUE FALSE FALSE
#> 3   1 exact  TRUE FALSE  TRUE
#> 4   1 exact  TRUE  TRUE  TRUE
#> 5  16 exact FALSE FALSE  TRUE
#> 6  17 exact FALSE  TRUE  TRUE
#> 7  21 exact FALSE  TRUE FALSE
#> 8 222 exact FALSE  TRUE FALSE
```

Two cautions come with these data. The authors transformed the times
before they published them, so the hours are not real hours. And four of
the eight failures are recorded at 1 hour.

Does the data set need all three components?
[`drop1()`](https://rdrr.io/r/stats/add1.html) refits the model without
each one and reports how far the log-likelihood falls.

``` r
model <- wei_series_md_c1_c2_c3()
drop1(model, data = ibm_ps2)
#> Fits without each component
#> 
#>             loglik drop needed
#> <none>      -81.24   NA     NA
#> component 1   -Inf  Inf   TRUE
#> component 2   -Inf  Inf   TRUE
#> component 3   -Inf  Inf   TRUE
#> 
#> Every component is needed.
```

It needs all of them, for a simple reason: each component was found to
be the only suspect in at least one failure. No system without that
component could produce such a record.

The next question is what the data say about each component. An end of
these intervals would be `Inf`, or 0, if the data set no limit.

``` r
(as_published <- likelihood_interval(model, ibm_ps2))
#>   component quantity  estimate     lower     upper
#> 1         1    shape 1.883e-01 4.559e-02 4.720e-01
#> 2         1    scale 4.900e+14 2.000e+07 1.161e+56
#> 3         1     mean 1.010e+17 4.777e+07 5.461e+76
#> 4         2    shape 4.320e-01 1.167e-01 1.023e+00
#> 5         2    scale 7.186e+07 9.880e+04 1.093e+23
#> 6         2     mean 1.958e+08 1.001e+05 1.205e+28
#> 7         3    shape 2.777e-01 4.082e-02 9.283e-01
#> 8         3    scale 2.084e+11 2.932e+05 2.266e+69
#> 9         3     mean 2.793e+12 3.120e+05 3.194e+93
```

So all limits exist, but look at their size. The 95% interval for the
mean life of the power supply runs from about 300,000 hours to about
$10^{93}$. The upper limit is finite, and it is of no use. It comes from
the far tail of a Weibull distribution, where nothing was observed. What
the data do support is the lower limit, and the shape. The whole
intervals for the shapes of the planar and the power supply lie below 1,
so on this time scale their failure rates fall with age.

A model with constant failure rates gives a much shorter interval.

``` r
likelihood_interval(exp_series_md_c1_c2_c3(), ibm_ps2, component = 3)
#>   component quantity  estimate     lower     upper
#> 1         3     rate 6.750e-06 4.576e-07 2.336e-05
#> 2         3     mean 1.482e+05 4.280e+04 2.185e+06
c(exponential = drop1(exp_series_md_c1_c2_c3(), data = ibm_ps2)$loglik[1],
  weibull = drop1(model, data = ibm_ps2)$loglik[1])
#> exponential     weibull 
#>      -98.76      -81.24
```

The short interval is bought with an assumption that these data
contradict: the log-likelihood is 17.5 lower, for three fewer
parameters.

## One diagnosis less

Only one failure was traced to the power supply alone, the one at 16
hours. Suppose the technician had stopped at “disc drives or power
supply”. This changes one entry in 682 rows. It is a what-if, not part
of the published data.

``` r
what_if <- ibm_ps2
what_if$x2[what_if$omega == "exact" & what_if$t == 16] <- TRUE
drop1(model, data = what_if)
#> Fits without each component
#> 
#>             loglik      drop needed
#> <none>      -79.77        NA     NA
#> component 1   -Inf       Inf   TRUE
#> component 2   -Inf       Inf   TRUE
#> component 3 -79.77 5.684e-14  FALSE
#> 
#> The data do not need component 3.
#> Without it the log-likelihood falls by no more than 0.01.
```

Now a machine whose power supply never fails explains the data exactly
as well. A routine fit does not reveal this. Here are two, from
different starting values.

``` r
starts <- list(c(1, 3e5, 1, 3e5, 2, 3e5), c(0.5, 1e6, 0.5, 1e6, 0.5, 1e6))
fits <- lapply(starts, function(par) fit(model)(what_if, par, method = "BFGS"))
data.frame(
  shape3 = sapply(fits, function(mle) coef(mle)[5]),
  scale3 = sapply(fits, function(mle) coef(mle)[6]),
  loglik = sapply(fits, function(mle) mle$loglik),
  converged = sapply(fits, function(mle) mle$converged)
)
#>   shape3    scale3 loglik converged
#> 1  29.94 147475818 -79.77      TRUE
#> 2  25.61 690594615 -79.77      TRUE
```

Both report convergence, and their log-likelihoods agree to three
decimals. Their scales for the power supply differ by a factor of almost
five. The likelihood is flat in that direction. The figure shows the
log-likelihood as the scale of the power supply changes. The other
components are held at their estimates, and the shape of the power
supply at its estimate from the published data.

``` r
best <- as_published$estimate[as_published$quantity != "mean"]
others <- coef(fits[[2]])[1:4]
log10_scale <- seq(5, 25, by = 0.5)
slice <- function(data, par) {
  y <- sapply(10^log10_scale, function(scale) {
    loglik(model)(data, c(par, best[5], scale))
  })
  y - drop1(model, data = data)$loglik[1]
}
published <- slice(ibm_ps2, best[1:4])
what_if_slice <- slice(what_if, others)

old_par <- par(mar = c(4, 4, 1, 1), las = 1)
plot(NA, xlim = c(5, 25), ylim = c(-5, 0.4), bty = "n",
     xlab = "Scale of the power supply (hours, power of 10)",
     ylab = "Log-likelihood below its maximum")
abline(h = -qchisq(0.95, 1) / 2, lty = 2, col = "#666666")
text(5, -qchisq(0.95, 1) / 2 + 0.2, "95% cutoff", adj = 0, col = "#666666",
     cex = 0.85)
lines(log10_scale, published, lwd = 2, col = "#257de0")
lines(log10_scale, what_if_slice, lwd = 2, col = "#f47230")
text(20.5, 0.02, "One diagnosis less", pos = 3, cex = 0.9)
text(18.6, -3.4, "As published", pos = 4, cex = 0.9)
```

![Log-likelihood against the scale of the power supply on a log axis.
For the published data it peaks near 10^11 hours and falls on both
sides. For the what-if data it rises and then stays level at its
maximum, however large the
scale.](masked_data_limits_files/figure-html/flat-1.png)

``` r
par(old_par)
```

The honest interval therefore has no upper end.

``` r
likelihood_interval(model, what_if, component = 3)
#>   component quantity estimate lower upper
#> 1         3    shape       NA     0   Inf
#> 2         3    scale       NA  4000   Inf
#> 3         3     mean       NA  4000   Inf
```

Read it like this. The power supply may last forever, as far as these
data show. Its scale and mean life are at least 4000 hours, the length
of the longest test. Its shape could be anything: any shape fits if the
scale is large enough. There is no estimate, because no maximum
likelihood estimate exists.

The upper limit is not found by walking outwards until the likelihood is
too low. It is `Inf` if the log-likelihood of the refit without the
component is within `qchisq(0.95, 1) / 2 = 1.92` of the maximum. So a
component can pass the check above, with a drop of 1 say, and still have
no upper limit.

## Why a better method does not help

Suppose the power supply never fails, but is still named as a suspect
now and then. Now suppose instead that it fails, but very rarely: its
scale is astronomically large. The two kinds of machine produce the same
records, with a probability as close to 1 as you like.

Take any method that gives 95% intervals for the mean life, and that is
right at least 95% of the time whatever the shapes and scales are. For
the machine with the rare failures, at least 95% of its intervals must
reach that huge mean life. The method cannot tell the two machines
apart, so the same is true for the machine whose power supply never
fails. This holds for every mean life, however large. So for that
machine at least 95% of the intervals have no upper limit. Two things
follow.

- A method whose intervals are always finite does not have 95%
  confidence. It can still do well for a particular machine. It fails
  for some others, in which the component almost never fails. Wald
  intervals are always finite, and so are bootstrap intervals made from
  finite estimates.
- For any true machine, a method that is right 95% of the time can give
  a finite upper limit no more often than the best 5% test rejects “this
  component never fails”. With heavy masking or few failures, that is
  not often.

These are known results, applied to masked data. Gleser and Hwang (1987)
and Dufour (1997) prove the first in general. Andrews, Marmer and Yu
(2019) link the chance of an infinite interval to the power of a test,
for a regression model with instruments. Usher (1996) gives the working
rule for this model: each component needs at least two failures of known
cause. Flehinger, Reiser and Yashchin (2002) fitted Weibull models to
masked data by maximum likelihood.

Three limits to this argument:

- It concerns upper limits on scale and mean life. It says nothing
  against lower limits on them up to the length of the study. For the
  shape it concerns both ends: the same bound holds for a lower limit
  above 0.
- If all components are assumed to share one shape
  ([`wei_series_homogeneous_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_homogeneous_md_c1_c2_c3.md)),
  the other components reveal the shape. The scale and the mean life can
  still lack an upper limit.
- It assumes that nothing is known about the parameters beforehand. Real
  knowledge of a component, or a diagnosis of a few more failures, can
  change the answer. A prior distribution changes it too, but the upper
  limit may then come from the prior and not from the data.

## When there is no maximum at all

If every system was watched until it failed, the likelihood itself can
be unbounded. Take three failures, the last of them masked.

``` r
three <- data.frame(t = c(2, 5, 9), omega = "exact",
                    x1 = c(TRUE, TRUE, TRUE), x2 = c(FALSE, FALSE, TRUE))
result <- drop1(model, data = three)
#> Warning: The likelihood has no maximum. The last recorded time, 9, is a failure
#> that component 2 may have caused, and nothing stops the shape of that component
#> from growing without limit. Estimates from these data are not maximum
#> likelihood estimates. See the section on unbounded likelihoods in
#> ?drop1.wei_series_md_c1_c2_c3.
```

Put the scale of component 2 at 9 and let its shape grow. Its hazard at
9 grows without limit, while it hardly ever fails before. The likelihood
goes to infinity. A fit that reports an estimate has found something
else, such as a local maximum.
[`fit()`](https://generics.r-lib.org/reference/fit.html) gives the same
warning for this model. The help page
[`?drop1.wei_series_md_c1_c2_c3`](https://queelius.github.io/maskedcauses/reference/drop1.wei_series_md_c1_c2_c3.md)
states exactly when this happens. It cannot happen if some system was
still working after the last failure.

## How well the intervals cover

The level of a profile likelihood interval is approximate, so it has to
be tested. We simulated 400 data sets in each of three settings, from a
system of five Weibull components with shapes from 1.13 to 1.26 and
scales from 840 to 994. Observation ended at the time by which 82.5% of
the systems are expected to fail. Here `n` is the number of systems, and
`p` is the chance that a component that did not fail is named as a
suspect anyway. The table shows how often the 95% interval held the true
value, and how often the mean life had no upper limit.

|   n |     p | Component |  Shape | Scale | Mean life | No upper limit |
|----:|------:|----------:|-------:|------:|----------:|---------------:|
|  90 | 0.215 |         1 |  95.2% | 95.0% |     95.2% |           0.8% |
|  90 | 0.215 |         3 |  96.5% | 96.8% |     96.2% |           0.2% |
|  50 | 0.215 |         1 |  94.8% | 95.5% |     96.0% |           8.0% |
|  50 | 0.215 |         3 |  95.5% | 94.2% |     94.5% |           1.8% |
|  90 |   0.7 |         1 | 100.0% | 98.8% |     99.0% |          68.8% |
|  90 |   0.7 |         3 |  98.8% | 97.2% |     97.5% |          58.5% |

With 400 data sets a coverage of 95% has a standard error of 1.1 points.
With light masking the coverage is close to 95%. With heavy masking it
is higher, and more than half of the data sets set no upper limit. That
is not a fault of the interval. Those data sets do not hold the
information.

This is one system, with components that are much alike. It does not
show how the intervals do elsewhere. The code is in
`simulations/interval_coverage.R` in the source repository.

## References

Andrews, D. W. K., Marmer, V. and Yu, Z. (2019). On optimal inference in
the linear IV model. *Quantitative Economics*, 10(2), 457-485.

Dufour, J.-M. (1997). Some impossibility theorems in econometrics with
applications to structural and dynamic models. *Econometrica*, 65(6),
1365-1388.

Flehinger, B. J., Reiser, B. and Yashchin, E. (2002). Parametric
modeling for survival with competing risks and masked failure causes.
*Lifetime Data Analysis*, 8, 177-203.

Gleser, L. J. and Hwang, J. T. (1987). The nonexistence of
100(1-$\alpha$)% confidence sets of finite expected diameter in
errors-in-variables and related models. *Annals of Statistics*, 15(4),
1351-1362.

Reiser, B., Guttman, I., Lin, D. K. J., Guess, F. M. and Usher, J. S.
(1995). Bayesian inference for masked system lifetime data. *Applied
Statistics*, 44(1), 79-90.

Usher, J. S. (1996). Weibull component reliability-prediction in the
presence of masked data. *IEEE Transactions on Reliability*, 45(2),
229-232.
