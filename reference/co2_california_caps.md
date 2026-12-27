# California allowance budgets

Fetches the allowance budgets of California's Cap-and-Invest programme
(formerly Cap-and-Trade) by vintage year.

## Usage

``` r
co2_california_caps(refresh = FALSE)
```

## Arguments

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with one row per part of the budget and one column per
vintage year, 2013 to 2030, in allowances (tonnes of CO2e). For 2013 to
2026 there is no row for the cap itself: add the parts to get it. For
2027 to 2030 only the budget and the reserve are given.

## See also

Other compliance markets:
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md),
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md),
[`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md),
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  caps <- co2_california_caps()
})
#> ℹ Downloading California overall caps...
options(op)
# }
```
