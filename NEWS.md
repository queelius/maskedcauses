# maskedcauses (development version)

## Corrected results

* **Candidate sets coded 0/1 were misread.** All three models used the
  candidate columns to select components, which only works for `TRUE`/`FALSE`.
  Integer or numeric 0/1 columns, as `read.csv()` returns them, picked the
  wrong components and gave wrong likelihoods and estimates without a warning.
  They now mean the same as `TRUE`/`FALSE`. Refit any model whose data had
  candidate columns that were not logical; check with
  `sapply(df[c("x1", "x2")], class)`. Data from `rdata()` was always logical.
* **Weibull fits could converge to a false maximum.** `loglik()` and `score()`
  for both Weibull models dropped an exact failure whenever its hazard was too
  small for floating point. The row then cost nothing, when it should have
  counted heavily against those parameter values. An optimizer started far from
  the data could settle there and still report `converged = TRUE`. This was
  seen with starting scales about five times too large. Fits of
  `wei_series_md_c1_c2_c3()` and `wei_series_homogeneous_md_c1_c2_c3()` to data
  with exact failures are affected; exponential fits are not. To check an old
  fit, evaluate the new `loglik()` at the old estimate. If the value matches
  the one the fit reported, the fit stands. If not, refit.
* An exact failure recorded at time zero was dropped in the same way when the
  shapes were above 1. Its log-likelihood is now `-Inf`, because a Weibull
  density with shape above 1 is zero there. Check such rows before fitting.
* **Standard errors could be wrong for general Weibull fits when a component
  has a shape below 1 and some intervals start at zero.** That means `"left"`
  rows, and `"interval"` rows with `t = 0` such as failures found at the first
  inspection. The Hessian came from differencing a numerical integral twice,
  which amplified its error. In small single-inspection examples standard
  errors were off by up to a factor of three, in either direction, or `NaN`;
  in others they were right. The score is now integrated from exact derivatives, which is also
  faster. Recompute `vcov()` for such `wei_series_md_c1_c2_c3()` fits.
* The likelihood of `"left"` rows in the same model integrated from 1.5e-8
  instead of 0. The result depended on the unit of time and was too small by
  several percent for shapes near 0.2. Refit if a shape is below about 0.5 or
  the times are very small numbers. A left-censored row whose inspection came
  extremely late, at thousands of times the component scales, could get
  a likelihood near zero instead of near one. That is fixed as well.
* **`observe_periodic()` could record an inspection after the study had
  ended.** With `delta = 10` and `tau = 25`, a failure at 22 was reported as
  the interval 20 to 30. It is now 20 to 25. Data simulated with a `tau` that
  is not a multiple of `delta` gave estimates with a bias that does not shrink
  as the sample grows; simulate and fit again. Other schedules and real data
  are not affected. A failure exactly at `tau` now falls in the interval that
  ends there.
* Two configurations in the `censoring_comparison` vignette used such a
  schedule and have been simulated again. The numbers moved a little and the
  conclusions did not.

## Documentation

* Both references in the package description had DOIs that led to unrelated
  papers. They now point to Lin, Usher, and Guess (1993) and Craiu and Reiser
  (2006).
* The README quick start used fields that do not exist and stopped with an
  error. The README also said a `delta` column could replace `omega`; it
  cannot.

# maskedcauses 0.10.0

## Soft deprecation: exp_series functional API

The exponential-series convenience functions (`dexp_series`,
`pexp_series`, `qexp_series`, `rexp_series`, `hazard_exp_series`,
`surv.exp_series`, `mean.exp_series`) are now thin wrappers that derive
the aggregate exponential rate from `dist.structure::exp_series()`, the
canonical constructor for series-of-exponential distributions. The base
R `dexp`/`pexp`/`qexp`/`rexp` functions are used for the actual
computation to avoid S3 dispatch ambiguity (both packages register
methods named like `surv.exp_series` and `mean.exp_series` but on
different underlying object shapes).

The functions remain in maskedcauses for backwards compatibility, but
new code should construct an explicit `dist.structure` object:

    sys <- dist.structure::exp_series(rates)
    algebraic.dist::surv(sys)(t)
    algebraic.dist::cdf(sys)(t)
    algebraic.dist::sampler(sys)(n)
    mean(sys)

The dist.structure form composes with the wider dist.structure
ecosystem (importance measures, system signature, structural importance,
dual, compositional operations) that the legacy functional API does
not expose.

## Internal changes

* Adds `dist.structure` and `algebraic.dist` to Imports
  (`algebraic.dist` was previously in Suggests).
* No public API removals. All existing test cases pass.

# maskedcauses 0.9.2

* Save and restore graphical parameters (`par()`) in all vignettes, as
  requested by CRAN reviewer.

# maskedcauses 0.9.1

* Fix Unicode characters in roxygen documentation that broke LaTeX PDF manual
  generation on Windows (replaced with `\eqn{}` markup).
* Fix unescaped braces in Rd math notation.

# maskedcauses 0.9.0

* Initial CRAN submission.
* Likelihood models for exponential, homogeneous Weibull, and heterogeneous
  Weibull series systems with masked component cause of failure.
* Composable observation functors for right, left, interval, and mixed
  censoring schemes.
* Analytical log-likelihood, score, and Hessian for exponential model.
* Closed-form left/interval censoring for homogeneous Weibull.
* Numerical integration for heterogeneous Weibull left/interval censoring.
