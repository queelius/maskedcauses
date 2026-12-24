# Gradient of the log of `wei_series_prob`

Differentiates under the integral sign. Differencing the integral itself
would amplify its numerical error, and the Hessian differences the score
once more.

## Usage

``` r
wei_series_prob_score(lower, upper, shapes, scales, cind)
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

list with the gradients for `shapes` and `scales`
