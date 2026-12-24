# Mean function for exponential series.

Computes the expected value of a series system with exponentially
distributed component lifetimes. For a series system with component
rates \\\lambda_1, \ldots, \lambda_m\\, the system lifetime is
exponential with rate \\\sum \lambda_j\\, so \\E\[T\] = 1 / \sum
\lambda_j\\.

## Usage

``` r
# S3 method for class 'exp_series'
mean(x, ...)
```

## Arguments

- x:

  An `exp_series` object. Either a numeric vector of rate parameters
  (legacy maskedcauses convention) or a list returned by
  [`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html).

- ...:

  Additional arguments (ignored, for S3 generic compatibility).

## Value

The mean of the exponential series distribution (1/sum of rates).

## Details

This method is polymorphic: it accepts both the legacy maskedcauses
shape (a numeric vector of rates with class attribute `"exp_series"`)
and the current
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
shape (a list with a `$total_rate` field). This prevents a breaking S3
dispatch collision when both packages are attached.

## Note

Preserved for backwards compatibility. New code: construct with
`dist.structure::exp_series(rates)` and call
[`mean()`](https://rdrr.io/r/base/mean.html) on it.

## Examples

``` r
# Legacy shape
rates <- structure(c(0.5, 0.3, 0.2), class = "exp_series")
mean(rates)
#> [1] 1
# Modern shape (dist.structure list) works via the same method
mean(dist.structure::exp_series(c(0.5, 0.3, 0.2)))
#> [1] 1
```
