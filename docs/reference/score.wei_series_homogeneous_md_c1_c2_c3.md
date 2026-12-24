# Score method for `wei_series_homogeneous_md_c1_c2_c3` model.

Returns a score (gradient) function for a Weibull series system with
homogeneous shape parameter. The parameter vector is (k, scale_1, ...,
scale_m) for masked data with candidate sets that satisfy conditions C1,
C2, and C3.

## Usage

``` r
# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
score(model, ...)
```

## Arguments

- model:

  the likelihood model object

- ...:

  additional arguments (passed to returned function)

## Value

score function that takes the following arguments:

- `df`: masked data frame

- `par`: parameter vector (shape, scale1, scale2, ...)

- `lifetime`: system lifetime column name (default from model)

- `lifetime_upper`: interval upper bound column name (default from
  model)

- `omega`: observation type column name (default from model)

- `candset`: prefix of Boolean matrix encoding candidate sets

## Details

Uses a hybrid approach: analytical score for exact and right-censored
observations, numerical gradient (via numDeriv) for left-censored and
interval-censored observations.

## Examples

``` r
# \donttest{
model <- wei_series_homogeneous_md_c1_c2_c3()
set.seed(1)
theta <- c(1.2, 1000, 900, 850)
df <- rdata(model)(theta = theta, n = 30, tau = 500, p = 0.3)
s <- score(model)
s(df, par = theta)
#> [1]  2.893185331 -0.003308430  0.001217003  0.001805456
# }
```
