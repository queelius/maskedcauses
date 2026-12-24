# Hessian of log-likelihood method for `wei_series_md_c1_c2_c3` model.

Returns the Hessian (second derivative matrix) of the log-likelihood for
a Weibull series system. Computed numerically via the Jacobian of the
score.

## Usage

``` r
# S3 method for class 'wei_series_md_c1_c2_c3'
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

- `par`: parameter vector (shape1, scale1, shape2, scale2, ...)

- `lifetime`: system lifetime column name (default from model)

- `lifetime_upper`: interval upper bound column name (default from
  model)

- `omega`: observation type column name (default from model)

- `candset`: prefix of Boolean matrix encoding candidate sets

## Examples

``` r
# \donttest{
model <- wei_series_md_c1_c2_c3()
set.seed(1)
theta <- c(1.2, 1000, 0.8, 900)
df <- rdata(model)(theta = theta, n = 30, tau = 500, p = 0.3)
H <- hess_loglik(model)
H(df, par = theta)
#>               [,1]          [,2]          [,3]          [,4]
#> [1,] -1.472444e+01 -1.007096e-02 -1.567794e-01 -2.825306e-04
#> [2,] -1.007096e-02 -8.105898e-06  7.968143e-05 -7.851404e-07
#> [3,] -1.567794e-01  7.968143e-05 -3.273090e+01 -9.570976e-03
#> [4,] -2.825306e-04 -7.851404e-07 -9.570976e-03 -1.018634e-05
# }
```
