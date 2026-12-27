# List supported carbon markets

Returns a data frame of the carbon markets (compliance and voluntary)
supported by this package, with coverage metadata.

## Usage

``` r
co2_markets(type = c("all", "compliance", "voluntary"))
```

## Arguments

- type:

  Character. One of `"all"` (default), `"compliance"`, or `"voluntary"`.

## Value

A data frame with columns `market`, `name`, `type`, `coverage_start`,
`jurisdiction`, `function_name`, and `notes`.

## Examples

``` r
co2_markets()
#>        market                                               name       type
#> 1      eu_ets                        EU Emissions Trading System compliance
#> 2      uk_ets                        UK Emissions Trading Scheme compliance
#> 3        rggi                 Regional Greenhouse Gas Initiative compliance
#> 4  california California Cap-and-Invest (formerly Cap-and-Trade) compliance
#> 5        icap                      ICAP Allowance Price Explorer compliance
#> 6  world_bank                World Bank Carbon Pricing Dashboard compliance
#> 7         rff               World Carbon Pricing Database (WCPD) compliance
#> 8         ecp              Emissions-weighted carbon price (ECP) compliance
#> 9        vrod       Berkeley Voluntary Registry Offsets Database  voluntary
#> 10 offsets_db                               CarbonPlan OffsetsDB  voluntary
#>    coverage_start                              jurisdiction
#> 1            2008        EU, Iceland, Liechtenstein, Norway
#> 2            2021                            United Kingdom
#> 3            2008          US Northeast (11 states in 2026)
#> 4            2013                                California
#> 5            2005              Global (20+ trading systems)
#> 6            1990 Global (carbon taxes and trading systems)
#> 7            1989   201 countries, 175 states and provinces
#> 8            1989                  Global (by jurisdiction)
#> 9            1996                     Global (6 registries)
#> 10           1996                     Global (7 registries)
#>                                                                                                                   function_name
#> 1  co2_euets_emissions, co2_euets_allocations, co2_euets_surrendered, co2_euets_price, co2_euets_installations, co2_euets_files
#> 2                                                                                              co2_ukets, co2_ukets_allocations
#> 3                                                                                  co2_rggi_allowances, co2_rggi_state_proceeds
#> 4                                                                                    co2_california_prices, co2_california_caps
#> 5                                                                                             co2_icap_prices, co2_icap_systems
#> 6                                                                                                                co2_world_bank
#> 7                                                                                                               co2_rff_pricing
#> 8                                                                                                                co2_ecp_prices
#> 9                                                                                                                      co2_vrod
#> 10                                                                                                               co2_offsets_db
#>                                                                                                                                                     notes
#> 1                  About 8,500 installations and 360 aircraft operators, and shipping from 2024. The latest year is incomplete. Auction prices from 2017.
#> 2                                                                             Launched 2021 after Brexit; covers power, industry, aviation, and shipping.
#> 3                                                            Power stations only; quarterly auctions since September 2008. Allowances are for short tons.
#> 4                                                                      Multi-sector; linked with Quebec (Western Climate Initiative); quarterly auctions.
#> 5                                                               Prices in local currency, USD, and EUR. Updated about quarterly. Non-commercial use only.
#> 6                                                                         Host refuses automated requests from some networks; may need a manual download.
#> 7                                                                Reads the v2025.0.0 release (1989 to 2022), the last on GitHub. Non-commercial use only.
#> 8  Average carbon prices and coverage derived from WCPD, in constant 2021 USD. Sector files malformed at source (December 2026). Non-commercial use only.
#> 9                                                           Verra, Gold Standard, ACR, CAR, ART TREES, and Isometric. New version about every two months.
#> 10                                                                                                   Parquet snapshots; updates paused after 1 June 2026.
co2_markets(type = "compliance")
#>       market                                               name       type
#> 1     eu_ets                        EU Emissions Trading System compliance
#> 2     uk_ets                        UK Emissions Trading Scheme compliance
#> 3       rggi                 Regional Greenhouse Gas Initiative compliance
#> 4 california California Cap-and-Invest (formerly Cap-and-Trade) compliance
#> 5       icap                      ICAP Allowance Price Explorer compliance
#> 6 world_bank                World Bank Carbon Pricing Dashboard compliance
#> 7        rff               World Carbon Pricing Database (WCPD) compliance
#> 8        ecp              Emissions-weighted carbon price (ECP) compliance
#>   coverage_start                              jurisdiction
#> 1           2008        EU, Iceland, Liechtenstein, Norway
#> 2           2021                            United Kingdom
#> 3           2008          US Northeast (11 states in 2026)
#> 4           2013                                California
#> 5           2005              Global (20+ trading systems)
#> 6           1990 Global (carbon taxes and trading systems)
#> 7           1989   201 countries, 175 states and provinces
#> 8           1989                  Global (by jurisdiction)
#>                                                                                                                  function_name
#> 1 co2_euets_emissions, co2_euets_allocations, co2_euets_surrendered, co2_euets_price, co2_euets_installations, co2_euets_files
#> 2                                                                                             co2_ukets, co2_ukets_allocations
#> 3                                                                                 co2_rggi_allowances, co2_rggi_state_proceeds
#> 4                                                                                   co2_california_prices, co2_california_caps
#> 5                                                                                            co2_icap_prices, co2_icap_systems
#> 6                                                                                                               co2_world_bank
#> 7                                                                                                              co2_rff_pricing
#> 8                                                                                                               co2_ecp_prices
#>                                                                                                                                                    notes
#> 1                 About 8,500 installations and 360 aircraft operators, and shipping from 2024. The latest year is incomplete. Auction prices from 2017.
#> 2                                                                            Launched 2021 after Brexit; covers power, industry, aviation, and shipping.
#> 3                                                           Power stations only; quarterly auctions since September 2008. Allowances are for short tons.
#> 4                                                                     Multi-sector; linked with Quebec (Western Climate Initiative); quarterly auctions.
#> 5                                                              Prices in local currency, USD, and EUR. Updated about quarterly. Non-commercial use only.
#> 6                                                                        Host refuses automated requests from some networks; may need a manual download.
#> 7                                                               Reads the v2025.0.0 release (1989 to 2022), the last on GitHub. Non-commercial use only.
#> 8 Average carbon prices and coverage derived from WCPD, in constant 2021 USD. Sector files malformed at source (December 2026). Non-commercial use only.
```
