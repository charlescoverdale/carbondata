
<!-- README.md is made from README.Rmd. Edit that file, then run rmarkdown::render("README.Rmd"). -->

# carbondata

<!-- badges: start -->

[![CRAN
status](https://www.r-pkg.org/badges/version/carbondata)](https://CRAN.R-project.org/package=carbondata)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/carbondata)](https://cran.r-project.org/package=carbondata)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/carbondata)](https://CRAN.R-project.org/package=carbondata)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

Read the official record of four carbon markets into R: the European
Union, the United Kingdom, the Regional Greenhouse Gas Initiative (RGGI)
in the north-east of the United States, and California.

## Europe names its big emitters, but the newest year is never complete

Each April the European Commission publishes what the power stations,
factories and airlines in its carbon market emitted the year before, one
by one. In 2024 that came to 1,095 million tonnes.

A carbon market sets a limit on emissions and hands out that many
allowances. Some are sold at auction and some are given away. After the
year is over, each emitter hands in one allowance for each tonne. So the
record shows who emits, who pays, and what a tonne costs. The UK, RGGI
and California publish theirs too.

All of it is free to download, and easy to misread:

- **The newest year is incomplete.** The EU’s file is made before
  everybody has reported. Add it up and emissions fell by 9.4 per cent
  in 2025. Among those that reported in both years, they fell by 1.5 per
  cent. The Commission’s [later
  count](https://data.consilium.europa.eu/doc/document/ST-15651-2026-INIT/en/pdf),
  with shipping, was a fall of 2 per cent
- **Who is covered changes.** The UK left the EU’s market after 2020,
  and shipping joined in 2024. States have joined and left RGGI
- **A ton is not always a tonne.** RGGI counts in short tons, which are
  9 per cent lighter than metric tonnes
- **Files move.** Each year’s file has a new address, and its headings
  differ from the year before

`carbondata` finds the newest file on the publisher’s own page, reads
it, and gives every year the same columns. It warns you when a year is
incomplete. If a publisher changes a file so that it can’t be read
safely, you get an error that says so.

## How is this different from what already exists?

You can download the files yourself. For the EU that looks like this:

``` r
# Without carbondata
# ... open the Commission's Union Registry page and copy the address of the newest file ...
download.file(address, "emissions.xlsx", mode = "wb")
raw <- readxl::read_excel("emissions.xlsx", sheet = "data", skip = 2)
# ... turn 85 columns into rows by year, "n/a" and "Excluded" into missing values,
# add up three kinds of free allowance, set shipping apart, find the airlines' names ...

# With carbondata
emissions <- co2_euets_emissions()
```

A search of R-universe, which includes everything on CRAN, found no
other package that reads these records.

## Installation

``` r
install.packages("carbondata")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/carbondata")
```

This page describes the development version. **The version on CRAN gives
wrong results for several functions**: the [change
log](https://charlescoverdale.github.io/carbondata/news/) lists them.

## Examples

Five questions, from all of Europe down to one tonne.

### 1. Are Europe’s emissions falling?

Leave out Great Britain in every year, because it left, and the last
year, because it is incomplete. Leave out airlines too. Since Brexit,
flights from Britain no longer count, and the accounts of British
airlines have moved to Spain, Italy and other countries:

``` r
library(carbondata)

eu <- co2_euets_emissions(year = 2013:2024)
eu <- eu[eu$country != "GB" & eu$activity != "10", ]              # 10 is aircraft
eu$group <- ifelse(eu$activity %in% c("1", "20"), "Fuel burning, mostly power stations", "Other industry")
trend <- tapply(eu$verified_emissions_tco2e, list(eu$year, eu$group), sum, na.rm = TRUE) / 1e6

colours <- c("#1f4e79", "#5b8c5a")
par(mar = c(2.5, 4.2, 2.5, 0.5), las = 1, bty = "l")
matplot(as.integer(rownames(trend)), trend, type = "l", lty = 1, lwd = 2.5, col = colours, yaxs = "i",
        ylim = c(0, 1400), xaxt = "n", xlab = "", ylab = "Million tonnes of CO2 equivalent")
axis(1, 2013:2024)
title("Emissions in the EU ETS without Great Britain and airlines", adj = 0, font.main = 1)
text(2013, trend["2013", ] + 75, colnames(trend), col = colours, adj = 0)
```

<img src="man/figures/README-trend-1.png" alt="Line chart of emissions in the EU carbon market from 2013 to 2024 without Great Britain and airlines, in million tonnes, for fuel burning and other industry"  />

Yes, and most of the fall is in power. Emissions from burning fuel fell
by 49 per cent between 2013 and 2024, and those of other industry by 16
per cent.

### 2. Who emits the most?

``` r
last <- co2_euets_emissions(year = 2024)
last <- last[order(-last$verified_emissions_tco2e), ]

data.frame(country = last$country, name = last$installation_name, activity = last$activity,
           million_tonnes = round(last$verified_emissions_tco2e / 1e6, 1))[1:6, ]
#>   country                                        name activity million_tonnes
#> 1      PL PGE GiEK S.A. Oddział Elektrownia Bełchatów       20           27.2
#> 2      DE                           Kraftwerk Neurath       20           13.4
#> 3      IE                                 Ryanair DAC       10           12.1
#> 4      DE                       Kraftwerk Jänschwalde       20           12.1
#> 5      DE                       Kraftwerk Niederaußem       20           11.8
#> 6      DE                       Kraftwerk  Weisweiler       20           10.3
```

A power station in Poland. An airline is third: it counts as one
emitter, with all its flights that the EU’s market covers. (Activity 20
is burning fuel and 10 is aircraft.) The 100 largest made 38 per cent of
all emissions.

### 3. Who gets allowances free?

``` r
kind <- c("10" = "Airlines", "20" = "Burning fuel", "21" = "Oil refining", "24" = "Iron and steel", "29" = "Cement")
some <- last[last$activity %in% names(kind), ]

free <- rowsum(some[c("verified_emissions_tco2e", "allocation_eua")], kind[some$activity], na.rm = TRUE) / 1e6
free$free_pct <- 100 * free$allocation_eua / free$verified_emissions_tco2e
round(free, 1)
#>                verified_emissions_tco2e allocation_eua free_pct
#> Airlines                           61.5           17.3     28.0
#> Burning fuel                      576.0           72.6     12.6
#> Cement                             88.9           91.6    103.0
#> Iron and steel                     84.0          108.5    129.2
#> Oil refining                       96.7           67.3     69.6
```

Power stations have to buy most of theirs. Steelworks got more than they
emitted. That can happen, [the Commission
says](https://data.consilium.europa.eu/doc/document/ST-15651-2026-INIT/en/pdf),
when output falls or when another plant burns their waste gases.
`co2_euets_allocations()` splits the free allowances by the reason they
were given for.

### 4. What does a tonne cost?

``` r
eu_price <- co2_euets_price(year = 2025)                 # every auction, in euros
weighted.mean(eu_price$price_eur, eu_price$volume_t)     # the mean price of an allowance

california <- co2_california_prices()                    # every quarter since 2014, in US dollars
plot(california$settlement_price_usd, type = "l")
lines(california$reserve_price_usd, lty = 2)             # the lowest price allowed
```

The results are not shown here, because the publishers do not allow it
or ask people not to: see [Licence](#licence). Run the code and you get
the prices from them.

### 5. How do the other markets compare?

RGGI counts in short tons, so convert before you compare:

``` r
uk <- co2_ukets()
uk_total <- tapply(uk$verified_emissions_tco2e, uk$year, sum, na.rm = TRUE) / 1e6
round(uk_total, 1)
#>  2021  2022  2023  2024  2025 
#> 107.9 110.5  96.7  85.6  79.7

rggi <- co2_rggi_allowances(2024)
c(EU = sum(last$verified_emissions_tco2e, na.rm = TRUE) / 1e6, UK = uk_total[["2024"]],
  RGGI = sum(rggi$adjusted_budget, rggi$sold_from_reserve) * 0.90718474 / 1e6) |> round(1)
#>     EU     UK   RGGI 
#> 1095.0   85.6   70.6
```

The EU’s market is by far the largest of the three. For the EU and the
UK these are emissions in 2024. For RGGI it is the number of allowances
for 2024, with the 8.4 million short tons sold from its reserve, and
RGGI covers only power stations.

## Functions

| Market | What it covers | From | Unit |
|----|----|----|----|
| [EU ETS](https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en) | Emissions and free allowances of every account | 2008 | Metric tonnes |
| [EU ETS auctions](https://public.eex-group.com/eex/eua-auction-report/) | Price and volume of every auction on the European Energy Exchange (EEX) | 2017 | Euros a tonne |
| [UK ETS](https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports.html) | Emissions and compliance of every account | 2021 | Metric tonnes |
| [RGGI](https://www.rggi.org/allowance-tracking/allowance-distribution) | Allowances of each state | 2009 | Short tons |
| [California](https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard) | Price at each quarterly auction | 2014 | US dollars a metric tonne |

### European Union

| Function | Description |
|----|----|
| `co2_euets_emissions()` | Emissions of each power station, factory, airline and shipping company, by year |
| `co2_euets_allocations()` | Their free allowances, by the reason they were given for |
| `co2_euets_price()` | Price and volume of each auction, for general or aviation allowances |

### United Kingdom

| Function | Description |
|----|----|
| `co2_ukets()` | Emissions of each installation and airline by year, and whether enough allowances were handed in |

### United States

| Function | Description |
|----|----|
| `co2_rggi_allowances()` | How many allowances each state had, and what became of them |
| `co2_california_prices()` | Price and lowest allowed price at each auction that California holds with Québec |

### Saved files

| Function            | Description                            |
|---------------------|----------------------------------------|
| `co2_clear_cache()` | Delete the files the package has saved |

### Good to know

- **Not all emissions are here.** The EU ETS covered about 37 per cent
  of the EU’s greenhouse gases in 2025. Road transport, homes and
  farming are not in it
- **Shipping is left out** of EU results unless you ask for
  `scheme = "maritime"` or `"all"`, because it only joined in 2024
- **Northern Ireland’s power stations** are in the EU ETS, as `XI`. The
  rest of the UK’s emitters are in `co2_ukets()` from 2021, and in the
  EU ETS as `GB` until 2020. British airlines are in both, because
  flights to Britain count in the EU’s market
- **Years before 2013** can’t be compared with later ones: more
  industries and gases joined in 2013
- **Auctions that did not clear** have no price. They are left out, and
  a message gives their dates
- **The UK’s auctions until 2020** were on another exchange, ICE, and
  are not here. So `co2_euets_price()` has 11 to 14 per cent less volume
  than was sold in 2017, 2018 and 2020
- **RGGI’s `adjusted_budget`** is the one to use for 2014 to 2025, when
  RGGI held back allowances to make up for those left over from earlier
  years. When prices are high it sells more from a reserve: add
  `sold_from_reserve`
- **Saved files.** Downloads are kept in
  `tools::R_user_dir("carbondata", "cache")` for between a day and a
  month, or until there is a newer file. EEX’s reports for past years
  are kept for good. `options(carbondata.cache_dir = "path")` saves
  elsewhere, and `refresh = TRUE` downloads again
- **When a website is down,** you get the saved copy and a warning with
  its date
- **Old figures change too.** Publishers correct past years, so the same
  call can give slightly different totals later.
  `co2_euets_emissions(file_year = 2020)` reads an older file

## Academic references

- Bayer, P. and Aklin, M. (2020). The European Union Emissions Trading
  System reduced CO2 emissions despite low prices. *Proceedings of the
  National Academy of Sciences*, 117(16), 8804-8812.
  [doi:10.1073/pnas.1918128117](https://doi.org/10.1073/pnas.1918128117).
  Compares sectors in the EU’s market with an estimate of what they
  would have emitted without it.
- Borenstein, S., Bushnell, J., Wolak, F. A. and Zaragoza-Watkins, M.
  (2019). Expecting the unexpected: emissions uncertainty and
  environmental market design. *American Economic Review*, 109(11),
  3953-3977.
  [doi:10.1257/aer.20161218](https://doi.org/10.1257/aer.20161218).
  Explains why the price in California’s market was likely to sit at its
  lowest or highest allowed level.
- Colmer, J., Martin, R., Muûls, M. and Wagner, U. J. (2025). Does
  pricing carbon mitigate climate change? Firm-level evidence from the
  European Union Emissions Trading System. *Review of Economic Studies*,
  92(3), 1625-1660.
  [doi:10.1093/restud/rdae055](https://doi.org/10.1093/restud/rdae055).
  Finds that French manufacturing firms in the EU’s market cut emissions
  by 14 to 16 per cent, with no sign that they produced less.

## Related packages

| Package | What it adds |
|----|----|
| [cer](https://github.com/charlescoverdale/cer) | Emissions limits and carbon credits in Australia, from its Clean Energy Regulator |
| [climatekit](https://github.com/charlescoverdale/climatekit) | Climate indices from daily weather data |
| [eurostat](https://CRAN.R-project.org/package=eurostat) | Statistics from Eurostat |
| [hockeystick](https://CRAN.R-project.org/package=hockeystick) | Data and charts on global heating |
| [intensegRid](https://CRAN.R-project.org/package=intensegRid) | The carbon intensity of electricity in Great Britain |

## Licence

The package is under the MIT licence, which covers its code. It is not
connected with any of the publishers. It downloads their files from
their websites to your computer, and each has its own terms:

| Data | Terms |
|----|----|
| EU emissions and free allowances | © European Union. [Creative Commons Attribution 4.0](https://commission.europa.eu/legal-notice_en): use them freely, name the source and say what you changed |
| UK emissions | The registry’s page names no licence. The [default](https://www.nationalarchives.gov.uk/information-management/re-using-public-sector-information/uk-government-licensing-framework/crown-copyright/) for most UK government information is the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/): use it freely and name the source |
| EU auction prices, from the European Energy Exchange (EEX) | [Not open](https://www.eex.com/en/disclaimer): one copy for personal, non-commercial use. Anything more needs EEX’s written approval |
| RGGI | [Terms of use](https://www.rggi.org/sites/default/files/Uploads/RGGI-Inc-Documents/Website_Terms_Of_Use.pdf) offer the data for information and say nothing about reuse |
| California, from the California Air Resources Board | [Conditions of use](https://ww2.arb.ca.gov/privacy-conditions-use) ask you to link to its website and not to copy information to another one |

The tables and the chart on this page are based on data from the
European Commission and the UK Emissions Trading Registry, changed by
adding up and rearranging.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/carbondata/issues).

## Keywords

carbon markets, emissions trading, EU ETS, UK ETS, RGGI, California
Cap-and-Invest, carbon price, carbon allowances, verified emissions,
greenhouse gas emissions
