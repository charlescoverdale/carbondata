# Free allowances in the EU ETS

How many allowances every installation and airline in the EU Emissions
Trading System received free of charge, for each year since 2008. It
comes from the same file as
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md).

## Usage

``` r
co2_euets_allocations(
  country = NULL,
  year = NULL,
  file_year = NULL,
  scheme = c("ets1", "maritime", "ets2", "all"),
  refresh = FALSE
)
```

## Arguments

- country:

  Two-letter country codes, such as `c("DE", "PL")`. The default is all.
  `UK` and `EL` are taken as `GB` and `GR`.

- year:

  Years, from 2008. The default is all.

- file_year:

  The file to read, by its last year of data. The default is the newest.
  Older files show what was known at the time.

- scheme:

  `"ets1"` for power, industry and aviation, `"maritime"` for shipping,
  `"ets2"` for the coming system for buildings and road transport, or
  `"all"`. No file that the Commission offers today has any accounts of
  `"ets2"`. The column `scheme` keeps the parts of `"all"` apart.

- refresh:

  `TRUE` to download the file again. By default a saved copy is used for
  30 days, unless the Commission publishes a new file.

## Value

A data frame with one row for each account and year:

- `country`, `installation_id`, `installation_name`, `activity`,
  `scheme` and `year`, as in
  [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)

- `allocation_eua`, all free allowances. `NA` where none were given.

- `allocation_existing_eua`, those for existing installations (Article
  10a(1)) and for airlines

- `allocation_new_entrants_eua`, those from the new entrants' reserve
  (Article 10a(7))

- `allocation_art10c_eua`, those for modernising power stations (Article
  10c)

The last two are `NA` before 2013, when the file has one figure.

## Details

One allowance covers one tonne of CO2 equivalent. Operators who emit
more than they get have to buy the rest, at auction or from others.
Those who emit less can sell.

Since 2013 the file has free allowances in three parts, and
`allocation_eua` is their sum. The names of the articles are from the
file's own notes and refer to the [EU ETS
Directive](https://op.europa.eu/en/publication-detail/-/publication/1c8a1afb-f104-11ee-8e14-01aa75ed71a1/language-en),
here in its text of 1 March 2024.

Three small things in the file are left out: allowances that Iceland
gives to airlines (56,034 for 2025), allowances of the Swiss system, and
support for sustainable aviation fuel, of which the 2025 file has none.

## Source and licence

European Commission, [Union
Registry](https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en),
"Verified emissions". Content owned by the EU on that website is under
the [Creative Commons Attribution
4.0](https://creativecommons.org/licenses/by/4.0/) licence unless it
says otherwise: use it freely, name the source and say what you changed.
See the Commission's [legal
notice](https://commission.europa.eu/legal-notice_en).

## See also

Other EU ETS:
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  free <- co2_euets_allocations("DE", year = 2013:2025)
  tapply(free$allocation_eua, free$year, sum, na.rm = TRUE)
})
#> ℹ Downloading the EU ETS emissions file for 2025.
#>      2013      2014      2015      2016      2017      2018      2019      2020 
#> 174897491 170330419 164203067 159976646 155457003 151331327 146401304 141813249 
#>      2021      2022      2023      2024      2025 
#> 128283758 129091042 127872671 119829783 115226993 
options(op)
# }
```
