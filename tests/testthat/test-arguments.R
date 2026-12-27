test_that("arguments of the wrong kind are refused in words", {
  for (bad in list(c(2024, 2025), NA)) {
    expect_error(quietly(co2_euets_emissions(file_year = bad)), "single year")
  }
  expect_error(co2_euets_emissions(year = 2024.5), "whole numbers")
  expect_error(co2_euets_emissions(year = 2007), "between 2008")
  expect_error(co2_euets_price(from = "2025-06-01", to = "2025-01-01"), "after")
  for (f in list(co2_ukets, co2_ukets_allocations, co2_euets_emissions,
                 co2_euets_price, co2_rggi_allowances, co2_california_caps,
                 co2_california_prices, co2_icap_prices, co2_vrod,
                 co2_offsets_db, co2_world_bank, co2_ecp_prices)) {
    expect_error(f(refresh = NA), "refresh")
  }
  expect_error(co2_ecp_prices(gas = c("CO2", "CH4")), "gas")
  expect_error(co2_ecp_prices(country = NA), "country")
  expect_error(co2_rff_pricing(NA_character_), "country")
  for (bad in list(NA_character_, "", character(0), 1)) {
    expect_error(co2_icap_prices(bad), "jurisdiction")
  }
})

test_that("an ICAP name is text, not a pattern", {
  available <- c("Washington Cap-and-Invest Program",
                 "European Union Emissions Trading System (from 2019) ")
  expect_equal(.icap_match(available, "(from 2019)"), c(FALSE, TRUE))
  expect_error(.icap_match(available, "Cap.and"), "No ICAP jurisdiction")
  renamed <- "California Cap-and-Invest Program"
  expect_true(.icap_match(renamed, "california"))
})

test_that("WCPD names can have spaces, and states are looked for too", {
  local_cache()
  asked <- character(0)
  local_mocked_bindings(co2_fetch = function(url, dest) {
    asked <<- c(asked, url)
    if (!grepl("/subnational/wcpd_co2_New_York", url)) {
      cli::cli_abort("404", class = "co2_http_404")
    }
    writeLines(c("jurisdiction,year,tax,ets", "New York,2022,0,1"), dest)
    dest
  }, .package = "carbondata")
  x <- quietly(co2_rff_pricing("New York"))
  expect_equal(x$ets, 1L)
  expect_match(asked[1], "/national/wcpd_co2_New_York.csv")
  expect_error(quietly(co2_rff_pricing("South Korea")), "Korea_Rep")
})

test_that("the national file of the United States says what it leaves out", {
  d <- local_cache()
  writeLines(c("jurisdiction,year,tax,ets", "United States,2022,0,0"),
             file.path(d, "rff_v2025.0.0_wcpd_co2_United_States.csv"))
  expect_message(co2_rff_pricing("United States"), "California")
  writeLines(c("jurisdiction,year,tax,ets", "Namibia,2022,0,0"),
             file.path(d, "rff_v2025.0.0_wcpd_co2_Namibia.csv"))
  expect_no_message(co2_rff_pricing("Namibia"), message = "national schemes")
})
