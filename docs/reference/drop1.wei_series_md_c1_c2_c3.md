# Does the data set need all its components?

Refits a masked series model without each component in turn, and reports
how far the maximum of the log-likelihood falls. If it does not fall,
the data are explained just as well by a system in which that component
never fails. They then set no upper limit on its scale or mean life, and
an estimate for it means nothing, whatever a fit returns.

## Usage

``` r
# S3 method for class 'wei_series_md_c1_c2_c3'
drop1(object, scope, data, n_starts = 12, threshold = 0.01, ...)

# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
drop1(object, scope, data, n_starts = 12, threshold = 0.01, ...)

# S3 method for class 'exp_series_md_c1_c2_c3'
drop1(object, scope, data, n_starts = 12, threshold = 0.01, ...)
```

## Arguments

- object:

  likelihood model object, such as
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)

- scope:

  indices of the components to leave out, one at a time. The default is
  every component.

- data:

  masked data frame, in the format described for `object`

- n_starts:

  number of starting points for each fit

- threshold:

  the data are said to need a component if the log-likelihood drops by
  more than this without it

- ...:

  ignored

## Value

A data frame of class `"component_check"` with one row for the full
system (`<none>`) and one for each component left out. `loglik` is the
maximum of the log-likelihood, `drop` is how far it lies below that of
the full system, and `needed` is `TRUE` if `drop` is above `threshold`.
`drop` and `needed` are missing if the likelihood is unbounded.

## Details

A component that never fails is the limit of a component whose scale
grows without bound. The log-likelihood without a component can
therefore never be higher than with it, and if the two are equal the
model has no maximum likelihood estimate for that component. Optimizers
do not notice this. They stop somewhere on a flat stretch of the
likelihood and report an estimate.

A failure that was traced to component j alone cannot be explained
without component j. The log-likelihood without it is then `-Inf` and
the drop is `Inf`.

Components are left out one at a time. If the data do not need component
1 and do not need component 2, they may still need one of the two, for
example when every failure was traced only to the pair. Remove one from
the data and check again.

A drop that is above the threshold but small is weak evidence that the
component fails at all. An upper limit on its scale or mean life at
confidence level `level` exists only if the drop is more than
`qchisq(level, 1) / 2`, which is 1.92 for 95%. See
[likelihood_interval()](https://queelius.github.io/maskedcauses/reference/likelihood_interval.wei_series_md_c1_c2_c3.md).

Each maximum is searched for from `n_starts` starting points spread over
the parameters by a fixed rule, so the result is the same on every run.
With heavy masking the likelihood often has several maxima. A search
with few starts can miss the best one and report a component as not
needed when it is.

Left-censored and interval-censored rows need numerical integration in
the general Weibull model. A few dozen of them usually take seconds. A
handful of distinct rows can take a minute, because the likelihood is
then nearly flat.

## Unbounded likelihoods

In the general Weibull model the likelihood can grow without limit, so
that no maximum likelihood estimate exists for any parameter. Let
\\t^\*\\ be the largest recorded time, over failures and censored
systems together. For exact and right-censored data this happens if and
only if some system failed exactly at \\t^\*\\ and its candidate set
contains a component j such that no failure before \\t^\*\\ has the
candidate set \\\\j\\\\. The scale of component j can then be put at
\\t^\*\\ while its shape grows. Its hazard at \\t^\*\\ grows with the
shape and no other system pays for it. Ties at \\t^\*\\ do not matter,
and neither do systems censored exactly at \\t^\*\\. So this mostly
concerns studies in which every system was watched until it failed.

The function then gives a warning of class `"unbounded_likelihood"` and
returns missing drops, and
[`fit()`](https://generics.r-lib.org/reference/fit.html) on the general
Weibull model gives the same warning. There are two ways out. Fit
[`wei_series_homogeneous_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_homogeneous_md_c1_c2_c3.md),
in which all components share a shape: its likelihood is bounded as soon
as one failure came before the last recorded time. Or record failure
times as the intervals they were rounded to, with `omega = "interval"`:
a likelihood made of probabilities cannot exceed 1.

If the data also have left-censored or interval-censored rows, those
rows count as failures before \\t^\*\\ when they end before it, and
\\t^\*\\ is the largest time any system is known to have survived. The
rule can then give a false alarm in one case, an interval that starts
exactly at \\t^\*\\.

## References

Usher, J. S. (1996). Weibull component reliability-prediction in the
presence of masked data. *IEEE Transactions on Reliability*, 45(2),
229-232. [doi:10.1109/24.510806](https://doi.org/10.1109/24.510806) . It
gives the working rule that each component needs at least two failures
of known cause.

## See also

[likelihood_interval()](https://queelius.github.io/maskedcauses/reference/likelihood_interval.wei_series_md_c1_c2_c3.md)
for the limits the data do set

## Examples

``` r
# One failure was traced to the power supply (component 3) alone, so the data
# need every component
model <- wei_series_md_c1_c2_c3()
drop1(model, data = ibm_ps2)
#> Fits without each component
#> 
#>                loglik drop needed
#> <none>      -81.23974   NA     NA
#> component 1      -Inf  Inf   TRUE
#> component 2      -Inf  Inf   TRUE
#> component 3      -Inf  Inf   TRUE
#> 
#> Every component is needed.

# Had that failure been traced only to "disc drives or power supply", nothing
# would show that the power supply ever fails
what_if <- ibm_ps2
what_if$x2[what_if$t == 16] <- TRUE
drop1(model, data = what_if)
#> Fits without each component
#> 
#>                loglik         drop needed
#> <none>      -79.77202           NA     NA
#> component 1      -Inf          Inf   TRUE
#> component 2      -Inf          Inf   TRUE
#> component 3 -79.77202 5.684342e-14  FALSE
#> 
#> The data do not need component 3.
#> Without it the log-likelihood falls by no more than 0.01.
```
