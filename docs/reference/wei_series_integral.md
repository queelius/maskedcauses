# Integrate a Weibull series density term over an observation interval

Computes \\\int_a^b g(t) S(t) / t \\ dt\\, where \\S\\ is the system
survival function and \\g\\ is a combination of the cumulative hazards
\\H_j(t) = (t / \lambda_j)^{k_j}\\. The density has this form because
\\t h_j(t) = k_j H_j(t)\\.

## Usage

``` r
wei_series_integral(g, lower, upper, shapes, scales, abs.tol = 0)
```

## Arguments

- g:

  function of `cum_h` and `log_u`, matrices with a row per time and a
  column per component holding \\H_j(t)\\ and \\\log(t / \lambda_j)\\

- lower, upper:

  interval endpoints, with `lower >= 0`

- shapes:

  shape parameters for all components

- scales:

  scale parameters for all components

- abs.tol:

  absolute tolerance for stats::integrate

## Value

value of the integral

## Details

A shape below 1 makes the density unbounded at zero. Substituting \\v =
t^q\\, with \\q\\ the smallest shape, removes that singularity.
