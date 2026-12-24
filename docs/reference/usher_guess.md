# Thirty simulated two-component systems with masked causes

The worked example of Usher and Guess (1989), used again by Usher
(1996). Lifetimes of two Weibull components were simulated for 30 series
systems, and the cause of failure was hidden for 14 systems chosen at
random. No system was censored. These are not field data.

## Usage

``` r
usher_guess
```

## Format

A data frame with 30 rows and 5 columns:

- t:

  time to failure of the system

- omega:

  type of observation, always `"exact"`

- x1, x2:

  `TRUE` if the component is in the candidate set

- cause:

  component that failed, known here because the data were simulated. The
  models do not use it.

## Source

Usher, J. S. and Guess, F. M. (1989). An iterative approach for
estimating component reliability from masked system life data. *Quality
and Reliability Engineering International*, 5(4), 257-261, Table I.
[doi:10.1002/qre.4680050403](https://doi.org/10.1002/qre.4680050403)

Usher, J. S. (1996). Weibull component reliability-prediction in the
presence of masked data. *IEEE Transactions on Reliability*, 45(2),
229-232, Table 1.
[doi:10.1109/24.510806](https://doi.org/10.1109/24.510806)

## Details

The simulation used shape 2 and scale 15 for component 1, and shape 2.2
and scale 12 for component 2. Times are given to four decimals, as in
Table I of the 1989 paper. Table 1 of the 1996 paper prints them to
three.

Usher (1996) corrects the estimates of the 1989 paper. The maximum
likelihood estimates he prints are shape 2.543 and scale 15.372 for
component 1, and shape 2.187 and scale 12.540 for component 2.
[`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)
gives 2.542, 15.376, 2.188 and 12.537. The log-likelihood is flat enough
there that the two differ by less than 0.00001 in log-likelihood. The
value of the log-likelihood printed in the paper, -93.97765, is 0.002
above the one computed here.

## Examples

``` r
model <- wei_series_md_c1_c2_c3()
coef(fit(model)(usher_guess, par = c(2, 15, 2, 15), method = "BFGS"))
#> [1]  2.541708 15.378810  2.187689 12.536826
```
