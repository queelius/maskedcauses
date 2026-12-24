# Cumulative distribution function for exponential series.

Thin wrapper. Equivalent to
`algebraic.dist::cdf(dist.structure::exp_series(rates))(t)`.

## Usage

``` r
pexp_series(t, rates, lower.tail = TRUE, log.p = FALSE)
```

## Arguments

- t:

  Vector of series system lifetimes.

- rates:

  Vector of rate parameters for exponential component lifetimes.

- lower.tail:

  Logical; if TRUE (default), probabilities are P(X \<= x), otherwise,
  P(X \> x).

- log.p:

  Logical; if TRUE, return the log of the cdf.

## Value

The cumulative probabilities evaluated at the specified lifetimes.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
then
[`algebraic.dist::cdf()`](https://queelius.github.io/algebraic.dist/reference/cdf.html).

## Examples

``` r
rates <- c(0.5, 0.3, 0.2)
pexp_series(1.0, rates)
#> [1] 0.6321206
pexp_series(c(0.5, 1.0, 2.0), rates)
#> [1] 0.3934693 0.6321206 0.8646647
```
