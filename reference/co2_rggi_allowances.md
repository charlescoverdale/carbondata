# Allowances in RGGI, by state

How many allowances each state in the Regional Greenhouse Gas Initiative
(RGGI) had for a year, and what became of them. RGGI limits the CO2 of
power stations in the north-east of the United States. The first year is
2009.

## Usage

``` r
co2_rggi_allowances(year = NULL, refresh = FALSE)
```

## Arguments

- year:

  One or more years, from 2009. The default is the newest.

- refresh:

  `TRUE` to download the tables again. By default a saved copy is used
  for 7 days.

## Value

A data frame with one row for each state and year. All figures are in
allowances of one short ton of CO2, and `NA` where RGGI has "N/A" or no
such column:

- `state` and `year`

- `budget`, the allowances that the state set for the year

- `adjusted_budget`, the budget less the adjustment for allowances left
  over from earlier years, which RGGI made for 2014 to 2025. In other
  years it is the budget

- `sold_at_auction`, `sold_from_reserve` (extra allowances, on top of
  the budget, that are sold when prices are high: the cost containment
  reserve) and `sold_at_fixed_price`. To count all the allowances for a
  year, add `sold_from_reserve` to `adjusted_budget`

- `from_set_aside`, handed out by the state for purposes of its own,
  `left_in_set_aside` and `retired_set_aside`

- `retired_unsold` and `retired_sold`, retired after an auction, and
  `unsold`, offered but neither sold nor retired

- `early_reduction`, early reduction allowances for 2009 to 2011, on top
  of the budget. Only the table for 2009 has them

- `offsets`, allowances awarded to projects outside the power sector

## Details

**The unit is the short ton.** An RGGI allowance is for one short ton of
CO2, which is 0.907 metric tonnes. Multiply by 0.90718474 before you
compare with Europe.

States join and leave, so totals of different years are not for the same
places. There were ten states up to 2011, nine from 2012 to 2019, ten in
2020, eleven from 2021 to 2023, ten in 2024 and 2025, and eleven in
2026. New Jersey was out from 2012 to 2019. Virginia was in from 2021 to
2023 and came back on 1 July 2026, so its budget for 2026 is for half a
year.

RGGI brings the tables up to date for past years too, for example when a
state retires allowances. The table for the present year fills up with
each quarterly auction.

For the prices at auction see RGGI's [Allowance Prices and
Volumes](https://www.rggi.org/auctions/auction-results/prices-volumes).

## Source and licence

RGGI, Inc., [Allowance
Distribution](https://www.rggi.org/allowance-tracking/allowance-distribution).
RGGI's [terms of
use](https://www.rggi.org/sites/default/files/Uploads/RGGI-Inc-Documents/Website_Terms_Of_Use.pdf)
offer the information for informational purposes only and as it is,
without any promise that it is right. They say nothing about copying it,
so ask RGGI if you want to republish the tables.

## See also

Other United States:
[`co2_california_prices()`](https://charlescoverdale.github.io/carbondata/reference/co2_california_prices.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  rggi <- co2_rggi_allowances(2024)
  rggi[c("state", "adjusted_budget", "sold_at_auction")]
})
#> ℹ Downloading RGGI's allowance table for 2024.
#>            state adjusted_budget sold_at_auction
#> 1    Connecticut         3644134         3571889
#> 2       Delaware         2536457         2536457
#> 3          Maine         2051959         2047411
#> 4       Maryland        12587605        11231741
#> 5  Massachusetts         8954639         8603088
#> 6  New Hampshire         2973461         2973461
#> 7     New Jersey        13056971        11607564
#> 8       New York        21783380        19383380
#> 9   Rhode Island         1407694         1407694
#> 10       Vermont          405309          401256
options(op)
# }
```
