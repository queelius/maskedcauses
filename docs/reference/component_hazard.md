# Component hazard function

Returns a closure computing the hazard function h_j(t; theta) for the
j-th component. The returned function takes the full parameter vector
`par` and extracts the relevant component parameters internally.

## Usage

``` r
component_hazard(model, j, ...)
```

## Arguments

- model:

  a likelihood model object

- j:

  component index (integer from 1 to m)

- ...:

  additional arguments passed to the returned closure (e.g., covariates
  for proportional hazards extensions)

## Value

a function with signature `function(t, par, ...)` computing h_j(t)

## Examples

``` r
model <- exp_series_md_c1_c2_c3()
h1 <- component_hazard(model, j = 1)
h1(t = 1.0, par = c(0.5, 0.3, 0.2))
#> [1] 0.5
```
