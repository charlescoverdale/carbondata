#' List supported carbon markets
#'
#' Returns a data frame of the carbon markets (compliance and
#' voluntary) supported by this package, with coverage metadata.
#'
#' @param type Character. One of `"all"` (default), `"compliance"`,
#'   or `"voluntary"`.
#'
#' @return A data frame with columns `market`, `name`, `type`,
#'   `coverage_start`, `jurisdiction`, `function_name`, and `notes`.
#'
#' @family helpers
#' @export
#' @examples
#' co2_markets()
#' co2_markets(type = "compliance")
co2_markets <- function(type = c("all", "compliance", "voluntary")) {
  type <- match.arg(type)
  out <- co2_markets_data
  if (type != "all") {
    out <- out[out$type == type, , drop = FALSE]
    rownames(out) <- NULL
  }
  out
}

# Built-in markets lookup table
co2_markets_data <- data.frame(
  market = c(
    "eu_ets", "uk_ets", "rggi", "california",
    "icap", "world_bank", "rff", "ecp",
    "vrod", "offsets_db"
  ),
  name = c(
    "EU Emissions Trading System",
    "UK Emissions Trading Scheme",
    "Regional Greenhouse Gas Initiative",
    "California Cap-and-Invest (formerly Cap-and-Trade)",
    "ICAP Allowance Price Explorer",
    "World Bank Carbon Pricing Dashboard",
    "World Carbon Pricing Database (WCPD)",
    "Emissions-weighted carbon price (ECP)",
    "Berkeley Voluntary Registry Offsets Database",
    "CarbonPlan OffsetsDB"
  ),
  type = c(
    "compliance", "compliance", "compliance", "compliance",
    "compliance", "compliance", "compliance", "compliance",
    "voluntary", "voluntary"
  ),
  coverage_start = c(
    2008L, 2021L, 2008L, 2013L,
    2005L, 1990L, 1989L, 1989L,
    1996L, 1996L
  ),
  jurisdiction = c(
    "EU, Iceland, Liechtenstein, Norway", "United Kingdom",
    "US Northeast (11 states in 2026)", "California",
    "Global (20+ trading systems)", "Global (carbon taxes and trading systems)",
    "201 countries, 175 states and provinces", "Global (by jurisdiction)",
    "Global (6 registries)", "Global (7 registries)"
  ),
  function_name = c(
    "co2_euets_emissions, co2_euets_allocations, co2_euets_surrendered, co2_euets_price, co2_euets_installations, co2_euets_files",
    "co2_ukets, co2_ukets_allocations",
    "co2_rggi_allowances, co2_rggi_state_proceeds",
    "co2_california_prices, co2_california_caps",
    "co2_icap_prices, co2_icap_systems",
    "co2_world_bank",
    "co2_rff_pricing",
    "co2_ecp_prices",
    "co2_vrod",
    "co2_offsets_db"
  ),
  notes = c(
    "About 8,500 installations and 360 aircraft operators, and shipping from 2024. The latest year is incomplete. Auction prices from 2017.",
    "Launched 2021 after Brexit; covers power, industry, aviation, and shipping.",
    "Power stations only; quarterly auctions since September 2008. Allowances are for short tons.",
    "Multi-sector; linked with Quebec (Western Climate Initiative); quarterly auctions.",
    "Prices in local currency, USD, and EUR. Updated about quarterly. Non-commercial use only.",
    "Host refuses automated requests from some networks; may need a manual download.",
    "Reads the v2025.0.0 release (1989 to 2022), the last on GitHub. Non-commercial use only.",
    "Average carbon prices and coverage derived from WCPD, in constant 2021 USD. Sector files malformed at source (December 2026). Non-commercial use only.",
    "Verra, Gold Standard, ACR, CAR, ART TREES, and Isometric. New version about every two months.",
    "Parquet snapshots; updates paused after 1 June 2026."
  ),
  stringsAsFactors = FALSE
)
