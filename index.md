# carbondata

Access carbon market data in R: prices, verified emissions, and
allowances from emissions trading systems, credits from the offset
registries, and carbon prices by country.

## Carbon pricing covers over a quarter of global emissions. The data is a mess.

In 2026 a carbon tax or an emissions trading system covered just over
29% of global greenhouse gas emissions ([World
Bank](https://www.worldbank.org/en/news/press-release/2026/05/19/direct-carbon-pricing-covers-nearly-one-third-of-global-emissions)).
On the data this package returns, EU ETS auctions raised EUR 43.2bn
across 213 auctions in 2025 at a mean settlement price of EUR 73.45, the
EU ETS covered 1,095 million tonnes of verified emissions from
installations and aircraft in 2024, and the main offset registries have
issued 2.74 billion credits since 2002, 10% of them for the compliance
programmes of California and Washington.

The catch is that the data are scattered across dozens of agencies and
registries, each with its own format, access pattern, and quirks:

- **EU ETS**: verified emissions and allocations are XLSX files behind
  year-specific addresses on the DG CLIMA website; auction prices are
  yearly reports from EEX
- **UK Emissions Trading Registry**: compliance and allocation reports
  are XLSX files whose names change with each edition
- **RGGI**: allowance distributions and proceeds are XLSX files, one per
  year or per state; clearing prices are a table on a web page
- **California Air Resources Board**: auction prices and allowance
  budgets are CSV files
- **ICAP Allowance Price Explorer**: prices across trading systems come
  from an undocumented JSON feed
- **World Bank Carbon Pricing Dashboard**: an XLSX file whose name
  carries its edition
- **World Carbon Pricing Database**: one CSV file per country, on GitHub
  until May 2026 and now on the publisher’s website
- **Berkeley VROD**: six offset registries in one XLSX file, renewed
  about every two months
- **CarbonPlan OffsetsDB**: Parquet snapshots of seven offset registries
  in a public bucket, paused since June 2026

`carbondata` reads them all through one set of functions, and finds the
current file, caches it, and tidies the columns for you.

## Installation

``` r

install.packages("carbondata")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/carbondata")
```

## Data sources covered

| Source | Coverage |
|----|----|
| **EU Emissions Trading System** (DG CLIMA and EEX) | Verified emissions and free allocations (2008 to 2025), surrendered units, list of operators (April 2024), auction prices (2017 to present) |
| **UK Emissions Trading Scheme** | Verified emissions and surrender status (2021 to 2025), free allocations (installations 2021 to 2027, aviation 2021 to 2025). Auction prices: `co2_icap_prices("UK ETS")` |
| **Regional Greenhouse Gas Initiative** | Allowance distribution by state (2009 to present) and auction proceeds by state (2008 to present). Prices: `co2_icap_prices("RGGI")` |
| **California Cap-and-Invest** (formerly Cap-and-Trade) | Auction settlement and reserve prices (joint auctions, late 2014 to present), allowance budgets by vintage (2013 to 2030) |
| **ICAP Allowance Price Explorer** | Prices for more than 20 trading systems. Non-commercial use only |
| **World Bank Carbon Pricing Dashboard** | Carbon taxes and trading systems worldwide |
| **World Carbon Pricing Database** (Dolphin and Xiahou 2022) | Carbon prices by country, state, or province, sector, and fuel, 1989 to 2022. Non-commercial use only |
| **Emissions-weighted carbon price** (Dolphin and Merkle 2024) | Average carbon prices and coverage by jurisdiction, in 2021 US dollars. The publisher’s sector files are malformed and its regional file is missing (December 2026). Non-commercial use only |
| **Berkeley VROD** | Credits issued and retired by project: Verra, Gold Standard, ACR, CAR, ART TREES, Isometric |
| **CarbonPlan OffsetsDB** | Projects and credit transactions, the same six registries and Cercarbono, to June 2026 |

All of them can be read without paying, but not all may be used
commercially. ICAP, the World Carbon Pricing Database, and the
emissions-weighted prices are for non-commercial use, and ICAP asks for
written permission before its data are reproduced. Check the publisher’s
terms: this package’s licence covers its code only.

## Quick start

``` r

library(carbondata)

# The latest EU ETS auctions
prices <- co2_euets_price(from = "2024-01-01")
tail(prices[c("date", "auction_name", "price_eur", "volume_t")])
#>           date              auction_name price_eur volume_t
#> 644 2026-12-07 Auction 4. Period CAP3 EU     84.19  2791500
#> 645 2026-12-08 Auction 4. Period CAP3 EU     83.37  2791500
#> 646 2026-12-09 Auction 4. Period CAP3 PL     81.72  1944000
#> 647 2026-12-10 Auction 4. Period CAP3 EU     81.81  2791500
#> 648 2026-12-11      Auction 4. Period DE     81.04  1544500
#> 649 2026-12-14 Auction 4. Period CAP3 EU     80.86  2845500
```

![Line chart of the settlement price of EU ETS auctions since 2017, in
euros per tonne](reference/figures/README-prices-1.png)

``` r

# Verified emissions of German installations and aircraft operators, 2022
emissions <- co2_euets_emissions(country = "DE", year = 2022)
sum(emissions$verified_emissions_tco2e, na.rm = TRUE) / 1e6
#> [1] 361.1456

# UK ETS emissions by year, in million tonnes
uk <- co2_ukets()
round(tapply(uk$`Recorded emissions`, uk$year, sum, na.rm = TRUE) / 1e6, 1)
#>  2021  2022  2023  2024  2025 
#> 107.9 110.5  96.7  85.6  79.7

# Every source at a glance
co2_markets()[c("market", "name", "coverage_start")]
#>        market                                               name coverage_start
#> 1      eu_ets                        EU Emissions Trading System           2008
#> 2      uk_ets                        UK Emissions Trading Scheme           2021
#> 3        rggi                 Regional Greenhouse Gas Initiative           2008
#> 4  california California Cap-and-Invest (formerly Cap-and-Trade)           2013
#> 5        icap                      ICAP Allowance Price Explorer           2005
#> 6  world_bank                World Bank Carbon Pricing Dashboard           1990
#> 7         rff               World Carbon Pricing Database (WCPD)           1989
#> 8         ecp              Emissions-weighted carbon price (ECP)           1989
#> 9        vrod       Berkeley Voluntary Registry Offsets Database           1996
#> 10 offsets_db                               CarbonPlan OffsetsDB           1996
```

## A trap: the latest EU ETS year is incomplete

DG CLIMA extracts its file on about 1 April, before every operator has
reported. The function says how much is missing:

``` r

eu <- co2_euets_emissions()
#> Warning: ! 2025 is incomplete: 1098 accounts with emissions in 2024 have no figure for
#>   2025.
#> ℹ In 2024 they emitted 89.8 million tonnes, 8.2% of the total for the accounts
#>   returned.
#> ℹ DG CLIMA extracts the file before every operator has reported, so do not
#>   compare 2025 with 2024.
```

``` r

total <- tapply(eu$verified_emissions_tco2e, eu$year, sum, na.rm = TRUE) / 1e6
round(total[c("2023", "2024", "2025")], 1)
#>   2023   2024   2025 
#> 1150.2 1095.0  992.0
```

So the apparent fall of 9.4% in 2025 is mostly missing reports. Compare
the accounts that reported in both years instead:

``` r

key <- c("country", "installation_id")
both <- merge(eu[eu$year == 2024, c(key, "verified_emissions_tco2e")],
              eu[eu$year == 2025, c(key, "verified_emissions_tco2e")],
              by = key, suffixes = c("_2024", "_2025"))
both <- both[complete.cases(both), ]
change <- sum(both$verified_emissions_tco2e_2025) /
  sum(both$verified_emissions_tco2e_2024) - 1
round(100 * change, 1)
#> [1] -1.5
```

## Another trap: shipping

Shipping companies joined the EU ETS in 2024, and DG CLIMA lists them in
the same file as installations and aircraft operators. Their emissions
(90.4 Mt in 2024) are given in full, before the phase-in share:
allowances were due on 40% of 2024 emissions and 70% of 2025 emissions,
rising to 100% from 2026. Adding them in hides the trend: installations
and aircraft fell 4.8% from 2023 to 2024.

`carbondata` keeps them apart. The default is power, industry, and
aviation:

``` r

co2_euets_emissions(country = "DE", year = 2024)                       # power, industry, aviation
co2_euets_emissions(country = "DE", year = 2024, scheme = "maritime")  # shipping companies
co2_euets_emissions(country = "DE", year = 2024, scheme = "all")       # everything, see the scheme column
```

EU ETS2 (buildings, road transport, small industry) appeared in an
earlier version of the 2024 file. The files DG CLIMA serves in December
2026 hold no ETS2 accounts, so `scheme = "ets2"` returns no rows and
says so.

## Comparing trading systems

ICAP’s feed puts more than 20 systems side by side. `price` is in each
system’s own currency, named in `currency`; `price_usd` and `price_eur`
are ICAP’s conversions at monthly average rates. ICAP updates the feed
about once a quarter. Its terms do not allow the data to be reproduced
here, so run this to see the chart:

``` r

icap <- co2_icap_prices(c("EU ETS", "UK ETS", "California"))
icap <- icap[icap$market_type == "secondary", ]
system <- factor(sub(" \\(.*", "", icap$jurisdiction))  # the EU series is in two parts

plot(icap$date, icap$price_usd, col = system, pch = 20, cex = 0.4,
     xlab = "", ylab = "USD per tonne of CO2e")
legend("topleft", legend = levels(system), col = seq_along(levels(system)), pch = 20)
```

Short names such as `"EU ETS"` and `"RGGI"` stand for the full names
ICAP uses.
[`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md)
lists every system with its dates.

**Units.** A RGGI allowance is for one short ton of CO2, but ICAP gives
RGGI prices per metric tonne, 10.2% higher than the clearing price.
Divide them by 1.1023 before multiplying by
[`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md).

## Offset credits by project

VROD counts credits and holds no prices.

``` r

vrod <- co2_vrod()
forestry <- vrod[vrod$`Voluntary Registry` == "VCS" &
                   vrod$Scope == "Forestry & Land Use", ]
nrow(forestry)
#> [1] 1413
sum(forestry$`Total Credits Issued`, na.rm = TRUE) / 1e6
#> [1] 628.0353
```

Registry codes are `VCS` (Verra), `GOLD`, `ACR`, `CAR`, `ART`, and
`ISO`. Column names come from the workbook, with line breaks taken out.
The four blocks of year columns, which the sheet names only by year, are
called `issued_vintage_2024`, `retired_2024`, `remaining_2024`, and
`issued_2024`.

## Functions

### EU ETS (DG CLIMA and EEX)

| Function | What it returns |
|----|----|
| [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md) | Verified emissions by installation and year |
| [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md) | Free allowance allocations |
| [`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md) | Surrendered units and compliance status |
| [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md) | Auction settlement prices and volumes |
| [`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md) | List of operators, April 2024 or August 2012 |
| [`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md) | DG CLIMA files available |

### Other compliance markets

| Function | What it returns |
|----|----|
| [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md) | UK ETS verified emissions and surrender status |
| [`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md) | UK ETS free allocations (installations or aviation) |
| [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md) | RGGI allowance distribution by state |
| [`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md) | RGGI auction proceeds by state, one row per auction |
| [`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md) | California auction settlement prices |
| [`co2_california_caps()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_caps.md) | California allowance budgets by vintage |

### Prices across markets

| Function | What it returns |
|----|----|
| [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md) | ICAP Allowance Price Explorer |
| [`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md) | ICAP systems with date ranges and observation counts |
| [`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md) | World Bank Carbon Pricing Dashboard |
| [`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md) | World Carbon Pricing Database, release `v2025.0.0` |
| [`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md) | Emissions-weighted carbon prices and coverage |

### Offset registries

| Function | What it returns |
|----|----|
| [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md) | Berkeley Voluntary Registry Offsets Database |
| [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md) | CarbonPlan OffsetsDB, as the path of a Parquet file |
| [`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md) | Climate Action Data Trust (not supported, see below) |

### Helpers

| Function | What it returns |
|----|----|
| [`co2_markets()`](https://charlescoverdale.github.io/carbondata/reference/co2_markets.md) | List of sources |
| [`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md) | Delete the files this package has downloaded |
| [`co2_cache_info()`](https://charlescoverdale.github.io/carbondata/reference/co2_cache_info.md) | Show cached files |

## Source availability

Carbon market publishers move files without notice. As of December 2026:

- **World Bank Carbon Pricing Dashboard**: the host refuses automated
  requests from some networks (HTTP 403), while others, GitHub’s servers
  among them, get the file. Where it is blocked, download the data file
  from [the
  dashboard](https://carbonpricingdashboard.worldbank.org/about-us) in a
  browser and pass its location:
  `co2_world_bank(path = "~/Downloads/file.xlsx")`.
- **World Carbon Pricing Database**: new releases left GitHub on 30
  May 2026.
  [`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md)
  reads the last one there.
  [`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md)
  gives average prices by jurisdiction from the publisher’s current
  release.
- **CarbonPlan OffsetsDB**: updates are paused, and the last snapshot is
  dated 1 June 2026.
  [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  looks for anything newer, falls back to that snapshot when it finds
  none, and warns when what it returns is more than a fortnight old.
- **Climate Action Data Trust**: no open API.
  [`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md)
  stops with directions to the ways in.
- **New year**: the first EU ETS auction of a year is held between 7 and
  29 January, and RGGI’s table comes out later. Until then
  [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  and
  [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)
  return the year before by default, with a message.

A weekly GitHub Actions job tries every source and opens an issue when
one breaks. Run it yourself with:

``` bash
Rscript inst/canary/check-endpoints.R
```

## Caching

Downloads are kept in `tools::R_user_dir("carbondata", "cache")`. Choose
another folder with `options(carbondata.cache_dir = "/path/to/dir")`.
[`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
deletes only files this package downloaded and leaves anything else in
the folder.

Files that change under a stable name are fetched again: the ICAP feed
and the current year’s EEX report after a day, and the DG CLIMA, UK ETS,
RGGI, California, and ECP files after 30 days.
[`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
[`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md),
[`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md),
and
[`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
look for a newer edition on each call. Without a connection, the newest
cached copy is used and a warning gives its date or age. Everything else
is kept until you pass `refresh = TRUE`.

## Related packages

| Package | Description |
|----|----|
| [cer](https://github.com/charlescoverdale/cer) | Australian Clean Energy Regulator (ACCUs, Safeguard, NGER) |
| [aemo](https://github.com/charlescoverdale/aemo) | Australian Energy Market Operator (NEM prices, dispatch) |
| [climatekit](https://github.com/charlescoverdale/climatekit) | Climate indices (temperature, precipitation, drought) |
| [readnoaa](https://github.com/charlescoverdale/readnoaa) | NOAA climate and weather data |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Convert prices to real terms |
| [carbonr](https://cran.r-project.org/package=carbonr) | Carbon footprint calculator (activity to tCO2e) |

## Issues

Report bugs or request features at [GitHub
Issues](https://github.com/charlescoverdale/carbondata/issues).

## Keywords

carbon markets, emissions trading, EU ETS, UK ETS, RGGI, California
Cap-and-Invest, Verra, Gold Standard, ICAP, World Bank carbon pricing,
voluntary carbon markets, climate finance, CO2, greenhouse gas,
sustainability disclosure, TCFD, CSRD, SFDR, ISSB
