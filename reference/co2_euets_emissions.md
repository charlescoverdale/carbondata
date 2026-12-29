# Emissions in the EU ETS

The verified emissions of every power station, factory, airline and
shipping company in the EU Emissions Trading System, for each year since
2008.

## Usage

``` r
co2_euets_emissions(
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

  Years of emissions, from 2008. The default is all.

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

- `country`, `installation_id` and `installation_name`. The two
  together, not the number alone, identify an account.

- `activity`, the Commission's code: 20 burning fuels (mostly power
  stations), 21 oil refining, 24 iron and steel, 29 cement, 30 lime, 35
  and 36 pulp and paper, 42 bulk chemicals, 10 aircraft, 50 shipping.
  The sheet "activity codes" of the file has all.

- `scheme`, as above. `"unknown"` marks a code that this version does
  not know. Such accounts come only with `"all"`, and a warning.

- `year`

- `verified_emissions_tco2e`, in tonnes of CO2 equivalent. `NA` for a
  year with no report or outside the system.

- `allocation_eua`, allowances received free of charge.
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  splits them.

## What the figures are

Tonnes of CO2 equivalent, as reported by each operator and checked by an
independent verifier. `installation_name` is the name of an airline or a
shipping company where the account belongs to one.

The system covers electricity and heat, manufacturing, aviation and,
since 2024, shipping, in the EU, Iceland, Liechtenstein and Norway. In
2025 that was about 37 per cent of the EU's greenhouse gas emissions.
Road transport, homes, farming and small businesses are not in these
figures.

## What to watch for

- The latest year is incomplete:

  The file is made about 1 April, before every operator has reported.
  Later files raised the last year's total by 1 to 12 per cent. Leave
  the last year out, or compare the accounts that reported in both
  years. A warning says how much is missing.

- The United Kingdom:

  It left after 2020, so `GB` has no figures from 2021. Leave `GB` out
  of every year to compare years on either side. Power stations in
  Northern Ireland stayed in, and have the code `XI` in every year.

- Airlines:

  `country` is the state that looks after an airline, not where it
  flies. Airlines cannot be compared across the years, with or without
  `GB`. After 2020 flights from Britain no longer count. The accounts of
  British airlines moved to Spain, Italy and other countries with their
  earlier figures, but easyJet's old account, with 4.3 million tonnes in
  2013, stayed under `GB`. Since 2024 more flights to and from outermost
  regions, such as the Canary Islands, count.

- Shipping:

  It joined in 2024 and is left out unless you ask for it, because it
  breaks the series. The figures are all the emissions that a company
  reported. Allowances are due on only 40 per cent of them for 2024 and
  70 per cent for 2025.

- 2012 and before:

  More industries and gases were added in 2013, and the Commission says
  that later years are not directly comparable with earlier ones.
  Accounts that closed before 2013 are not in the file, so totals for
  2008 to 2012 are too low.

- Switzerland:

  Its own system is not included. Nor are the EU emissions of the few
  airlines that Switzerland looks after, about 1 million tonnes in 2025,
  which the Commission gives in a separate table.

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
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  poland <- co2_euets_emissions("PL", year = 2019:2024)
  tapply(poland$verified_emissions_tco2e, poland$year, sum, na.rm = TRUE)
})
#>      2019      2020      2021      2022      2023      2024 
#> 184788000 172150480 192520478 184941055 153959907 149898444 
options(op)
# }
```
