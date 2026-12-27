# UK ETS free allocations

Fetches the UK ETS free-allocation tables published by DESNZ on GOV.UK.

## Usage

``` r
co2_ukets_allocations(sector = c("installations", "aviation"), refresh = FALSE)
```

## Arguments

- sector:

  Character. `"installations"` (default) for stationary installations,
  `"aviation"` for aviation allocations.

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with one row per installation or operator, its details as
published, and columns by year, in allowances (tonnes of CO2e). For
installations each year has `(A) Allocation (Standard)`,
`(B) Allocation (NER)` from the new entrants' reserve, and
`(C) Allocation (Total)`. Where DESNZ gives a total but not its parts,
the parts are `NA`: that is so for 23 installations in 2026, whose
totals are provisional.

## Details

For installations there are two: one for 2021 to 2026, and one for 2027
(added on 22 December 2026). They are joined by installation, with the
names from the newer table, so some installations have figures from only
one of them. DESNZ marks with an asterisk after the name an installation
where part of the site closed in 2025 and the 2027 figure does not allow
for it yet. Allocations for 2028 to 2030 have not been published.

For aviation the table covers 2021 to 2025.

## See also

Other compliance markets:
[`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md),
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md),
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md),
[`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md),
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  alloc <- co2_ukets_allocations()
})
#> ℹ Resolving UK ETS installations allocation URL...
#> ℹ Downloading UK_ETS_Allocation_Table_for_2027.xlsx...
#> ℹ Downloading uk-ets-allocation-table-october-2026.xlsx...
options(op)
# }
```
