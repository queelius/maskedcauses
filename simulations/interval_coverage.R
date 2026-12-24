# Coverage of the profile likelihood intervals of likelihood_interval().
#
# Usage: Rscript interval_coverage.R <cell 1-3> <seed> <replicates> <output.rds>
# Each run writes one data frame with a row per replicate, component and
# quantity. interval_coverage_summary.R puts the runs together.
#
# Five Weibull components, right-censored where 82.5% of systems have failed.
# Components 1 and 3 are examined: the hardest and the easiest to tell apart from
# a component that never fails.

library(maskedcauses)
args <- commandArgs(TRUE)
cell <- data.frame(n = c(90, 90, 50), p = c(0.215, 0.7, 0.215))[as.integer(args[1]), ]
set.seed(1000 * as.integer(args[1]) + as.integer(args[2]))

shape <- c(1.2576, 1.1635, 1.1308, 1.1802, 1.2034)
scale <- c(994.3661, 908.9458, 840.1141, 940.1342, 923.1631)
tau <- uniroot(function(t) sum((t / scale)^shape) + log(1 - 0.825), c(1, 5000),
               tol = 1e-8)$root
model <- wei_series_md_c1_c2_c3()

out <- lapply(seq_len(as.integer(args[3])), function(i) {
  data <- rdata(model)(theta = c(rbind(shape, scale)), n = cell$n, tau = tau,
                       p = cell$p)
  interval <- likelihood_interval(model, data, component = c(1, 3))
  j <- interval$component
  interval$truth <- ifelse(interval$quantity == "shape", shape[j],
    scale[j] * ifelse(interval$quantity == "mean", gamma(1 + 1 / shape[j]), 1))
  cbind(cell, replicate = i, interval, row.names = NULL)
})
saveRDS(do.call(rbind, out), args[4])
