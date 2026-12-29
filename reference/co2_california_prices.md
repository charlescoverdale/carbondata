# Prices at California's auctions

The price of an allowance at each quarterly auction that California
holds with Québec, and the lowest price allowed, in US dollars for a
metric tonne of CO2 equivalent. The first joint auction was in November
2014. California calls its system Cap-and-Invest now. It used to be
Cap-and-Trade.

## Usage

``` r
co2_california_prices(refresh = FALSE)
```

## Arguments

- refresh:

  `TRUE` to download the file again. By default a saved copy is used for
  7 days.

## Value

A data frame with one row for each auction, the oldest first:

- `joint_auction`, such as `"Joint Auction 1"`

- `quarter_year`, such as `"Q4 2014"`

- `settlement_price_usd`, the price at which the allowances sold, in US
  dollars

- `reserve_price_usd`, the lowest price allowed, in US dollars

## Details

The price is that of the Current Auction, which sells what CARB calls
current vintage allowances. Prices of the separate Advance Auction are
not in this file.

## Source and licence

California Air Resources Board (CARB), [Cap-and-Invest Program Data
Dashboard](https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard),
"Carbon Allowance Prices". CARB's [conditions of
use](https://ww2.arb.ca.gov/privacy-conditions-use) set no licence. The
information is offered as it is, and CARB asks you to link to its
website and not to copy information from there to another website.

## See also

Other United States:
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  tail(co2_california_prices())
})
#> ℹ Downloading California's auction prices.
#>       joint_auction quarter_year settlement_price_usd reserve_price_usd
#> 44 Joint Auction 44      Q3 2025                28.76             25.87
#> 45 Joint Auction 45      Q4 2025                28.32             25.87
#> 46 Joint Auction 46      Q1 2026                27.94             27.94
#> 47 Joint Auction 47      Q2 2026                28.81             27.94
#> 48 Joint Auction 48      Q3 2026                32.48             27.94
#> 49 Joint Auction 49      Q4 2026                32.88             27.94
options(op)
# }
```
