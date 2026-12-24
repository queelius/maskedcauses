# Hessian of log-likelihood method for `exp_series_md_c1_c2_c3` model.

Returns the Hessian (second derivative matrix) of the log-likelihood for
an exponential series system with respect to parameter `theta` for
masked data with candidate sets that satisfy conditions C1, C2, and C3.

## Usage

``` r
# S3 method for class 'exp_series_md_c1_c2_c3'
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

- `par`: rate parameters of exponential component lifetime distributions

- `lifetime`: system lifetime column name (default from model)

- `lifetime_upper`: interval upper bound column name (default from
  model)

- `omega`: observation type column name (default from model)

- `candset`: prefix of Boolean matrix encoding candidate sets

## Details

All four observation types have closed-form Hessian contributions.

## Examples

``` r
model <- exp_series_md_c1_c2_c3()
set.seed(1)
df <- rdata(model)(theta = c(0.5, 0.3, 0.2), n = 30, tau = 10, p = 0.3)
H <- hess_loglik(model)
H(df, par = c(0.5, 0.3, 0.2))
#>            [,1]      [,2]        [,3]
#> [1,] -53.894133  -9.81250   -6.081633
#> [2,]  -9.812500 -52.03472  -22.000000
#> [3,]  -6.081633 -22.00000 -126.081633
```
