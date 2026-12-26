# UK ETS verified emissions and surrenders

Fetches the UK Emissions Trading Scheme Section 4 compliance report
(verified emissions and allowance surrenders per account per scheme
year), published annually by the UK Emissions Trading Registry after the
30 April reconciliation deadline.

## Usage

``` r
co2_ukets(refresh = FALSE)
```

## Arguments

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with one row per account-year: the account's details as
published, `year`, `Recorded emissions` (numeric, tonnes of CO2e),
`Emissions note` (`"EXCLUDED"` or `"N/A"` where the report has that in
place of a figure), and `Static surrender status`.
`Cumulative emissions` and `Cumulative surrenders` are totals for the
account over all years, so they repeat on each of its rows and should
not be summed.

## See also

Other compliance markets:
[`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md),
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md),
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md),
[`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  uk <- co2_ukets()
})
#> ℹ Resolving UK ETS compliance report URL...
#> ℹ Downloading UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx...
options(op)
# }
```
