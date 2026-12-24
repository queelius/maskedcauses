# Hazard function for exponential series.

Thin wrapper. The series of m independent exponentials has constant
system hazard `sum(rates)`. Equivalent to
`algebraic.dist::hazard(dist.structure::exp_series(rates))(t)`.

## Usage

``` r
hazard_exp_series(t, rates, log.p = FALSE)
```

## Arguments

- t:

  Vector of series system lifetimes.

- rates:

  Vector of rate parameters for exponential component lifetimes.

- log.p:

  Logical; if TRUE, return the log of the hazard function.

## Value

The hazard function evaluated at the specified lifetimes.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
then
[`algebraic.dist::hazard()`](https://queelius.github.io/algebraic.dist/reference/hazard.html).

## Examples

``` r
rates <- c(0.5, 0.3, 0.2)
hazard_exp_series(1.0, rates)
#> [1] 1
hazard_exp_series(c(0.5, 1.0), rates, log.p = TRUE)
#> [1] 0
```
