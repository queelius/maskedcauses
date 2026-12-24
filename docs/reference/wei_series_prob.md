# Probability that a Weibull series system fails in an interval

Probability of failing between `lower` and `upper` from a cause in the
candidate set: the likelihood contribution of a left-censored
(`lower = 0`) or interval-censored observation.

## Usage

``` r
wei_series_prob(lower, upper, shapes, scales, cind)
```

## Arguments

- lower, upper:

  interval endpoints, with `lower >= 0`

- shapes:

  shape parameters for all components

- scales:

  scale parameters for all components

- cind:

  logical vector indicating which components are in candidate set

## Value

the probability
