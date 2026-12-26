# EU ETS verified emissions

Fetches annual verified greenhouse-gas emissions for installations
covered by the EU Emissions Trading System, from the DG CLIMA Union
Registry bulk download. Coverage: ~10,000 stationary installations plus
~1,500 aircraft operators across the EU and EEA, and from 2024 shipping
companies. Emissions data from 2008 onwards; each file is published in
April and runs to the year before.

## Usage

``` r
co2_euets_emissions(
  country = NULL,
  year = NULL,
  file_year = NULL,
  scheme = c("ets1", "maritime", "ets2", "all"),
  refresh = FALSE
)
```

## Arguments

- country:

  Optional character vector of two-letter registry codes to filter (e.g.
  `c("DE", "FR", "PL")`). Greece is `GR` and the United Kingdom `GB` in
  the file; `EL` and `UK` are accepted too.

- year:

  Optional integer vector of emissions years, from 2008. When `NULL`,
  returns all years in the latest published file.

- file_year:

  Compliance year of the DG CLIMA file to use, which is the last year of
  data in it: the 2025 file was published in April 2026 and covers 2008
  to 2025. Default is the latest year available (see
  [`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md)).

- scheme:

  Which part of the file to return. `"ets1"` (default) is power,
  industry, and aviation. `"maritime"` is the shipping companies that
  joined the EU ETS for 2024. They are kept apart because they break the
  series, and because DG CLIMA reports their emissions in full, before
  the share that must be covered by allowances is applied (40% for 2024,
  70% for 2025 and all of it from 2026). `"ets2"` is the separate system
  for buildings, road transport, and small industry, which DG CLIMA has
  published in the same file as one account per member state; none of
  the files published as of December 2026 holds any. `"all"` returns
  every row: use the `scheme` column to keep the parts apart before
  summing. Accounts with an activity code this package does not know get
  the scheme `"unknown"`, appear only under `"all"`, and raise a
  warning.

- refresh:

  Logical. Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with columns `country`, `installation_id`,
`installation_name`, `activity`, `scheme`, `year`,
`verified_emissions_tco2e`, `allocation_eua`. For aircraft operators
`installation_name` is the operator's name. `allocation_eua` is total
free allocation;
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
splits it into its parts.

## What the totals cover

DG CLIMA's file leaves out installations and aircraft operators that
closed before 2013, so sums for 2008 to 2012 are lower than the official
totals for those years. Swiss ETS emissions of aircraft operators sit in
separate columns of the file and are not returned. A year in which an
operator reported nothing, or was excluded from the system, is `NA`.

## See also

Other EU ETS:
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md),
[`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md),
[`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
de <- co2_euets_emissions(country = "DE")
#> ℹ Loading verified_emissions_2025_en.xlsx from cache.
options(op)
# }
```
