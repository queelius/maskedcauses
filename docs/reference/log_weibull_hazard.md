# Log hazard of Weibull components at a failure time

Evaluated on the log scale because `(t / scale)^(shape - 1)` underflows
to zero, or overflows, at parameter values an optimizer can easily
visit.

## Usage

``` r
log_weibull_hazard(t, shapes, scales)
```

## Arguments

- t:

  a single failure time

- shapes:

  shape parameters, or one shape shared by all components

- scales:

  scale parameters

## Value

vector of log hazards, one per component
