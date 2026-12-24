# Sample candidate sets for systems with unobserved components.

Candidate set generator. Requires columns for component probabilities
e.g., `q1,...,qm` where `qj` is the probability that the jth component
will be in the corresponding candidate set generated for that
observation in the `md` table.

## Usage

``` r
md_cand_sampler(df, prob = "q", candset = "x")
```

## Arguments

- df:

  (masked) data frame

- prob:

  column prefix for component probabilities, defaults to `q`, e.g.,
  `q1, q2, q3`.

- candset:

  column prefix for candidate sets (as Boolean matrix), defaults to `x`,
  e.g., `x1, x2, x3`.

## Value

Data frame with added Boolean candidate set columns (e.g.,
`x1, x2, ..., xm`).

## Examples

``` r
# Generate component lifetimes
set.seed(42)
mat <- matrix(rexp(9, rate = rep(c(0.5, 0.3, 0.2), each = 3)),
              nrow = 3, ncol = 3)
df <- md_encode_matrix(mat, "t")
df$t <- apply(mat, 1, min)
df$delta <- TRUE
df <- md_bernoulli_cand_c1_c2_c3(df, p = 0.5)
md_cand_sampler(df)
#>          t1        t2       t3         t delta  q1  q2  q3   x1   x2    x3
#> 1 0.3966736 0.1273063 1.569923 0.1273063  TRUE 0.5 1.0 0.5 TRUE TRUE FALSE
#> 2 1.3217905 1.5772554 2.050648 1.3217905  TRUE 1.0 0.5 0.5 TRUE TRUE FALSE
#> 3 0.5669821 4.8787571 5.957989 0.5669821  TRUE 1.0 0.5 0.5 TRUE TRUE  TRUE
```
