# Assumptions for `exp_series_md_c1_c2_c3` model.

Returns the assumptions made by this likelihood model.

## Usage

``` r
# S3 method for class 'exp_series_md_c1_c2_c3'
assumptions(model, ...)
```

## Arguments

- model:

  the likelihood model object

- ...:

  additional arguments (ignored)

## Value

character vector of assumptions

## Examples

``` r
assumptions(exp_series_md_c1_c2_c3())
#> [1] "iid observations"                                                
#> [2] "exponential component lifetimes"                                 
#> [3] "series system configuration"                                     
#> [4] "C1: failed component is in candidate set with probability 1"     
#> [5] "C2: uniform probability for candidate sets given component cause"
#> [6] "C3: masking probabilities independent of system parameters"      
```
