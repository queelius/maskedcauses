# Random data generation for `wei_series_homogeneous_md_c1_c2_c3` model.

Returns a function that generates random masked data from the
homogeneous Weibull series system DGP at a given parameter value.

## Usage

``` r
# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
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
model <- wei_series_homogeneous_md_c1_c2_c3()
gen <- rdata(model)
set.seed(42)
df <- gen(theta = c(1.2, 1000, 900, 850), n = 10, tau = 500, p = 0.5)
head(df)
#>           t omega    x1    x2    x3
#> 1 125.68882 exact FALSE FALSE  TRUE
#> 2 102.49765 exact  TRUE  TRUE FALSE
#> 3  20.08216 exact  TRUE FALSE  TRUE
#> 4  75.58684 exact  TRUE  TRUE  TRUE
#> 5 500.00000 right FALSE FALSE FALSE
#> 6  88.52865 exact FALSE  TRUE FALSE
```
