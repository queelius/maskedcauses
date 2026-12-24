# Profile likelihood intervals for one component

Confidence intervals for the shape, scale and mean life of the
components of a masked series system. An end of an interval is `Inf`, or
0, when the data set no limit.

## Usage

``` r
# S3 method for class 'wei_series_md_c1_c2_c3'
likelihood_interval(
  x,
  data,
  component = NULL,
  quantity = c("shape", "scale", "mean"),
  level = 0.95,
  n_starts = 12,
  ...
)

# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
likelihood_interval(
  x,
  data,
  component = NULL,
  quantity = c("shape", "scale", "mean"),
  level = 0.95,
  n_starts = 12,
  ...
)

# S3 method for class 'exp_series_md_c1_c2_c3'
likelihood_interval(
  x,
  data,
  component = NULL,
  quantity = c("rate", "mean"),
  level = 0.95,
  n_starts = 12,
  ...
)
```

## Arguments

- x:

  likelihood model object, such as
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)

- data:

  masked data frame, in the format described for `x`

- component:

  indices of the components; the default is all of them

- quantity:

  any of `"shape"`, `"scale"` and `"mean"`, or of `"rate"` and `"mean"`
  for exponential components; the default is all of them. If all
  components share a shape, its interval is repeated for each.

- level:

  confidence level

- n_starts:

  number of starting points for each fit

- ...:

  ignored

## Value

A data frame with one row per component and quantity, and the columns
`component`, `quantity`, `estimate`, `lower` and `upper`. `estimate` is
`NA` if the data do not need the component, because no maximum
likelihood estimate exists. All three are `NA`, with a warning, if the
likelihood is unbounded.

## Details

The interval holds every value whose profile log-likelihood is within
`qchisq(level, 1) / 2` of the maximum. The profile of a scale or mean
life does not fall to zero as the value grows. It falls to the maximum
of a system without that component. If the data are nearly as well
explained without the component, no value is large enough to be ruled
out, and the upper limit is `Inf`. This is decided by refitting without
the component, as
[drop1()](https://queelius.github.io/maskedcauses/reference/drop1.wei_series_md_c1_c2_c3.md)
does, not by following the profile outwards, which can report a false
limit.

In the general Weibull model the same holds for the shape, on both
sides: any shape fits well if the scale is huge. The interval for the
shape is then all of `(0, Inf)`. Limits that are finite can still be too
far out to be useful, because a Weibull distribution with a small shape
has a very long tail. Limits above about 1e308 are also returned as
`Inf`.

Wald intervals, such as
[`confint()`](https://rdrr.io/r/stats/confint.html) gives for a fit, are
always finite. In this model that is a fault. Some data sets cannot tell
a component that seldom fails from one that never does, and an interval
that is finite for every data set must then have poor coverage for some
systems. This follows from general results of Gleser and Hwang (1987)
and Dufour (1997). Flehinger, Reiser and Yashchin (2002) fitted Weibull
models to masked data by maximum likelihood.

The level is approximate. It rests on the chi-squared distribution of
the likelihood ratio in large samples.

Each limit takes many refits. In the general Weibull model with
left-censored or interval-censored rows, one quantity of one component
usually takes from a few seconds to half a minute. A handful of distinct
rows can take minutes, because the likelihood is then nearly flat.

With left-censored rows the upper limit of a scale or mean life can be
`Inf` even for a component that the data do need. A component with a
tiny shape and a huge scale either fails almost at once or never, which
can explain failures found at the first inspection.

## References

Dufour, J.-M. (1997). Some impossibility theorems in econometrics with
applications to structural and dynamic models. *Econometrica*, 65(6),
1365-1388. [doi:10.2307/2171740](https://doi.org/10.2307/2171740)

Flehinger, B. J., Reiser, B. and Yashchin, E. (2002). Parametric
modeling for survival with competing risks and masked failure causes.
*Lifetime Data Analysis*, 8, 177-203.
[doi:10.1023/A:1014891707936](https://doi.org/10.1023/A%3A1014891707936)

Gleser, L. J. and Hwang, J. T. (1987). The nonexistence of 100(1-alpha)%
confidence sets of finite expected diameter in errors-in-variables and
related models. *Annals of Statistics*, 15(4), 1351-1362.
[doi:10.1214/aos/1176350597](https://doi.org/10.1214/aos/1176350597)

## Examples

``` r
model <- wei_series_md_c1_c2_c3()
likelihood_interval(model, usher_guess, component = 1)
#>   component quantity  estimate     lower     upper
#> 1         1    shape  2.542178  1.513436  3.927924
#> 2         1    scale 15.376044 11.974211 23.720556
#> 3         1     mean 13.648475 10.612682 21.076224
```
