# Coverage of the profile likelihood intervals, from interval_coverage.R runs.
#
# Usage: Rscript interval_coverage_summary.R <folder with the .rds files>

runs <- list.files(commandArgs(TRUE)[1], "[.]rds$", full.names = TRUE)
results <- do.call(rbind, lapply(runs, readRDS))
# Data sets whose likelihood is unbounded have no interval
results <- results[!is.na(results$lower), ]
results$covered <- results$lower <= results$truth & results$truth <= results$upper
results$no_upper_limit <- is.infinite(results$upper)
cells <- results[c("quantity", "component", "p", "n")]
table <- aggregate(results[c("covered", "no_upper_limit")], cells, mean)
table$data_sets <- aggregate(results$covered, cells, length)$x
print(table, digits = 3)
