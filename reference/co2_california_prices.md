# California Cap-and-Invest auction settlement prices

Fetches the California Air Resources Board auction settlement price time
series for the programme formerly called Cap-and-Trade, updated
quarterly after each joint California- Quebec auction. The series starts
with the first joint auction, in the fourth quarter of 2014.

## Usage

``` r
co2_california_prices(refresh = FALSE)
```

## Arguments

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with `joint_auction`, `quarter_year` (such as `"Q3 2024"`),
`settlement_price_usd`, `reserve_price_usd`.

## See also

Other compliance markets:
[`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md),
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md),
[`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md),
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  prices <- co2_california_prices()
})
#> ℹ Downloading California auction prices...
options(op)
# }
```
