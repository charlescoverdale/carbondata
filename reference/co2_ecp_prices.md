# Emissions-weighted carbon prices (ECP)

Fetches the emissions-weighted carbon price dataset published at
<https://worldcarbonpricing.org>: the average price paid per tonne
across all of a jurisdiction's emissions, those with no price counted as
zero. It is derived from the World Carbon Pricing Database
([`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md)).

## Usage

``` r
co2_ecp_prices(
  level = c("jurisdiction", "sector", "coverage", "coverage_sector", "region"),
  gas = "CO2",
  country = NULL,
  refresh = FALSE
)
```

## Arguments

- level:

  Character. One of `"jurisdiction"` (default), `"sector"`,
  `"coverage"`, `"coverage_sector"`, or `"region"`.

- gas:

  Character. Greenhouse gas: `"CO2"` (default), `"CH4"`, or `"N2O"`.

- country:

  Optional character vector of jurisdiction names to filter (matched
  case-insensitively, e.g. `"United Kingdom"`).

- refresh:

  Re-download? Default `FALSE`. Cached copies refresh automatically
  after 30 days.

## Value

A data frame with one row per jurisdiction and year. Prices are in
constant 2021 US dollars per tonne, converted at the 2019 exchange rate
and adjusted for each country's inflation.

In the names of the price columns, `ets` is the part from emissions
trading, `tax` the part from carbon taxes, and `all` their sum. `jurCO2`
averages over all of the jurisdiction's CO2 emissions and `jurGHG` over
all of its greenhouse gases. `supra` columns give what a state or
province contributes to its country's average, and are `NA` for
countries.

Countries, their states and provinces, and `World` are rows of the same
table, so do not add or average over all of them.

## Details

`level = "jurisdiction"` returns average effective carbon prices by
jurisdiction and year and `"sector"` disaggregates by IPCC sector.
Coverage shares, the fraction of emissions subject to a price, come from
`"coverage"` (by jurisdiction) and `"coverage_sector"`.

`"region"` is accepted because the publisher documents the endpoint, but
their server currently has no data file behind it for any gas; the call
errors with that explanation until they restore it. Their `"sector"` and
`"coverage_sector"` files are also unusable as of December 2026: every
country is run together into one row per sector and year. The function
checks for this and stops, and will return the data again once the
publisher repairs the files.

**Terms of use.** The data are for non-commercial use: the publisher's
website gives the licence as CC BY-NC-SA 4.0.

## References

Dolphin, G. and Merkle, M. (2024). "Emissions-weighted carbon price:
sources and methods." *Scientific Data*, 11, 1017.
<doi:10.1038/s41597-024-03121-6>

## See also

Other aggregators:
[`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md),
[`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md),
[`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md),
[`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  ecp <- co2_ecp_prices(country = "United Kingdom")
})
#> ℹ Downloading ECP jurisdiction data...
options(op)
# }
```
