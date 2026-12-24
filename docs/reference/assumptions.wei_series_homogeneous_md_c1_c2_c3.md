# Assumptions for `wei_series_homogeneous_md_c1_c2_c3` model.

Returns the assumptions made by this likelihood model.

## Usage

``` r
# S3 method for class 'wei_series_homogeneous_md_c1_c2_c3'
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
assumptions(wei_series_homogeneous_md_c1_c2_c3())
#> [1] "iid observations"                                                            
#> [2] "Weibull component lifetimes with COMMON shape parameter"                     
#> [3] "series system configuration"                                                 
#> [4] "system lifetime is Weibull with shape k and scale (sum(scale_j^(-k)))^(-1/k)"
#> [5] "C1: failed component is in candidate set with probability 1"                 
#> [6] "C2: uniform probability for candidate sets given component cause"            
#> [7] "C3: masking probabilities independent of system parameters"                  
```
