# Changelog

## carbondata (development version)

### Cut to seven functions

The package had 23 functions over 19 sources. It now does one thing: it
reads what the administrators of four carbon markets (EU, UK, RGGI and
California) publish themselves. Fewer functions can be checked more
thoroughly.

Most of what went passed on collections that other people make. Some
also have licences that limit what you may do with them. The World
Carbon Pricing Database (CC BY-NC-SA 4.0) and the emissions-weighted
carbon price (ECP, CC BY-NC-ND 4.0) do not allow commercial use, and the
ECP may not be shared in a changed version. ICAP allows non-commercial
use only, with its written permission first.

| Removed | Use instead |
|----|----|
| `co2_euets_surrendered()`, `co2_euets_installations()`, `co2_euets_files()` | The compliance files, the list of operators and all other files on the Commission’s [Union Registry page](https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en) |
| `co2_ukets_allocations()` | The allocation tables for [installations](https://www.gov.uk/government/publications/uk-ets-allocation-table-for-operators-of-installations) and [airlines](https://www.gov.uk/government/publications/uk-ets-aviation-allocation-table) on GOV.UK |
| `co2_rggi_state_proceeds()` | The files for each state on RGGI’s [auction results page](https://www.rggi.org/auctions/auction-results) |
| `co2_california_caps()` | The allowance budgets on CARB’s [data dashboard](https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard) |
| `co2_icap_prices()`, `co2_icap_systems()` | ICAP’s [Allowance Price Explorer](https://icapcarbonaction.com/en/ets-prices). For the EU and California: [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md) and [`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md). For RGGI: its [prices and volumes](https://www.rggi.org/auctions/auction-results/prices-volumes) |
| `co2_rff_pricing()` | The [World Carbon Pricing Database](https://worldcarbonpricing.org/developers) |
| `co2_ecp_prices()` | The [ECP repository](https://github.com/g-dolphin/ECP) |
| `co2_world_bank()` | The World Bank’s Carbon Pricing Dashboard, at carbonpricingdashboard.worldbank.org |
| `co2_vrod()` | Berkeley’s [Voluntary Registry Offsets Database](https://gspp.berkeley.edu/berkeley-carbon-trading-project/offsets-database) |
| `co2_offsets_db()` | CarbonPlan’s [OffsetsDB](https://carbonplan.org/research/offsets-db) |
| `co2_cad_trust()` | The Climate Action Data Trust’s [dashboard](https://climateactiondata.org/data-dashboard/). The function never returned data |
| `co2_markets()` | The table of sources in the [README](https://github.com/charlescoverdale/carbondata#functions) |
| `co2_cache_info()` | `list.files(tools::R_user_dir("carbondata", "cache"))` |

arrow, jsonlite, nanoparquet and writexl are no longer needed. rlang is,
for error messages.

### Results that change

**Please run your code again if you used one of these.** The faults are
in version 0.2.2.

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  counted shipping as power, industry and aviation. The total for 2024
  was 1,185.4 million tonnes and is now 1,095.0 million. Shipping, which
  joined in 2024, has its own value: `scheme = "maritime"`.
- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  and
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  left out free allowances from the new entrants’ reserve and for
  modernising power stations. The total for 2013 was 894.8 million and
  is now 1,046.0 million, with a column for each part. 2008 was missing,
  and is now there (1,873.6 million).
- The same two functions with an older `file_year` returned an empty
  cell as -1 tonne. It is now `NA`. In the 2023 file, some accounts in
  Cyprus and Malta share a number, which multiplied their rows: Cyprus’s
  emissions in 2022 were 51.9 million tonnes and are now 4.4 million.
- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  mixed two products and included auctions that did not clear. You now
  get general allowances, or aviation allowances with
  `allowance = "aviation"`. Four auctions since 2017 did not clear. They
  are left out, and a message gives their dates. Rows run from the
  oldest to the newest. The help now says that the auctions are those on
  EEX. Until 2020 the United Kingdom sold its allowances on ICE Futures
  Europe: 11 to 14 per cent of the volume of general allowances in 2017,
  2018 and 2020.
- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  returned one row for each account, with a column of text for each
  year. It now has a row for each account and year. Emissions are
  numbers, “EXCLUDED” is a column of its own (`excluded`), and columns
  have short names such as `verified_emissions_tco2e`.
- [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)
  has the same columns for every year, with short names, and a `year`,
  so several years can be asked for at once. The row “Total” is gone,
  because it doubled any sum.
- A year, country or date that a source does not have now stops with an
  error that says what there is. Before, you got an empty table. A
  country and scheme with nothing in common give an empty table and a
  warning.

### Fixes

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  warns when a result includes a year that is not complete, and says how
  much is missing. The file for 2025 was made before 1,098 accounts had
  reported. They emitted 89.8 million tonnes in 2024.
- Files are found on the publisher’s own page. The list of addresses
  that came with the package, and was used when the page could not be
  read, is gone: it could give you an old file without saying so. Now
  the saved copy is used, with a warning that gives its date, or the
  function stops and says why.
- When a site limits how often it can be asked, the message says to wait
  a minute.
- A file is downloaded again when the publisher has a new one, or after
  1 to 30 days, depending on the source. Some were kept for ever.
- A table whose headings or figures are not as expected stops with an
  error. RGGI’s states must add up to its own total.
- Airlines have their name, not a number, in `installation_name`. `EL`
  and `UK` work for Greece and the United Kingdom.
- The functions work in January, before the first file of the year is
  there.
- [`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
  deleted everything in the folder, including files of your own. It now
  deletes only what carbondata saved, by any version.
- The help says what each figure counts and leaves out, its unit, and
  the terms of its source. RGGI’s allowances are for short tons.
- The examples carry on when a website is down.

### If you used a removed function

These faults are in version 0.2.2:

- `co2_icap_prices()` gave prices in US dollars with the name of another
  currency, such as “EUR” for the EU. Auctions in New Zealand that did
  not clear had a price of 0.
- `co2_rggi_state_proceeds()` had the state’s total as a row, so a sum
  was twice too high.
- `co2_euets_installations()` read a list of 2012. The Commission has
  one of April 2024.
- `co2_euets_surrendered()` had a year in the column
  `compliance_status`.
- `co2_ukets_allocations("aviation")` returned the text of a web page.
- `co2_rff_pricing()` said that the files for states and provinces did
  not exist.
- `co2_vrod()` had year columns with names such as `2024...83`, which
  did not say what they counted.

## carbondata 0.2.2

CRAN release: 2026-12-05

- `co2_offsets_db()` failed on every call from 29 November 2026.
  CarbonPlan has paused OffsetsDB and published nothing since its 1 June
  2026 snapshot, which then fell outside the 180-day walk back. When the
  walk finds nothing, the function now returns that last snapshot with a
  warning giving its age. The walk also checks thirty days at a time in
  parallel, so a full 180 days takes about ten seconds rather than a
  minute and a half, and an unreachable bucket is reported as such
  rather than as a missing snapshot.

- `co2_world_bank()` documentation and error message no longer say the
  dashboard host refuses every automated request: it refuses some
  networks (HTTP 403) and serves others.

- HTTP requests had no timeout. httr2 sets none by default, so a
  publisher server that accepted the connection and then stopped sending
  hung the R session indefinitely, for any user calling a download or
  scrape function, and would stall a CRAN check. Every request now goes
  through one builder that aborts a connection taking over 20 seconds to
  open, or a transfer moving under 1 byte per second for 60 seconds,
  while letting slow but progressing downloads finish. A stall now
  surfaces as the usual “Failed to download” error. Set
  `options(carbondata.timeout = <seconds>)` for a hard cap on each
  request.

## carbondata 0.2.1

CRAN release: 2026-11-01

- [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)
  returned RGGI’s title block as data: the workbook opens with a title,
  date, note and sub-title, and the function read row 1 as the header,
  giving columns named “Distribution of 2026 CO2 Allowances”, “…2” and
  so on, with every value as text. It now finds the header row (the one
  starting “State”), returns one row per state plus “Total”, makes every
  measure numeric (`N/A` becomes `NA`), and strips footnote digits from
  names (“Delaware1”, “Sold at Auction5”).

## carbondata 0.2.0

CRAN release: 2026-09-09

Upstream repair release. Six data sources changed their URLs, file
layouts, or access terms between April and August 2026, and seven code
paths were returning wrong or empty data without raising an error. Every
source was re-tested against its live endpoint on 2 August 2026, and a
weekly canary now watches them.

### Examples now fail gracefully when an upstream source is unreachable

Every `\donttest{}` example that reaches an upstream source is wrapped
in [`try()`](https://rdrr.io/r/base/try.html). 13 blocks were affected.
CRAN runs these in its additional-issues donttest check, on build
machines the upstream host routinely refuses or rate-limits, and an
example that could not reach it was an ERROR rather than a printed
condition. The `options(op)` cache restore stays outside the
[`try()`](https://rdrr.io/r/base/try.html) so it runs either way.

This is the CRAN Repository Policy requirement that a package using an
internet resource fail gracefully when the resource is unavailable. It
is the rule obr was archived under on 2026-08-22.

### Silently wrong results (fixed)

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  and
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  gain a `scheme` argument and a `scheme` column. From compliance year
  2024 DG CLIMA publishes the new EU ETS2 (buildings, road transport,
  small industry) in the same file as ETS1 installations, as one
  aggregate account per member state carrying activity code 60. These 25
  accounts added 981 Mt to the 2024 file, about 45% of the reported
  total, so any country-year sum roughly doubled. The default is now
  `"ets1"`, which is what the function returned before ETS2 existed.
  Pass `scheme = "ets2"` or `"all"` for the rest. Only compliance year
  2024 carries ETS2 emissions so far.
- `co2_vrod()` read sheet 1, which is now a “READ FIRST” cover sheet,
  and returned a 98-row single-column frame of prose instead of the
  project register. It now reads the `PROJECTS` sheet (11,468 projects,
  170 columns), locates the header row, and takes a `sheet` argument. It
  also picks the newest release by the date in the filename rather than
  lexically, which had selected the 2021 file because `v4` sorts above
  `v2026`.
- `co2_vrod()` and
  [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  now guess column types from the whole sheet. Several VROD columns stay
  blank well past readxl’s default 1000-row window and only fill in
  later, so they were typed as logical and every later value was
  discarded: 9 columns and 13,156 values in the 2026-06 release,
  including all 3,737 project registration dates and the project owner
  field.
- `co2_euets_surrendered()` returned zero rows for older compliance
  files. Their header sits below a preamble (row 11 in the 2015 file)
  rather than on row 1, so every identifier parsed as `NA` and the
  country filter dropped everything. The header row is now located, and
  the identifier columns are required, so a layout change errors rather
  than returning an empty frame.
- `co2_icap_prices()` excludes ICAP’s “(download)” copies of systems by
  default. ICAP publishes a second entry for several systems carrying
  the same prices under a `(download)` suffix, so asking for one system
  returned it twice, duplicating it in any chart or average. Pass
  `include_download = TRUE` to keep them.
- `co2_euets_installations()` returned zero rows for any `country`
  filter, because a banner row above the header meant no column matched
  and the identifiers came back as `NA`. It now finds the header row.
  The function also warns that DG CLIMA’s only bulk registry file is a
  snapshot dated 28 August 2012, which no amount of parsing fixes.
- `co2_icap_prices(jurisdiction = ...)` matched exactly against names
  that ICAP spells out in full and pads with a trailing space, so the
  documented `"EU ETS"` example returned an empty data frame. Names are
  now trimmed, short aliases (`"EU ETS"`, `"RGGI"`, `"UK ETS"`, and
  others) resolve to the official names, and an unmatched name errors
  with the list of valid ones instead of returning nothing.

### Sources repaired

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  and
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  work again. DG CLIMA added two banner rows above the header of the
  `data` sheet; the parser now locates the header row rather than
  assuming it is first. A latent bug that assumed the emissions and
  allocation blocks had equal row counts (they differ, allocations start
  a year later) is fixed by joining on installation and year.
- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  works again. The registry moved the compliance report from section 4
  to section 5 and renamed it, and sheet 1 of the new workbook is an
  empty “Information” sheet. Both sections are now tried, the filename
  match is looser, and the `Data` sheet is read.
- `co2_ukets_allocations()` works again. DESNZ dropped the month from
  the filename (`...-table-march-2025.xlsx` became
  `...-table-2026.xlsx`), which the old pattern required.
- `co2_rff_pricing()` works again, reading the `v2025.0.0` tag. The
  World Carbon Pricing Database stopped distributing through GitHub on
  30 May 2026 and stripped the data from the default branch; new
  releases sit behind an emailed token. The `version` default changed
  from `"v2026.1"` to `"v2025.0.0"`, the last openly published snapshot.
- `co2_offsets_db()` walks back up to 180 days (was 7) and probes every
  day rather than stepping weekly past isolated snapshots. CarbonPlan’s
  daily publishing became irregular during 2026 and the last snapshot
  seen is 1 June 2026, so the function warns when the newest available
  snapshot is more than a fortnight old.

### Known-unavailable sources

- `co2_world_bank()` gains a `path` argument. The dashboard host began
  rejecting non-browser clients in 2026: every programmatic request
  returns HTTP 403 regardless of user agent, so the file cannot be
  fetched automatically. Download it in a browser and pass the local
  path. The function reports the direct URL when the fetch fails, and
  the `/about` page it used to scrape is now `/about-us`.

### New

- `co2_ecp_prices()` reads the emissions-weighted carbon price dataset
  published alongside WCPD at worldcarbonpricing.org. These endpoints
  are open and updated with each release, making this the live route to
  World Carbon Pricing Database derived data now that the GitHub
  distribution has stopped. Covers prices by jurisdiction and sector
  plus coverage shares by jurisdiction and sector. The publisher’s
  `region` endpoint is accepted but currently has no data file behind it
  for any gas, and says so rather than failing obscurely.
- `co2_icap_systems()` lists the ICAP systems with date ranges and
  observation counts, so the exact `jurisdiction` names are
  discoverable.
- Column names coming from published spreadsheets have their internal
  whitespace collapsed, so a header that wraps across two lines in the
  sheet no longer arrives with the line break embedded in the name. VROD
  shipped a column called `"Total Credits \r\nIssued"`, which is now
  `"Total Credits Issued"`.
- `llms.txt` and `llms-full.txt` are generated from the package’s own Rd
  files by `inst/tools/build-llms-txt.R`. They were hand-maintained and
  had drifted, advertising a stale version, old signatures, and none of
  the new functions.
- An `endpoint-canary` GitHub Actions workflow exercises every live
  source weekly and opens an issue when one breaks. Empty results count
  as failures, since that is how the VROD and installations bugs hid.
  The script is at `inst/canary/check-endpoints.R` and runs locally.

### Other changes

- EU ETS file UUIDs are scraped from the DG CLIMA Union Registry page at
  runtime, with the bundled list as an offline fallback, so new annual
  releases no longer need a package update to become visible.
  `co2_euets_files()` consequently lists far more vintages, and all of
  them now parse: verified emissions back to 2015 and compliance back
  to 2012. Making that work meant handling three layout differences
  between vintages, namely a data sheet named after the year rather than
  `data` (2021), a Read Me preamble inside the data sheet pushing the
  header to about row 21 (2022-2024), and allocation columns spelled
  `ALLOCATED_` rather than `ALLOCATION_` (2016 and earlier). As a
  cross-check, German 2015 emissions now read as 464.7 Mt from every
  file vintage between 2016 and 2025.
- A failed download no longer poisons the cache. `httr2` writes the
  response body to the destination before raising on an HTTP error, so a
  403 or 404 left the error page sitting in the cache and every later
  call served that instead of retrying. Downloads now land in a
  temporary file and are moved into place only on success.
- A successful status code carrying an empty body is now treated as a
  failed download rather than a valid one. Some publishers sit behind a
  CDN that answers automated clients with an empty 200 instead of a 403,
  and the zero-byte file was being cached: the next call saw a cached
  copy, skipped the fetch, and failed in the parser with
  `no lines available in input`, which points at neither the source nor
  the network. The download now aborts naming the URL and the status.
- Downloads accept a cache age limit, applied to the ICAP JSON (1 day)
  and the current-year EEX auction report (1 day). Previously a cached
  copy of a file that updates in place under a stable name was served
  indefinitely, so a report downloaded in January still looked current
  in August.
- `co2_icap_prices()` builds its result by column instead of row-binding
  about 45,000 single-row data frames, cutting a call from roughly 15
  seconds to under 1.
- Internal column lookup can now be marked required, so a layout change
  aborts with the columns it did find instead of filling `NA`.

## carbondata 0.1.1

CRAN policy compliance pass. No functional API changes.

- Converted 14 of 17 `\dontrun{}` roxygen examples to `\donttest{}`.
  These examples wrap public, unauthenticated data fetches from ‘UK
  ETS’, ‘RGGI’, California Cap-and-Trade, ‘ICAP’, World Bank, ‘RFF’,
  Berkeley VROD, and ‘CarbonPlan OffsetsDB’. Each converted example now
  also sets `options(carbondata.cache_dir = tempdir())` around the call
  and restores the prior value afterwards, so running the example on
  CRAN does not write to the user’s home filespace.
- `co2_offsets_db()` example now guards the
  [`arrow::read_parquet()`](https://arrow.apache.org/docs/r/reference/read_parquet.html)
  call with
  [`requireNamespace("arrow", quietly = TRUE)`](https://rdrr.io/r/base/ns-load.html)
  so the example does not error when `arrow` (in Suggests) is not
  installed.
- Three `\dontrun{}` remain:
  - [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
    and
    [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md):
    DG CLIMA wide-format file schema drifted in 2026, so these functions
    currently abort. Marked `\dontrun{}` with a comment pending a parser
    update.
  - `co2_cad_trust()`: placeholder that always aborts (CAD Trust has no
    unauthenticated public API).

## carbondata 0.1.0

CRAN release: 2026-04-21

- Initial CRAN release.

### EU Emissions Trading System (5 functions)

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  fetches verified greenhouse-gas emissions by installation and year
  from the European Environment Agency.
- [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  fetches free allowance allocations.
- `co2_euets_surrendered()` fetches surrendered units per installation
  per year.
- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  fetches EUA auction settlement prices from EEX public reports.
- `co2_euets_installations()` returns the EU ETS installation registry.

### Other compliance markets (3 functions)

- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  fetches UK ETS prices, verified emissions, and allocations.
- `co2_rggi()` fetches RGGI auction prices, quarterly emissions, and
  allowance distribution from the COATS system.
- `co2_california()` fetches California Cap-and-Trade auction settlement
  prices, emissions, and auction volumes.

### Cross-market aggregators (3 functions)

- `co2_icap_prices()` fetches the ICAP Allowance Price Explorer dataset
  covering 20+ ETS jurisdictions globally.
- `co2_world_bank()` fetches the World Bank Carbon Pricing Dashboard
  (carbon taxes + ETS, 70+ initiatives).
- `co2_rff_pricing()` fetches the RFF World Carbon Pricing Database
  (Dolphin, Pollitt, Newbery 2020).

### Voluntary markets (3 functions)

- `co2_vrod()` fetches the Berkeley Voluntary Registry Offsets Database
  aggregating Verra, Gold Standard, ACR, CAR, and ART TREES.
- `co2_offsets_db()` queries the CarbonPlan OffsetsDB REST API.
- `co2_cad_trust()` queries the Climate Action Data Trust (CAD Trust)
  API for Article 6-aligned carbon credit metadata.

### Helpers (3 functions)

- `co2_markets()` lists all supported markets with coverage metadata.
- [`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
  empties the local download cache.
- `co2_cache_info()` reports what is cached and how much space it uses.

### Deferred to v0.2.0

- New Zealand ETS, Korea ETS, China national and pilot ETS
- Direct Verra / Gold Standard / Puro.earth registry scraping
- Rating provider integrations (Sylvera, BeZero, MSCI)
- Intraday carbon prices
