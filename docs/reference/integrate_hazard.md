# Create a cumulative hazard function by integrating a hazard rate

Given a hazard rate function \\h(t)\\, returns a function computing
\\H(t) = \int_0^t h(u) du\\ via numerical integration.

## Usage

``` r
integrate_hazard(haz)
```

## Arguments

- haz:

  hazard rate function \\h(t, ...)\\

## Value

A function that computes the cumulative hazard at time t

## Examples

``` r
# Exponential hazard h(t) = lambda
haz <- function(t, ...) rep(0.5, length(t))
H <- integrate_hazard(haz)
H(2)  # Should be 1.0 (0.5 * 2)
#> [1] 1
```
