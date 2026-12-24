# Random data generation for `wei_series_md_c1_c2_c3` model.

Returns a function that generates random masked data from the Weibull
series system DGP at a given parameter value.

## Usage

``` r
# S3 method for class 'wei_series_md_c1_c2_c3'
rdata(model, ...)
```

## Arguments

- model:

  the likelihood model object

- ...:

  additional arguments (passed to returned function)

## Value

function that takes (theta, n, tau, p, observe, ...) and returns a data
frame with columns: t, omega, x1, x2, ..., xm

## Examples

``` r
model <- wei_series_md_c1_c2_c3()
gen <- rdata(model)
set.seed(42)
# theta: (shape1, scale1, shape2, scale2)
df <- gen(theta = c(1.2, 1000, 0.8, 900), n = 10, tau = 500, p = 0.5)
head(df)
#>           t omega    x1    x2
#> 1 133.25004 exact  TRUE FALSE
#> 2 102.49765 exact  TRUE  TRUE
#> 3  30.99912 exact FALSE  TRUE
#> 4 245.95336 exact  TRUE FALSE
#> 5 500.00000 right FALSE FALSE
#> 6  27.76544 exact  TRUE  TRUE
```
