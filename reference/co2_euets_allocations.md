# EU ETS free allowance allocations

Returns free allowance allocations per installation per year, from 2008.
Same source file as
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md).

## Usage

``` r
co2_euets_allocations(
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

A data frame with `country`, `installation_id`, `installation_name`,
`activity`, `scheme`, `year`, `allocation_eua` (the total), and its
parts `allocation_existing_eua` (Article 10a(1), or an aircraft
operator's free allocation), `allocation_new_entrants_eua`, and
`allocation_art10c_eua`. Before 2013 the file gives one figure, so the
last two are `NA`.

## Details

`allocation_eua` is the total an installation received free of charge.
From 2013 the file splits it into three parts, returned beside the
total: allowances for existing installations under Article 10a(1) of the
EU ETS Directive, allowances from the new entrants' reserve (Article
10a(7)), and transitional allowances for modernising electricity
generation (Article 10c). The European Environment Agency adds up the
same three parts for "freely allocated allowances" in its EU ETS data
viewer.

Two small items in the file are not included: allowances issued to
aircraft operators by Iceland (56,034 in 2025) and Swiss ETS allowances.

## References

European Environment Agency. EU Emissions Trading System data viewer.
<https://www.eea.europa.eu/en/analysis/maps-and-charts/emissions-trading-viewer-1-dashboards>

## See also

Other EU ETS:
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
[`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md),
[`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md),
[`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
alloc <- co2_euets_allocations(country = "DE")
#> ℹ Downloading DG CLIMA verified_emissions file for 2025...
options(op)
# }
```
