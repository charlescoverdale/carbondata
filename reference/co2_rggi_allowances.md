# RGGI allowance distribution by state and year

Fetches the Regional Greenhouse Gas Initiative (RGGI) annual CO2
allowance distribution table from the public RGGI website. Covers the
states taking part in each year from 2009: between 9 and 11, and 11 in
2026.

## Usage

``` r
co2_rggi_allowances(year = NULL, refresh = FALSE)
```

## Arguments

- year:

  Integer year (2009-present). Default is the current year, or the year
  before, with a message, while RGGI has not published the current one.

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with one row per participating state plus a `"Total"` row:
`state` and one numeric column per measure in RGGI's table (allowance
budget, sold at auction, cost containment reserve, and so on; the set
varies a little by year). Cells RGGI marks `N/A` are `NA`.

## Details

**Units.** An RGGI allowance is for one short ton of CO2, which is 0.907
metric tonnes.

**Prices.** Clearing prices are not returned here. RGGI lists them, per
short ton, at
<https://www.rggi.org/auctions/auction-results/prices-volumes>.
[`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
with `jurisdiction = "RGGI"` gives them per metric tonne, which is 10.2%
more: divide by 1.1023 before multiplying by allowances.

## See also

Other compliance markets:
[`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md),
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md),
[`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md),
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  a <- co2_rggi_allowances(year = 2026)
})
#> ℹ Downloading RGGI allowance distribution for 2026...
options(op)
# }
```
