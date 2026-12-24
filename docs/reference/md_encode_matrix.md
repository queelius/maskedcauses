# Encode a matrix as a data frame with prefixed column names

Converts a matrix to a data frame with columns named `var1, var2, ...`.

## Usage

``` r
md_encode_matrix(mat, var)
```

## Arguments

- mat:

  matrix to encode

- var:

  character prefix for the column names

## Value

a data frame with named columns

## Examples

``` r
mat <- matrix(1:6, nrow = 2, ncol = 3)
md_encode_matrix(mat, "x")
#>   x1 x2 x3
#> 1  1  3  5
#> 2  2  4  6
```
