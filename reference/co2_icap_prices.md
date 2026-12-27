# ICAP Allowance Price Explorer

Fetches allowance prices across 20+ Emissions Trading Systems from the
International Carbon Action Partnership (ICAP) Allowance Price Explorer.
Covers EU ETS, UK ETS, California, RGGI, New Zealand, Korea, and other
jurisdictions with auction and secondary-market prices where available.

## Usage

``` r
co2_icap_prices(jurisdiction = NULL, include_download = FALSE, refresh = FALSE)
```

## Arguments

- jurisdiction:

  Optional character vector. Filter by jurisdiction name: a short name
  such as `"EU ETS"`, `"UK ETS"` or `"RGGI"`, an exact name, or part of
  one, in upper or lower case. When `NULL`, returns all. Use
  [`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md)
  to list the exact names.

- include_download:

  Logical. ICAP publishes a second "(download)" series for several
  systems: the same auctions, and a weekly average of secondary prices
  that ends six months earlier. It is the series ICAP offers for
  download. Excluded by default, so that a system does not appear twice
  in a chart or average. Set `TRUE` to keep it.

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than a day old.

## Value

A data frame with `date`, `jurisdiction`, `market_type` (`"primary"`
auction or `"secondary"`), `price`, `currency`, `price_usd`, and
`price_eur`. `price` is in the currency named in `currency`, which is
the system's own; `price_usd` and `price_eur` are ICAP's conversions of
it at monthly average exchange rates, for comparing systems. Swiss
auctions have been held in euros since November 2020, so `currency` is
`"EUR"` for those, although ICAP labels the whole Swiss series CHF.

The three prices are `NA` for an auction that did not clear, which ICAP
publishes as a price of zero (10 of the 12 New Zealand auctions between
2023 and March 2026, for example).

## Details

**How current it is.** ICAP updates the feed about once a quarter, so
the latest prices can be several months old. For the latest auctions use
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
and
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md).

**What a series holds.** EU ETS secondary prices are spot prices up to
2018 and December futures from 2019. RGGI prices are per metric tonne,
10.2% above the prices RGGI publishes per short ton: divide by 1.1023
before multiplying by allowances from
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md).

**Terms of use.** ICAP allows non-commercial use only, and asks for its
written permission before the data are reproduced: see the [terms of
use](https://icapcarbonaction.com/en/terms-use-and-documentation-notes-allowance-price-explorer).

## See also

Other aggregators:
[`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md),
[`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md),
[`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md),
[`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  prices <- co2_icap_prices(jurisdiction = "EU ETS")
})
#> ℹ Downloading ICAP Allowance Price Explorer data...
options(op)
# }
```
