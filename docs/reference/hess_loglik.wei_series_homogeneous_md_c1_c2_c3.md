# Hessian of log-likelihood method for `wei_series_homogeneous_md_c1_c2_c3`.

Returns the Hessian (second derivative matrix) of the log-likelihood for
a Weibull series system with homogeneous shape. Computed numerically via
the Jacobian of the score.

## Usage

``` r
# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
hess_loglik(model, ...)
```

## Arguments

- model:

  the likelihood model object

- ...:

  additional arguments (passed to returned function)

## Value

hessian function that takes the following arguments:

- `df`: masked data frame

- `par`: parameter vector (shape, scale1, scale2, ...)

- `lifetime`: system lifetime column name (default from model)

- `lifetime_upper`: interval upper bound column name (default from
  model)

- `omega`: observation type column name (default from model)

- `candset`: prefix of Boolean matrix encoding candidate sets

## Examples

``` r
# \donttest{
model <- wei_series_homogeneous_md_c1_c2_c3()
set.seed(1)
theta <- c(1.2, 1000, 900, 850)
df <- rdata(model)(theta = theta, n = 30, tau = 500, p = 0.3)
H <- hess_loglik(model)
H(df, par = theta)
#>               [,1]          [,2]          [,3]          [,4]
#> [1,] -42.412441564 -1.113486e-02 -8.766487e-03 -9.134954e-03
#> [2,]  -0.011134856 -4.299418e-06 -1.518766e-06 -7.864316e-07
#> [3,]  -0.008766487 -1.518766e-06 -1.051787e-05 -2.812790e-06
#> [4,]  -0.009134954 -7.864316e-07 -2.812790e-06 -1.444172e-05
# }
```
