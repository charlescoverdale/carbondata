# RGGI state proceeds by auction

Fetches allowances sold and proceeds for one RGGI state at each auction
since 2008, from the per-state XLSX files on rggi.org. Allowances are
for one short ton (0.907 metric tonnes) of CO2. The columns are the same
for every state, so states can be combined with
[`rbind()`](https://rdrr.io/r/base/cbind.html).

## Usage

``` r
co2_rggi_state_proceeds(state, refresh = FALSE)
```

## Arguments

- state:

  Two-letter state code (one of: CT, DE, MA, MD, ME, NH, NJ, NY, RI, VA,
  VT).

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with one row per auction: `auction`, numeric columns for
allowances sold and proceeds (USD) by control period,
`Total Allowances Sold`, `Total Auction Proceeds`, and `state`. The
figures are for that auction alone, not cumulative. A cell is `NA` where
the state sold nothing for that control period. Virginia and New Jersey
have a row such as `"Auctions 63-72"` for a run of auctions they took no
part in.

## See also

Other compliance markets:
[`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md),
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md),
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md),
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  ny <- co2_rggi_state_proceeds("NY")
})
#> ℹ Downloading RGGI NY proceeds...
options(op)
# }
```
