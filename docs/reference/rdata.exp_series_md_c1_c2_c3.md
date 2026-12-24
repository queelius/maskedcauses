# Random data generation for `exp_series_md_c1_c2_c3` model.

Returns a function that generates random masked data from the
exponential series system DGP at a given parameter value.

## Usage

``` r
# S3 method for class 'exp_series_md_c1_c2_c3'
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
model <- exp_series_md_c1_c2_c3()
gen <- rdata(model)
set.seed(42)
df <- gen(theta = c(0.5, 0.3, 0.2), n = 10, tau = 5, p = 0.5)
head(df)
#>           t omega    x1    x2    x3
#> 1 0.3966736 exact  TRUE FALSE  TRUE
#> 2 1.3217905 exact  TRUE FALSE FALSE
#> 3 0.3204885 exact  TRUE  TRUE  TRUE
#> 4 0.0763838 exact  TRUE FALSE FALSE
#> 5 0.9463533 exact  TRUE FALSE FALSE
#> 6 1.0327191 exact FALSE  TRUE FALSE
```
