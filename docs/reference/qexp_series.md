# Quantile function for exponential series.

Thin wrapper around
[`stats::qexp()`](https://rdrr.io/r/stats/Exponential.html) with
`rate = sum(rates)`. Equivalent to
`algebraic.dist::inv_cdf(dist.structure::exp_series(rates))(p)`.

## Usage

``` r
qexp_series(p, rates, lower.tail = TRUE, log.p = FALSE)
```

## Arguments

- p:

  Vector of quantiles.

- rates:

  Vector of rate parameters for exponential component lifetimes.

- lower.tail:

  Logical, if TRUE (default), probabilities are P(X \<= x), otherwise,
  P(X \> x).

- log.p:

  Logical, if TRUE, vector of probabilities `p` are given as `log(p)`.

## Value

Quantiles corresponding to the given probabilities `p`.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
then
[`algebraic.dist::inv_cdf()`](https://queelius.github.io/algebraic.dist/reference/inv_cdf.html).

## Examples

``` r
rates <- c(0.5, 0.3, 0.2)
qexp_series(0.5, rates)
#> [1] 0.6931472
qexp_series(c(0.25, 0.5, 0.75), rates)
#> [1] 0.2876821 0.6931472 1.3862944
```
