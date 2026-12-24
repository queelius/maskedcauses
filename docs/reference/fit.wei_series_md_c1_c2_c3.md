# Fit the general Weibull series model

Fits with the solver of
[`likelihood.model::fit.likelihood_model()`](https://queelius.github.io/likelihood.model/reference/fit.likelihood_model.html),
and warns if the likelihood has no maximum. The solver itself cannot
tell. It may stop at a local maximum, or on the way up, and report
convergence.

## Usage

``` r
# S3 method for class 'wei_series_md_c1_c2_c3'
fit(object, ...)
```

## Arguments

- object:

  likelihood model object from
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)

- ...:

  passed on to
  [`likelihood.model::fit.likelihood_model()`](https://queelius.github.io/likelihood.model/reference/fit.likelihood_model.html)

## Value

a function of the data, the starting values and further solver arguments
that returns a `fisher_mle` object

## See also

[drop1()](https://queelius.github.io/maskedcauses/reference/drop1.wei_series_md_c1_c2_c3.md)
for when the likelihood is unbounded, and for estimates that mean
nothing although it is bounded

## Examples

``` r
model <- wei_series_md_c1_c2_c3()
mle <- fit(model)(usher_guess, par = c(2, 15, 2, 15), method = "BFGS")
coef(mle)
#> [1]  2.541708 15.378810  2.187689 12.536826
```
