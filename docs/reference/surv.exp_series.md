# Survival function for exponential series.

Thin wrapper. Equivalent to
`algebraic.dist::surv(dist.structure::exp_series(rates))(t)`.

## Usage

``` r
surv.exp_series(t, rates, log.p = FALSE)
```

## Arguments

- t:

  Vector of series system lifetimes.

- rates:

  Vector of rate parameters for exponential component lifetimes.

- log.p:

  Logical; if TRUE, return the log of the survival function.

## Value

The survival function evaluated at the specified lifetimes.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
then
[`algebraic.dist::surv()`](https://queelius.github.io/algebraic.dist/reference/surv.html).

## Examples

``` r
rates <- c(0.5, 0.3, 0.2)
surv.exp_series(1.0, rates)
#> [1] 0.3678794
surv.exp_series(c(0.5, 1.0, 2.0), rates)
#> [1] 0.6065307 0.3678794 0.1353353
```
