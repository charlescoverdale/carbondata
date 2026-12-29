# Prices at EU ETS auctions

The price and the volume of every auction of EU allowances on the
European Energy Exchange (EEX) since 2017, in euros for an allowance of
one tonne of CO2 equivalent. There are several auctions a week. EEX adds
each one to its report for the year.

## Usage

``` r
co2_euets_price(
  from = NULL,
  to = NULL,
  year = NULL,
  allowance = c("general", "aviation"),
  refresh = FALSE
)
```

## Arguments

- from, to:

  The first and the last day, as a date or text such as `"2024-06-30"`.
  With `to` alone the result starts in 2017.

- year:

  One or more years, from 2017, in place of `from` and `to`. With none
  of the three you get the newest report. In January that can be the one
  for last year.

- allowance:

  `"general"` or `"aviation"`.

- refresh:

  `TRUE` to download the reports again. By default the report for the
  present year is saved for a day, and those for earlier years for good.

## Value

A data frame with one row for each auction, the oldest first:

- `date`

- `auction_name`, which says who sold: the countries that auction
  together (EU), Germany (DE), Poland (PL), or the United Kingdom for
  Northern Ireland (NIR)

- `contract`, EEX's code: `T3PA` for general allowances, `EAA3` for
  aviation

- `status`: `"successful"`, or `NA` before 2020, when the report does
  not say

- `price_eur`, the price that all winning bidders paid, in euros for
  each tonne

- `min_bid_eur` and `max_bid_eur`, the lowest and the highest bid

- `volume_t`, allowances sold, in tonnes of CO2 equivalent

## Details

General allowances and aviation allowances were sold in separate
auctions at separate prices, so you get one or the other. EEX last sold
aviation allowances in 2024.

Until the end of 2020 the United Kingdom sold its allowances on another
exchange, ICE Futures Europe. Those auctions are not here, so `volume_t`
does not add up to all that was sold. The Commission's [report for
2020](https://op.europa.eu/en/publication-detail/-/publication/363c0cd0-363e-11ec-bd8e-01aa75ed71a1/language-en)
has the totals in table 3. For general allowances EEX's auctions are 11
per cent short of them in 2017 and 2018 and 14 per cent short in 2020.
For aviation allowances they are 15 per cent short in 2017 and 2018 and
22 per cent short in 2020. In 2019 nothing is missing.

Sometimes an auction is cancelled, for example when the bids are too
low. It has no price and nothing is sold, so it is left out, and a
message gives its date.

These are prices at auction, not on the market between auctions. For
2012 to 2016 EEX has a zip file on its [auctions
page](https://www.eex.com/en/markets/environmentals/eu-ets1-eu-ets2-auctions/eu-ets1-auctions).

## Source and licence

EEX, [Emission Spot Primary Market Auction
Report](https://public.eex-group.com/eex/eua-auction-report/). EU law
has EEX publish the results of its auctions ([Regulation
2023/2830](https://op.europa.eu/en/publication-detail/-/publication/327b30d8-9ed9-11ee-b164-01aa75ed71a1/language-en),
Articles 51 and 52), but the reports are not open data. The
[disclaimer](https://www.eex.com/en/disclaimer) on EEX's website allows
one copy for personal, non-commercial use. It asks for EEX's written
approval before content is used commercially, published or passed on.
The function downloads the reports from EEX to your own computer. Ask
EEX before you do more with them.

## See also

Other EU ETS:
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  prices <- co2_euets_price(year = 2025)
  weighted.mean(prices$price_eur, prices$volume_t)
})
#> ℹ Downloading EEX's auction report for 2025.
#> [1] 73.43193
options(op)
# }
```
