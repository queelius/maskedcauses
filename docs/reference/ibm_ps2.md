# IBM PS/2 system test with masked causes

A test of 682 system units of a type of IBM PS/2 computer, published by
Reiser, Guttman, Lin, Guess and Usher (1995). Eight systems failed. The
other 674 were removed while still working: 348 at 67 hours, 246 at 200
hours, 26 at 800 hours and 54 at 4000 hours. A system is viewed as three
components in series: the planar (motherboard), the disc drives and the
power supply. Some failures could be traced only to a set of components.

## Usage

``` r
ibm_ps2
```

## Format

A data frame with 682 rows and 5 columns:

- t:

  hours to failure or removal, on the transformed scale

- omega:

  `"exact"` for a failure, `"right"` for a system removed while working

- x1:

  `TRUE` if the planar may have caused the failure

- x2:

  `TRUE` if the disc drives may have caused the failure

- x3:

  `TRUE` if the power supply may have caused the failure

## Source

Reiser, B., Guttman, I., Lin, D. K. J., Guess, F. M. and Usher, J. S.
(1995). Bayesian inference for masked system lifetime data. *Applied
Statistics*, 44(1), 79-90, Table 1.
[doi:10.2307/2986196](https://doi.org/10.2307/2986196)

## Details

Two things limit what these data can show. The authors say that the
times were "suitably transformed", so they are not real hours, and a
shape fitted to them describes the transformed times. And four of the
eight failures are recorded at 1 hour, so the earliest failure times are
not known apart from each other.

## Examples

``` r
subset(ibm_ps2, omega == "exact")
#>     t omega    x1    x2    x3
#> 1   1 exact  TRUE FALSE FALSE
#> 2   1 exact  TRUE FALSE FALSE
#> 3   1 exact  TRUE FALSE  TRUE
#> 4   1 exact  TRUE  TRUE  TRUE
#> 5  16 exact FALSE FALSE  TRUE
#> 6  17 exact FALSE  TRUE  TRUE
#> 7  21 exact FALSE  TRUE FALSE
#> 8 222 exact FALSE  TRUE FALSE
```
