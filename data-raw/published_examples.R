# Two published masked data sets, typed in from the tables named below and
# checked against them. Run from the package directory.

candidates <- function(sets, m) {
  cand <- t(vapply(sets, function(set) seq_len(m) %in% set, logical(m)))
  colnames(cand) <- paste0("x", seq_len(m))
  as.data.frame(cand)
}

# Usher and Guess (1989), Table I. Usher (1996), Table 1 prints the same systems
# with times to three decimals and without the cause where it was masked.
usher_guess <- data.frame(
  t = c(2.9536, 3.6558, 4.6899, 4.9116, 5.7715, 5.8667, 5.9035, 5.9473, 6.0083,
        6.7428, 6.8419, 7.1702, 7.2764, 7.3056, 7.3913, 7.7065, 7.7968, 8.6810,
        8.8103, 9.9686, 10.0562, 10.5766, 10.9384, 11.9953, 12.4611, 13.7200,
        15.5686, 16.6299, 17.4406, 20.1413),
  omega = "exact",
  cause = c(2, 1, 2, 1, 2, 1, 1, 2, 2, 1, 2, 1, 2, 1, 2, 1, 2, 2, 2, 1, 1, 1, 1,
            1, 1, 1, 2, 1, 2, 2)
)
masked <- c(3, 4, 6, 7, 10, 12, 14, 17, 18, 20, 22, 23, 27, 28)
sets <- replace(as.list(usher_guess$cause), masked, list(1:2))
usher_guess <- cbind(usher_guess[c("t", "omega")], candidates(sets, 2),
                     cause = as.integer(usher_guess$cause))
stopifnot(nrow(usher_guess) == 30, length(masked) == 14)

# Reiser, Guttman, Lin, Guess and Usher (1995), Table 1 and its footnote
failures <- data.frame(t = c(1, 1, 1, 1, 16, 17, 21, 222), omega = "exact")
sets <- list(1, 1, c(1, 3), 1:3, 3, 2:3, 2, 2)
removed <- c(`67` = 348, `200` = 246, `800` = 26, `4000` = 54)
survivors <- data.frame(t = rep(as.numeric(names(removed)), removed),
                        omega = "right")
sets <- c(sets, rep(list(integer(0)), nrow(survivors)))
ibm_ps2 <- cbind(rbind(failures, survivors), candidates(sets, 3))
# The paper gives 682 systems and a total time on test of 309596 hours (p. 83)
stopifnot(nrow(ibm_ps2) == 682, sum(ibm_ps2$t) == 309596)

save(usher_guess, file = "data/usher_guess.rda", version = 2)
save(ibm_ps2, file = "data/ibm_ps2.rda", version = 2)
