#' Thirty simulated two-component systems with masked causes
#'
#' The worked example of Usher and Guess (1989), used again by Usher (1996).
#' Lifetimes of two Weibull components were simulated for 30 series systems, and
#' the cause of failure was hidden for 14 systems chosen at random. No system was
#' censored. These are not field data.
#'
#' The simulation used shape 2 and scale 15 for component 1, and shape 2.2 and
#' scale 12 for component 2. Times are given to four decimals, as in Table I of
#' the 1989 paper. Table 1 of the 1996 paper prints them to three.
#'
#' Usher (1996) corrects the estimates of the 1989 paper. The maximum likelihood
#' estimates he prints are shape 2.543 and scale 15.372 for component 1, and
#' shape 2.187 and scale 12.540 for component 2. [wei_series_md_c1_c2_c3()] gives
#' 2.542, 15.376, 2.188 and 12.537. The log-likelihood is flat enough there that
#' the two differ by less than 0.00001 in log-likelihood. The value of the
#' log-likelihood printed in the paper, -93.97765, is 0.002 above the one
#' computed here.
#'
#' @format A data frame with 30 rows and 5 columns:
#' \describe{
#'   \item{t}{time to failure of the system}
#'   \item{omega}{type of observation, always `"exact"`}
#'   \item{x1, x2}{`TRUE` if the component is in the candidate set}
#'   \item{cause}{component that failed, known here because the data were
#'     simulated. The models do not use it.}
#' }
#' @source
#' Usher, J. S. and Guess, F. M. (1989). An iterative approach for estimating
#' component reliability from masked system life data. *Quality and Reliability
#' Engineering International*, 5(4), 257-261, Table I.
#' \doi{10.1002/qre.4680050403}
#'
#' Usher, J. S. (1996). Weibull component reliability-prediction in the presence
#' of masked data. *IEEE Transactions on Reliability*, 45(2), 229-232, Table 1.
#' \doi{10.1109/24.510806}
#' @examples
#' model <- wei_series_md_c1_c2_c3()
#' coef(fit(model)(usher_guess, par = c(2, 15, 2, 15), method = "BFGS"))
"usher_guess"

#' IBM PS/2 system test with masked causes
#'
#' A test of 682 system units of a type of IBM PS/2 computer, published by
#' Reiser, Guttman, Lin, Guess and Usher (1995). Eight systems failed. The other
#' 674 were removed while still working: 348 at 67 hours, 246 at 200 hours, 26 at
#' 800 hours and 54 at 4000 hours. A system is viewed as three components in
#' series: the planar (motherboard), the disc drives and the power supply. Some
#' failures could be traced only to a set of components.
#'
#' Two things limit what these data can show. The authors say that the times
#' were "suitably transformed", so they are not real hours, and a shape fitted to
#' them describes the transformed times. And four of the eight failures are
#' recorded at 1 hour, so the earliest failure times are not known apart from
#' each other.
#'
#' @format A data frame with 682 rows and 5 columns:
#' \describe{
#'   \item{t}{hours to failure or removal, on the transformed scale}
#'   \item{omega}{`"exact"` for a failure, `"right"` for a system removed while
#'     working}
#'   \item{x1}{`TRUE` if the planar may have caused the failure}
#'   \item{x2}{`TRUE` if the disc drives may have caused the failure}
#'   \item{x3}{`TRUE` if the power supply may have caused the failure}
#' }
#' @source
#' Reiser, B., Guttman, I., Lin, D. K. J., Guess, F. M. and Usher, J. S. (1995).
#' Bayesian inference for masked system lifetime data. *Applied Statistics*,
#' 44(1), 79-90, Table 1. \doi{10.2307/2986196}
#' @examples
#' subset(ibm_ps2, omega == "exact")
"ibm_ps2"
