# World Carbon Pricing Database (WCPD)

Fetches the World Carbon Pricing Database of Dolphin and Xiahou (2022)
for one country, state, or province: the carbon tax rate and emissions
trading price that apply to CO2 from each IPCC sector and fuel, by year
from 1989 to 2022.

## Usage

``` r
co2_rff_pricing(country, version = "v2025.0.0", refresh = FALSE)
```

## Arguments

- country:

  Character. Name of a country, state, or province. Spaces and
  underscores are the same. Country names follow the World Bank's:
  `"United Kingdom"`, `"Korea_Rep"`, `"Russian_Federation"`.

- version:

  Character. Git tag of the dataset release to read. Default
  `"v2025.0.0"`.

- refresh:

  Re-download? Default `FALSE`.

## Value

A data frame with one row per year, IPCC sector (`ipcc_code`), and fuel
(`Product`). `tax` and `ets` are 1 where a tax or a trading system
applies. `tax_rate_incl_ex_clcu` is the tax rate net of exemptions (the
highest, where fuels within a category are taxed at different rates) and
`ets_price` the allowance price, both per tonne of CO2 in the currency
in `tax_curr_code` and `ets_curr_code`. The `ets_2_` columns hold a
second trading system.

## Details

**National files hold national schemes only.** Canada and the United
States therefore show no carbon price. Their schemes are in the files
for provinces and states, such as `"British_Columbia"` and
`"California"`. There are also files for the provinces of China and the
prefectures and states of Japan and Mexico.

**Not the newest release.** The function reads the `v2025.0.0` release,
the last on GitHub: 201 national and 175 subnational files. On 30 May
2026 the publisher moved new releases to
<https://worldcarbonpricing.org>. For average prices to a more recent
year, from the same publisher, see
[`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md).

**Terms of use.** The database is licensed under CC BY-NC-ND 4.0, which
does not allow commercial use.

## References

Dolphin, G. and Xiahou, Q. (2022). "World carbon pricing database:
sources and methods." *Scientific Data*, 9, 573.
<doi:10.1038/s41597-022-01659-x>

## See also

Other aggregators:
[`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md),
[`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md),
[`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md),
[`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  uk <- co2_rff_pricing("United Kingdom")
})
#> ℹ Downloading World Carbon Pricing Database for United_Kingdom...
options(op)
# }
```
