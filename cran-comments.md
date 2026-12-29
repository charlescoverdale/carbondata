# CRAN submission comments: carbondata, next release after 0.2.2

## Reason for this submission

Several functions in 0.2.2 return wrong results without an error. For example,
`co2_euets_emissions()` counts shipping as power, industry and aviation, and
`co2_euets_allocations()` leaves out part of the free allowances. The package is cut
from 23 functions to 7, and those that stay are corrected. NEWS.md lists each fault,
and what to use in place of each removed function.

## R CMD check results

To be filled in from the final check before submission.

## Downstream dependencies

None: no reverse dependencies on 29 December 2026.

## Notes for CRAN reviewers

* Every example that downloads is wrapped in `try()` inside `\donttest{}`, and saves
  files in `tempdir()`.
* The tests need no internet. The live tests are skipped on CRAN.
