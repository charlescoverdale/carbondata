# EU ETS allowance (EUA) auction settlement prices

Fetches EU Allowance (EUA) primary-auction settlement prices from the
EEX public auction report. Auctions are held several times per week;
each year's file accumulates all auctions for that year. EEX publishes
these files from 2017. For earlier prices see
[`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md).

## Usage

``` r
co2_euets_price(from = NULL, to = NULL, year = NULL, refresh = FALSE)
```

## Arguments

- from, to:

  Optional character or Date. Date range. With `to` alone the range
  starts in 2017; with neither, only the current year is returned. The
  first auction of a year is held between 7 and 29 January. Until then
  the call returns the year before, with a message.

- year:

  Optional integer year, from 2017. If supplied, only the file for that
  year is fetched (faster than `from`/`to`).

- refresh:

  Re-download? Default `FALSE`.

## Value

A data frame, oldest auction first, with `date`, `auction_name`,
`contract`, `status`, `price_eur`, `min_bid_eur`, `max_bid_eur`,
`volume_t`. A cancelled auction has a price of `NA` but keeps the volume
offered: leave it out before adding up volumes. `status` is `NA` before
2020, when EEX did not publish it.

## Details

From 2017 to 2024 each year also has 5 to 8 auctions of aviation
allowances, a separate product with its own price. They have `contract`
`"EAA3"`; keep `"T3PA"` for general allowances only.

## See also

Other EU ETS:
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
[`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md),
[`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md),
[`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  prices <- co2_euets_price(year = 2025)
})
#> ℹ Downloading EEX EUA auction report for 2025...
options(op)
# }
```
