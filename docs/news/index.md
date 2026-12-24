# Changelog

## maskedcauses 0.11.0

### New features

- `drop1(model, data = data)` refits a model without each component and
  reports how far the log-likelihood falls. If it falls by no more than
  0.01, the data are explained as well by a system in which that
  component never fails, and an estimate for it means nothing.
- `likelihood_interval(model, data)` gives profile likelihood intervals
  for the shape, scale and mean life of each component (rate and mean
  life in the exponential model). A limit is `Inf`, or 0, when the data
  set none. That is decided by refitting without the component. The
  generic comes from `likelihood.model`.
- **[`fit()`](https://generics.r-lib.org/reference/fit.html) on
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)
  now warns when the likelihood has no maximum.** This happens when the
  last recorded time is a failure and one of its candidate components
  was never found to be the only suspect in an earlier failure. The two
  functions above give the same warning, which has the class
  `"unbounded_likelihood"`. The estimates themselves are the same as
  without the warning.
- Two published data sets: `usher_guess`, 30 simulated two-component
  systems from Usher and Guess (1989) and Usher (1996), and `ibm_ps2`, a
  test of 682 IBM PS/2 computers from Reiser and others (1995). The fit
  to the first agrees with the estimates printed in 1996.
- A new vignette, `masked_data_limits`, shows on the IBM data how one
  diagnosis can decide whether the data say anything about a component.

### Corrected results

- **Candidate sets coded 0/1 were misread.** All three models used the
  candidate columns to select components, which only works for
  `TRUE`/`FALSE`. Integer or numeric 0/1 columns, as
  [`read.csv()`](https://rdrr.io/r/utils/read.table.html) returns them,
  picked the wrong components and gave wrong likelihoods and estimates
  without a warning. They now mean the same as `TRUE`/`FALSE`. Refit any
  model whose data had candidate columns that were not logical; check
  with `sapply(df[c("x1", "x2")], class)`. Data from
  [`rdata()`](https://queelius.github.io/likelihood.model/reference/rdata.html)
  was always logical.

- **Weibull fits could converge to a false maximum.**
  [`loglik()`](https://queelius.github.io/likelihood.model/reference/loglik.html)
  and
  [`score()`](https://queelius.github.io/likelihood.model/reference/score.html)
  for both Weibull models dropped an exact failure whenever its hazard
  was too small for floating point. The row then cost nothing, when it
  should have counted heavily against those parameter values. An
  optimizer started far from the data could settle there and still
  report `converged = TRUE`. This was seen with starting scales about
  five times too large. When the shapes differ a lot it also happened
  from sensible starting values, such as the fit of the common-shape
  model. Fits of
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)
  and
  [`wei_series_homogeneous_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_homogeneous_md_c1_c2_c3.md)
  to data with exact failures are affected; exponential fits are not. To
  check an old fit, evaluate the new
  [`loglik()`](https://queelius.github.io/likelihood.model/reference/loglik.html)
  at the old estimate. If the value differs from the one the fit
  reported, refit. If it matches, the fit was not at a false maximum,
  but it may still have stopped short of the true one (next item).

- **Fits could stop short of the maximum and report convergence.** That
  fault was in the solver of `likelihood.model` before version 1.1.0,
  which this version requires. The solver now reports `converged = TRUE`
  only after checking that the estimate is close to a maximum. Install
  both new versions before refitting.

- **The power figures in the `model_selection` vignette were wrong.**
  Both faults above were in the simulation behind it. Of its 1200
  general Weibull fits, 276 were at a false maximum: all 200 at a shape
  CV of 50%, 72 at 30% and 4 at 20%. Another 901 had stopped short of
  the maximum, which made the test look weaker than it is. All 1200 data
  sets were drawn again from their original seeds and refitted, and each
  fit was checked to be at a maximum. The rejection rates of the test
  for unequal shapes, at n = 500, are:

  | Shape CV         | 0%    | 5%    | 10%   | 20%   | 30%   | 50%   |
  |------------------|-------|-------|-------|-------|-------|-------|
  | Published before | 0.045 | 0.050 | 0.145 | 0.350 | 0.860 | 1.000 |
  | Corrected        | 0.055 | 0.080 | 0.235 | 0.675 | 0.965 | 1.000 |

  The AIC and BIC table and the guidelines changed with them. If you
  planned a study with the old figures, it has more power than they
  said.

- **Times recorded in very small units gave no standard errors.**
  Numerical derivatives used a fixed step for parameters below about
  2e-5, so a Weibull fit with scales near 1e-6 returned missing standard
  errors and `converged = FALSE`. The steps now follow the size of each
  parameter.

- An exact failure recorded at time zero was dropped in the same way
  when the shapes were above 1. Its log-likelihood is now `-Inf`,
  because a Weibull density with shape above 1 is zero there. Check such
  rows before fitting.

- **Standard errors could be wrong for general Weibull fits when a
  component has a shape below 1 and some intervals start at zero.** That
  means `"left"` rows, and `"interval"` rows with `t = 0` such as
  failures found at the first inspection. The Hessian came from
  differencing a numerical integral twice, which amplified its error. In
  small single-inspection examples standard errors were off by up to a
  factor of three, in either direction, or `NaN`; in others they were
  right. The score is now integrated from exact derivatives, which is
  also faster. Recompute [`vcov()`](https://rdrr.io/r/stats/vcov.html)
  for such
  [`wei_series_md_c1_c2_c3()`](https://queelius.github.io/maskedcauses/reference/wei_series_md_c1_c2_c3.md)
  fits.

- The likelihood of `"left"` rows in the same model integrated from
  1.5e-8 instead of 0. The result depended on the unit of time and was
  too small by several percent for shapes near 0.2. Refit if a shape is
  below about 0.5 or the times are very small numbers. A left-censored
  row whose inspection came extremely late, at thousands of times the
  component scales, could get a likelihood near zero instead of near
  one. That is fixed as well.

- **[`observe_periodic()`](https://queelius.github.io/maskedcauses/reference/observe_periodic.md)
  could record an inspection after the study had ended.** With
  `delta = 10` and `tau = 25`, a failure at 22 was reported as the
  interval 20 to 30. It is now 20 to 25. Data simulated with a `tau`
  that is not a multiple of `delta` gave estimates with a bias that does
  not shrink as the sample grows; simulate and fit again. Other
  schedules and real data are not affected. A failure exactly at `tau`
  now falls in the interval that ends there, also when `tau` is a
  multiple of `delta` only up to rounding, as with `delta = 0.3` and
  `tau = 0.9`.

- Two configurations in the `censoring_comparison` vignette used such a
  schedule and have been simulated again. The numbers moved a little and
  the conclusions did not.

### Documentation

- Both references in the package description had DOIs that led to
  unrelated papers. They now point to Lin, Usher, and Guess (1993) and
  Craiu and Reiser (2006).
- The README quick start used fields that do not exist and stopped with
  an error, and used a `theta` that was never defined. The README also
  said a `delta` column could replace `omega`; it cannot.
- The `framework` and `weibull_series` vignettes showed general Weibull
  fits that had run out of steps before reaching the maximum. They now
  use `method = "BFGS"` and reach it. No conclusion changed.

## maskedcauses 0.10.0

CRAN release: 2026-05-23

### Soft deprecation: exp_series functional API

The exponential-series convenience functions (`dexp_series`,
`pexp_series`, `qexp_series`, `rexp_series`, `hazard_exp_series`,
`surv.exp_series`, `mean.exp_series`) are now thin wrappers that derive
the aggregate exponential rate from
[`dist.structure::exp_series()`](https://rdrr.io/pkg/dist.structure/man/exp_series.html),
the canonical constructor for series-of-exponential distributions. The
base R `dexp`/`pexp`/`qexp`/`rexp` functions are used for the actual
computation to avoid S3 dispatch ambiguity (both packages register
methods named like `surv.exp_series` and `mean.exp_series` but on
different underlying object shapes).

The functions remain in maskedcauses for backwards compatibility, but
new code should construct an explicit `dist.structure` object:

``` R
sys <- dist.structure::exp_series(rates)
algebraic.dist::surv(sys)(t)
algebraic.dist::cdf(sys)(t)
algebraic.dist::sampler(sys)(n)
mean(sys)
```

The dist.structure form composes with the wider dist.structure ecosystem
(importance measures, system signature, structural importance, dual,
compositional operations) that the legacy functional API does not
expose.

### Internal changes

- Adds `dist.structure` and `algebraic.dist` to Imports
  (`algebraic.dist` was previously in Suggests).
- No public API removals. All existing test cases pass.

## maskedcauses 0.9.2

CRAN release: 2026-03-08

- Save and restore graphical parameters
  ([`par()`](https://rdrr.io/r/graphics/par.html)) in all vignettes, as
  requested by CRAN reviewer.

## maskedcauses 0.9.1

- Fix Unicode characters in roxygen documentation that broke LaTeX PDF
  manual generation on Windows (replaced with `\eqn{}` markup).
- Fix unescaped braces in Rd math notation.

## maskedcauses 0.9.0

- Initial CRAN submission.
- Likelihood models for exponential, homogeneous Weibull, and
  heterogeneous Weibull series systems with masked component cause of
  failure.
- Composable observation functors for right, left, interval, and mixed
  censoring schemes.
- Analytical log-likelihood, score, and Hessian for exponential model.
- Closed-form left/interval censoring for homogeneous Weibull.
- Numerical integration for heterogeneous Weibull left/interval
  censoring.
