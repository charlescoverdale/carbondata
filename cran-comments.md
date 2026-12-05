# CRAN submission comments: carbondata 0.2.2

## Reason for this submission

Bug-fix release. CarbonPlan has paused its OffsetsDB dataset and has
published nothing since 1 June 2026. On 29 November that snapshot fell
outside the 180 days `co2_offsets_db()` searches back, so in carbondata
0.2.1 the function fails on every default call. It now returns the last
snapshot with a warning giving its age. The release also adds connect
and stall timeouts to every HTTP request, which had none, so an
unresponsive publisher can no longer hang a session or a check. It comes
five weeks after 0.2.1 because of the `co2_offsets_db()` failure.
Details in NEWS.md.

## R CMD check results

0 errors | 0 warnings | 2 notes (`R CMD check --as-cran --run-donttest`
with the remote incoming checks, R 4.5.2, macOS):

* Possibly invalid URL <https://carbonpricingdashboard.worldbank.org/>
  (HTTP 403). The World Bank dashboard host refuses automated requests
  from some networks, including the one this check ran on. The page
  loads in a browser, and automated requests from other networks
  (GitHub's servers among them) get it.
* Examples with elapsed time over 5 s: the `\donttest{}` examples for
  `co2_euets_emissions()`, `co2_euets_allocations()`, `co2_vrod()` and
  `co2_offsets_db()` download files from the publishers. The time is
  mostly the network; the most CPU any of them uses is about 6 s, reading
  the EU's verified-emissions workbook.

The check machine also printed a note about itself rather than the
package: "Skipping checking HTML validation" (its HTML Tidy is too old).

Tests that need the network are skipped on CRAN, and network examples
are wrapped in `try()` inside `\donttest{}`.

## Downstream dependencies

None on CRAN.
