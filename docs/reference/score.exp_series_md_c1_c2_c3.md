# Score method for `exp_series_md_c1_c2_c3` model.

Returns a score (gradient) function for an exponential series system
with respect to parameter `theta` for masked component failure with
candidate sets that satisfy conditions C1, C2, and C3.

## Usage

``` r
# S3 method for class 'exp_series_md_c1_c2_c3'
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

- `par`: rate parameters of exponential component lifetime distributions

- `lifetime`: system lifetime column name (default from model)

- `lifetime_upper`: interval upper bound column name (default from
  model)

- `omega`: observation type column name (default from model)

- `candset`: prefix of Boolean matrix encoding candidate sets

## Details

All four observation types (exact, right, left, interval) have
closed-form score contributions.

## Examples

``` r
model <- exp_series_md_c1_c2_c3()
set.seed(1)
df <- rdata(model)(theta = c(0.5, 0.3, 0.2), n = 30, tau = 10, p = 0.3)
s <- score(model)
s(df, par = c(0.5, 0.3, 0.2))
#> [1] -2.378459 -8.568935  1.371541
```
