# Exponential series systems (legacy convenience API)

These functions provide a base-R-style distribution API
(`d`/`p`/`q`/`r`/hazard/surv/mean) for exponential series systems and
are preserved for backwards compatibility. New code should construct a
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html)
object, which provides the same dist interface plus broader interop
(importance measures, structural importance, system signature, dual,
compositional operations).

## Details

A series system of m independent exponential components with rates
\\\lambda_1, \ldots, \lambda_m\\ has an exponential system lifetime with
rate \\\lambda = \sum \lambda_j\\.
