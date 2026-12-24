# Density function for exponential series.

Thin wrapper. Equivalent to
`algebraic.dist::density(dist.structure::exp_series(rates))(t, log = log)`.

## Usage

``` r
dexp_series(t, rates, log = FALSE)
```

## Arguments

- t:

  series system lifetime

- rates:

  rate parameters for exponential component lifetimes

- log:

  return the log of the pdf

## Value

Density values for the exponential series distribution.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
then `algebraic.dist::density()`.

## Examples

``` r
rates <- c(0.5, 0.3, 0.2)
dexp_series(1.0, rates)
#> [1] 0.3678794
dexp_series(c(0.5, 1.0, 2.0), rates, log = TRUE)
#> [1] -0.5 -1.0 -2.0
```
