# Random number generation for exponential series.

Generates random variates from an exponential series distribution. The
default path (`keep_latent = FALSE`) is equivalent to
`algebraic.dist::sampler(dist.structure::exp_series(rates))(n)`. The
`keep_latent = TRUE` path additionally returns the latent component
lifetimes (sampled independently from each component).

## Usage

``` r
rexp_series(n, rates, keep_latent = FALSE)
```

## Arguments

- n:

  Integer, number of observations to generate.

- rates:

  Vector of rate parameters for exponential component lifetimes.

- keep_latent:

  Logical; if TRUE, returns a matrix with system lifetimes in the first
  column and individual component lifetimes in subsequent columns. If
  FALSE (default), returns only system lifetimes.

## Value

If `keep_latent = FALSE`, a vector of random variates from the
exponential series distribution. If `keep_latent = TRUE`, a matrix with
system lifetime in the first column and component lifetimes in columns 2
through m+1.

## Note

Preserved for backwards compatibility. New code: use
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
with
[`algebraic.dist::sampler()`](https://queelius.github.io/algebraic.dist/reference/sampler.html).

## Examples

``` r
set.seed(123)
rexp_series(5, rates = c(0.5, 0.3, 0.2))
#> [1] 0.84345726 0.57661027 1.32905487 0.03157736 0.05621098
rexp_series(3, rates = c(0.5, 0.3, 0.2), keep_latent = TRUE)
#>            [,1]      [,2]       [,3]     [,4]
#> [1,] 0.63300243 0.6330024 9.08745488 2.401074
#> [2,] 0.09717816 0.6284546 0.09717816 1.405068
#> [3,] 0.29053361 0.2905336 3.34943353 1.885589
```
