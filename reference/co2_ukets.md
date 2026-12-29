# Emissions in the UK ETS

The verified emissions of every installation and airline in the UK
Emissions Trading Scheme, and whether enough allowances were handed in
for them, for each year since the scheme started in 2021. The registry
publishes them after the deadline of 30 April.

## Usage

``` r
co2_ukets(refresh = FALSE)
```

## Arguments

- refresh:

  `TRUE` to download the report again. By default a saved copy is used
  for 7 days, unless the registry publishes a new report.

## Value

A data frame with one row for each account and year:

- `regulator`: `EA` (England and most airlines), `SEPA` (Scotland),
  `NRW` (Wales), `DAERA` (Northern Ireland) or `OPRED` (offshore)

- `account_holder`, `account_type`, `account_status`, `operator_id` and
  `permit_id`

- `installation_name`, `NA` for an airline

- `first_year` and `last_year` of verified emissions. `last_year` is
  `NA` for most open accounts, but not for all of them: `account_status`
  says which are open

- `nace` and `nace_description`, the industry

- `year`

- `verified_emissions_tco2e`, in tonnes of CO2 equivalent. `NA` where
  the report has no figure: none was reported by the deadline, or the
  account was not in the scheme

- `excluded`, `TRUE` where the report has the word "EXCLUDED" in place
  of a figure. Its notes explain the word only for the surrender status,
  below

- `surrender_status`: `A`, enough allowances were handed in by the
  deadline for all emissions so far. `B`, too few. `C`, emissions were
  not reported in time. `NOT_APPLICABLE`, the operator had not started.
  `EXCLUDED`, an airline account whose holder has never been an aircraft
  operator under the rules of the scheme. `NA`, the report has no
  status.

- `cumulative_emissions_tco2e` and `cumulative_surrenders`, totals of
  the account over all years. They are the same in each of its rows, so
  do not add them up.

A year is left out while the report has a column for it but no figures.

## What the figures are

Tonnes of CO2 equivalent, checked by an independent verifier. The scheme
covers energy intensive industry, power generation and aviation, and
domestic shipping from 1 July 2026. Power stations in Northern Ireland
are not here: they stayed in the EU ETS, and
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
has them under `XI`. From 2005 to 2020 the United Kingdom was in the EU
ETS, where its code is `GB`.

## Source and licence

UK Emissions Trading Registry, [UK ETS Public
Reports](https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports.html),
"Compliance Report". The registry's page names no licence. The default
for most UK government information is the [Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/):
use it freely and name the source.

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  uk <- co2_ukets()
  tapply(uk$verified_emissions_tco2e, uk$year, sum, na.rm = TRUE)
})
#> ℹ Downloading the UK ETS compliance report for 2026.
#>      2021      2022      2023      2024      2025 
#> 107870492 110549389  96677749  85610495  79716174 
options(op)
# }
```
