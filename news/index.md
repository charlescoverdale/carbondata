# Changelog

## carbondata (development version)

### Bug fixes

These came from an audit of every exported function against the
publishers’ own files.

- Four examples stopped with an error when the publisher’s website was
  down or had changed. They now report the problem and carry on, as
  CRAN’s policy on internet resources asks.

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  warns when the last year of the file is in the result, because DG
  CLIMA extracts the file before every operator has reported. For 2025,
  1,098 accounts with 89.8 Mt in 2024 have no figure, so the default
  totals of 1,095.0 Mt for 2024 and 992.0 Mt for 2025 cannot be
  compared. Accounts that reported in both years fell by 1.5%, not 9.4%.

- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  and
  [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)
  with their defaults stopped with an error from 1 January until the
  first file of the year was published. They now return the year before,
  with a message, and a longer range of prices keeps the years there
  are.

- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  returns the oldest auction first. **Row order changes**: each year ran
  newest first, with the years in order, so
  [`head()`](https://rdrr.io/r/utils/head.html) and
  [`tail()`](https://rdrr.io/r/utils/head.html) of a range gave neither
  the first nor the last auction, and a line chart zigzagged.

- [`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md)
  reads DG CLIMA’s list of April 2024, not the one of August 2012.
  **Results change**: 16,394 operators, aircraft operators, Croatia, and
  Northern Ireland among them, with new columns `company_number`, `lei`,
  and `permit_revoked`. The United Kingdom is only in the old list:
  `snapshot = "2012"`.

- [`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)
  includes the 2027 allocations published on 22 December 2026, which are
  in a file of their own. The two tables are joined by installation, and
  rows are in order of installation number.

- [`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md)
  finds the files for states and provinces, such as `"California"`,
  which it said did not exist, and accepts spaces in names. The files
  for Canada and the United States hold national schemes only and so
  show no price: the function now says so.

- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md),
  [`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md),
  [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md),
  and
  [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  can be used without a connection. They stopped, even with the file in
  the cache; they now use the newest cached copy and warn.

- `co2_world_bank(path = )` reads a file in the same way as a download.
  Line breaks stayed in column names, and a column blank for its first
  1,000 rows lost its values. When the host refuses the request, the
  message points to the dashboard page, not to a file from 2025.

- [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)
  leaves out two working columns of the publisher’s.

- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  takes a name as text, not as a pattern, so `"(from 2019)"` works.

- A server that asks for a wait of more than 20 seconds is reported at
  once. R waited for as long as it was told to.

- Clear messages for a missing or repeated argument, a year that is not
  a whole number, and a `from` after `to`.

- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  returned US dollar prices labelled with each system’s own currency.
  **Results change** for every system not priced in dollars: `price` is
  now in the currency named in `currency`. The EU auction of 11 June
  2024 was 75.65 “EUR” and is now 70.31, the price EEX published. New
  columns `price_usd` and `price_eur` hold ICAP’s conversions, so
  earlier results are now in `price_usd`.

- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  gives `NA`, not 0, as the price of an auction that did not clear.
  **Results change**: the mean of New Zealand’s auctions from 2023 was
  USD 6.32 across all 12, and is now NZD 64 across the two that cleared
  (with `na.rm = TRUE`). Swiss auctions since November 2020 are labelled
  EUR, the currency they are held in.

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  no longer counts shipping as power, industry, and aviation. **Results
  change** from 2024: the default total for 2024 was 1,185.4 Mt and is
  now 1,095.0 Mt. Shipping (90.4 Mt, before the phase-in share) has its
  own value, `scheme = "maritime"`. An activity code the package does
  not know gives a warning and stays out of the totals.

- [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  and
  [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  return all free allocation, in its three parts. **Results change** for
  2013 onwards: the 2013 total was 894.8 million and is now 1,045.9
  million. Free allocation from the new entrants’ reserve and under
  Article 10c was left out.
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  has a column for each part.

- Free allocation for 2008 is returned (1,873.6 million). It was missing
  because that column is spelled differently in the file.

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  and
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  with an older `file_year`: **results change**. Files up to 2024 mark
  an empty cell with -1, which was returned as emissions of -1 tonne and
  is now `NA`. The 2023 file gives several Cypriot and Maltese
  installations the same identifier, which multiplied their rows:
  Cyprus’s 2022 emissions were 51.9 Mt and are now 4.4 Mt.

- [`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md):
  `compliance_status` held a year and now holds the status in words,
  with the year in a new column `compliance_year`. New columns
  `activity` and `scheme` tell shipping apart. The 2018 and 2019 files
  can be read again, the 2012 totals are no longer all `NA`, and the
  help says which years the totals cover.

- Aircraft operators have their name as `installation_name` in
  [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  and
  [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
  not a number.

- EU ETS functions accept `EL` for Greece and `UK` for the United
  Kingdom, and warn when a country, year, or scheme matches nothing.

- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  with only `to` returned nothing. It now starts in 2017, the first year
  EEX publishes, and earlier dates stop with a clear message.

- `co2_ukets_allocations("aviation")` returned the HTML of a web page
  and now returns the table. A web page is never cached as data.

- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  returns one row per account and year, as its help said, with numeric
  emissions, for the years with any (2021 to 2025). **Results change**:
  it returned one row per account with a text column for each year.
  “EXCLUDED” is now in `Emissions note`.

- [`co2_rggi_state_proceeds()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_state_proceeds.md)
  returns numbers, one row per auction, with the same columns for every
  state. **Results change**: the state’s “All Auctions” total is no
  longer a row, so summing New York’s proceeds gives USD 4,021m, not
  twice that. The first column is called `auction`. The figures are per
  auction; the help called them cumulative.

- [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)
  names its year columns for what they count, such as `retired_2024`.
  They were `2024...83` and the like, with nothing to tell four blocks
  apart.

- [`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md)
  stops with an explanation when the publisher’s sector file has all
  countries run together, as it has at the moment. The message for the
  missing regional file no longer fails itself.

- [`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
  deletes only the files this package downloaded. It deleted everything
  in the cache folder, including your own files if the folder was one
  you use.
  [`co2_cache_info()`](https://charlescoverdale.github.io/carbondata/reference/co2_cache_info.md)
  counts the same files.

- Files that publishers replace under the same name (DG CLIMA, UK ETS,
  RGGI, California) are downloaded again after 30 days. They were kept
  for ever. If the download fails, the old copy is used and a warning
  gives its age.

- A failed refresh no longer deletes the cached copy, and offline errors
  say that there was no connection rather than blaming the country, the
  report, or the publisher.

- [`co2_rggi_allowances()`](https://charlescoverdale.github.io/carbondata/reference/co2_rggi_allowances.md)
  strips all footnote marks from names, such as “Retired4,5”.

- Help and README: corrected what each source covers and the README’s EU
  ETS total for 2024 (1,095 million tonnes, not 1,190). The World Carbon
  Pricing Database is credited to Dolphin and Xiahou (2022), and the
  emissions-weighted prices to Dolphin and Merkle (2024). The help now
  gives the units of those prices (2021 US dollars), says that RGGI
  allowances are for short tons while ICAP’s RGGI prices are per metric
  tonne, says when the United Kingdom left the EU ETS figures, and names
  the sources that do not allow commercial use. The README is built from
  code.

- httr2 1.2.2 or later is needed.

## carbondata 0.2.2

CRAN release: 2026-12-05

- [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  failed on every call from 29 November 2026. CarbonPlan has paused
  OffsetsDB and published nothing since its 1 June 2026 snapshot, which
  then fell outside the 180-day walk back. When the walk finds nothing,
  the function now returns that last snapshot with a warning giving its
  age. The walk also checks thirty days at a time in parallel, so a full
  180 days takes about ten seconds rather than a minute and a half, and
  an unreachable bucket is reported as such rather than as a missing
  snapshot.

- [`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)
  documentation and error message no longer say the dashboard host
  refuses every automated request: it refuses some networks (HTTP 403)
  and serves others.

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
- [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)
  read sheet 1, which is now a “READ FIRST” cover sheet, and returned a
  98-row single-column frame of prose instead of the project register.
  It now reads the `PROJECTS` sheet (11,468 projects, 170 columns),
  locates the header row, and takes a `sheet` argument. It also picks
  the newest release by the date in the filename rather than lexically,
  which had selected the 2021 file because `v4` sorts above `v2026`.
- [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)
  and
  [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  now guess column types from the whole sheet. Several VROD columns stay
  blank well past readxl’s default 1000-row window and only fill in
  later, so they were typed as logical and every later value was
  discarded: 9 columns and 13,156 values in the 2026-06 release,
  including all 3,737 project registration dates and the project owner
  field.
- [`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)
  returned zero rows for older compliance files. Their header sits below
  a preamble (row 11 in the 2015 file) rather than on row 1, so every
  identifier parsed as `NA` and the country filter dropped everything.
  The header row is now located, and the identifier columns are
  required, so a layout change errors rather than returning an empty
  frame.
- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  excludes ICAP’s “(download)” copies of systems by default. ICAP
  publishes a second entry for several systems carrying the same prices
  under a `(download)` suffix, so asking for one system returned it
  twice, duplicating it in any chart or average. Pass
  `include_download = TRUE` to keep them.
- [`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md)
  returned zero rows for any `country` filter, because a banner row
  above the header meant no column matched and the identifiers came back
  as `NA`. It now finds the header row. The function also warns that DG
  CLIMA’s only bulk registry file is a snapshot dated 28 August 2012,
  which no amount of parsing fixes.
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
- [`co2_ukets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets_allocations.md)
  works again. DESNZ dropped the month from the filename
  (`...-table-march-2025.xlsx` became `...-table-2026.xlsx`), which the
  old pattern required.
- [`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md)
  works again, reading the `v2025.0.0` tag. The World Carbon Pricing
  Database stopped distributing through GitHub on 30 May 2026 and
  stripped the data from the default branch; new releases sit behind an
  emailed token. The `version` default changed from `"v2026.1"` to
  `"v2025.0.0"`, the last openly published snapshot.
- [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  walks back up to 180 days (was 7) and probes every day rather than
  stepping weekly past isolated snapshots. CarbonPlan’s daily publishing
  became irregular during 2026 and the last snapshot seen is 1 June
  2026, so the function warns when the newest available snapshot is more
  than a fortnight old.

### Known-unavailable sources

- [`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)
  gains a `path` argument. The dashboard host began rejecting
  non-browser clients in 2026: every programmatic request returns HTTP
  403 regardless of user agent, so the file cannot be fetched
  automatically. Download it in a browser and pass the local path. The
  function reports the direct URL when the fetch fails, and the `/about`
  page it used to scrape is now `/about-us`.

### New

- [`co2_ecp_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_ecp_prices.md)
  reads the emissions-weighted carbon price dataset published alongside
  WCPD at worldcarbonpricing.org. These endpoints are open and updated
  with each release, making this the live route to World Carbon Pricing
  Database derived data now that the GitHub distribution has stopped.
  Covers prices by jurisdiction and sector plus coverage shares by
  jurisdiction and sector. The publisher’s `region` endpoint is accepted
  but currently has no data file behind it for any gas, and says so
  rather than failing obscurely.
- [`co2_icap_systems()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_systems.md)
  lists the ICAP systems with date ranges and observation counts, so the
  exact `jurisdiction` names are discoverable.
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
  [`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md)
  consequently lists far more vintages, and all of them now parse:
  verified emissions back to 2015 and compliance back to 2012. Making
  that work meant handling three layout differences between vintages,
  namely a data sheet named after the year rather than `data` (2021), a
  Read Me preamble inside the data sheet pushing the header to about row
  21 (2022-2024), and allocation columns spelled `ALLOCATED_` rather
  than `ALLOCATION_` (2016 and earlier). As a cross-check, German 2015
  emissions now read as 464.7 Mt from every file vintage between 2016
  and 2025.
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
- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  builds its result by column instead of row-binding about 45,000
  single-row data frames, cutting a call from roughly 15 seconds to
  under 1.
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
- [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  example now guards the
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
  - [`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md):
    placeholder that always aborts (CAD Trust has no unauthenticated
    public API).

## carbondata 0.1.0

CRAN release: 2026-04-21

- Initial CRAN release.

### EU Emissions Trading System (5 functions)

- [`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
  fetches verified greenhouse-gas emissions by installation and year
  from the European Environment Agency.
- [`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md)
  fetches free allowance allocations.
- [`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)
  fetches surrendered units per installation per year.
- [`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)
  fetches EUA auction settlement prices from EEX public reports.
- [`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md)
  returns the EU ETS installation registry.

### Other compliance markets (3 functions)

- [`co2_ukets()`](https://charlescoverdale.github.io/carbondata/reference/co2_ukets.md)
  fetches UK ETS prices, verified emissions, and allocations.
- `co2_rggi()` fetches RGGI auction prices, quarterly emissions, and
  allowance distribution from the COATS system.
- `co2_california()` fetches California Cap-and-Trade auction settlement
  prices, emissions, and auction volumes.

### Cross-market aggregators (3 functions)

- [`co2_icap_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_icap_prices.md)
  fetches the ICAP Allowance Price Explorer dataset covering 20+ ETS
  jurisdictions globally.
- [`co2_world_bank()`](https://charlescoverdale.github.io/carbondata/reference/co2_world_bank.md)
  fetches the World Bank Carbon Pricing Dashboard (carbon taxes + ETS,
  70+ initiatives).
- [`co2_rff_pricing()`](https://charlescoverdale.github.io/carbondata/reference/co2_rff_pricing.md)
  fetches the RFF World Carbon Pricing Database (Dolphin, Pollitt,
  Newbery 2020).

### Voluntary markets (3 functions)

- [`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)
  fetches the Berkeley Voluntary Registry Offsets Database aggregating
  Verra, Gold Standard, ACR, CAR, and ART TREES.
- [`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)
  queries the CarbonPlan OffsetsDB REST API.
- [`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md)
  queries the Climate Action Data Trust (CAD Trust) API for Article
  6-aligned carbon credit metadata.

### Helpers (3 functions)

- [`co2_markets()`](https://charlescoverdale.github.io/carbondata/reference/co2_markets.md)
  lists all supported markets with coverage metadata.
- [`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
  empties the local download cache.
- [`co2_cache_info()`](https://charlescoverdale.github.io/carbondata/reference/co2_cache_info.md)
  reports what is cached and how much space it uses.

### Deferred to v0.2.0

- New Zealand ETS, Korea ETS, China national and pilot ETS
- Direct Verra / Gold Standard / Puro.earth registry scraping
- Rating provider integrations (Sylvera, BeZero, MSCI)
- Intraday carbon prices
