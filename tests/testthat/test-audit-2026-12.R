# Regression tests for the faults found by the December 2026 audit. The
# fixtures are cut-down copies of each publisher's layout, so these run
# without a connection; the live tests at the end check whole files.

# --- ICAP ------------------------------------------------------------------

icap_fixture <- function(dir) {
  series <- function(name, code, symbol, primary) {
    list(name = name, currency = list(code, symbol),
         values = list(primary = primary, secondary = list()))
  }
  json <- list(
    series("European Union Emissions Trading System (from 2019) ", "EUR", "e",
           list("2024-06-11" = c(75.65, 70.31, 70.31))),
    series("United Kingdom Emissions Trading Scheme ", "GBP", "p",
           list("2021-05-19" = c(61.93, 50.99, 43.99, 22, 0, 0, 0, 0))),
    series("Switzerland Emissions Trading System ", "CHF", "f",
           list("2019-11-12" = c(18.28, 16.54, 18.15),
                "2020-11-04" = c(27.59, 23.31, 23.31))),
    series("New Zealand Emissions Trading System (From 2024) ", "NZD", "$",
           list("2024-03-20" = c(38.97, 35.84, 64, 64, 184, 230, 0, 0),
                "2024-06-19" = c(0, 0, 0, 64, 184, 230, 0, 0)))
  )
  writeLines(jsonlite::toJSON(json, auto_unbox = TRUE),
             file.path(dir, "icap_prices.json"))
}

test_that("ICAP prices are in the currency they are labelled with", {
  icap_fixture(local_cache())
  p <- co2_icap_prices(c("EU ETS", "UK ETS"))
  # EEX settled the EU auction of 11 June 2024 at EUR 70.31, and the first
  # UK auction cleared at GBP 43.99.
  expect_equal(p$price, c(70.31, 43.99))
  expect_equal(p$currency, c("EUR", "GBP"))
  expect_equal(p$price_usd, c(75.65, 61.93))
  expect_equal(p$price_eur, c(70.31, 50.99))
})

test_that("Swiss auctions held in euros are labelled EUR", {
  icap_fixture(local_cache())
  # Swiss registry: 18.15 CHF in November 2019, 23.31 EUR in November 2020.
  p <- co2_icap_prices("Switzerland")
  expect_equal(p$price, c(18.15, 23.31))
  expect_equal(p$currency, c("CHF", "EUR"))
  expect_equal(co2_icap_systems()$currency[3], "CHF/EUR")
})

test_that("an ICAP auction that did not clear has no price", {
  icap_fixture(local_cache())
  p <- co2_icap_prices("NZ ETS")
  expect_equal(p$price, c(64, NA))
  expect_equal(p$price_usd, c(38.97, NA))
  expect_equal(mean(p$price, na.rm = TRUE), 64)
})

# --- EU ETS ----------------------------------------------------------------

euets_fixture <- function(dir, file_year = 2025, extra = NULL) {
  y <- function(p, yrs) paste0(p, "_", yrs)
  header <- c("REGISTRY_CODE", "IDENTIFIER_IN_REG", "INSTALLATION_NAME",
              "INSTALLATION_IDENTIFIER", "PERMIT_IDENTIFIER",
              "MAIN_ACTIVITY_TYPE_CODE",
              "ALLOCATION_2024", "ALLOCATION_RESERVE_2024",
              "ALLOCATION_TRANSITIONAL_2024", "VERIFIED_EMISSIONS_2024",
              "ALLOCATION_2013", "ALLOCATION_RESERVE_2013",
              "ALLOCATION_TRANSITIONAL_2013", "VERIFIED_EMISSIONS_2013",
              "ALLOCATION2008", "VERIFIED_EMISSIONS_2008")
  write_sheets(
    file.path(dir, sprintf("verified_emissions_%d_en.xlsx", file_year)),
    `Read Me` = list("Date of Extraction"),
    data = c(list(
      "Please see \"Read Me\" sheet", NA, header,
      c("PL", "Elektrownia", "Power plant", "1", "P1", "20",
        "100", "10", "1", "500", "600", "30", "700", "2000", "900", "1500"),
      c("GR", "Kerameia", "Tile works", "2", "P2", "32",
        "50", "n/a", "n/a", "80", "-1", "-1", "-1", "-1", "40", "60"),
      c("AT", "Austrian Airlines AG", "440", "200146", "P3", "10",
        "7", "0", "0", "20", "9", "0", "0", "Excluded", "n/a", "n/a"),
      c("DK", "8108 SHIPPING", "SHIPPING", "3", NA, "50",
        "n/a", "n/a", "n/a", "1000", rep("n/a", 6)),
      c("DE", "ETS2 account", "ETS2 account", "4", NA, "60",
        "n/a", "n/a", "n/a", "9000", rep("n/a", 6))
    ), extra)
  )
  local_mocked_bindings(.euets_live_uuids = function(kind) NULL,
                        .package = "carbondata", .env = parent.frame())
}

test_that("maritime emissions are not counted as power, industry, and aviation", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  e <- quietly(co2_euets_emissions(year = 2024))
  expect_equal(sum(e$verified_emissions_tco2e), 500 + 80 + 20)
  expect_false("50" %in% e$activity)
  m <- quietly(co2_euets_emissions(year = 2024, scheme = "maritime"))
  expect_equal(m$verified_emissions_tco2e, 1000)
  a <- quietly(co2_euets_emissions(year = 2024, scheme = "all"))
  expect_equal(sort(unique(a$scheme)), c("ets1", "ets2", "maritime"))
})

test_that("an unknown activity code is reported and kept out of the total", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache(), extra = list(
    c("FR", "New sector", "New sector", "5", NA, "70",
      "n/a", "n/a", "n/a", "3000", rep("n/a", 6))
  ))
  expect_warning(e <- suppressMessages(co2_euets_emissions(year = 2024)), "70")
  expect_equal(sum(e$verified_emissions_tco2e), 600)
  a <- quietly(co2_euets_emissions(year = 2024, scheme = "all"))
  expect_equal(a$scheme[a$activity == "70"], "unknown")
})

test_that("free allocation is the sum of its three parts", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  a <- quietly(co2_euets_allocations(country = "PL", year = 2013))
  expect_equal(a$allocation_eua, 600 + 30 + 700)
  expect_equal(a$allocation_existing_eua, 600)
  expect_equal(a$allocation_new_entrants_eua, 30)
  expect_equal(a$allocation_art10c_eua, 700)
  # A missing part does not blank the total; three missing parts do.
  g <- quietly(co2_euets_allocations(country = "GR"))
  expect_equal(g$allocation_eua[g$year == 2024], 50)
  expect_true(is.na(g$allocation_eua[g$year == 2013]))
  e <- quietly(co2_euets_emissions(country = "PL", year = 2013))
  expect_equal(e$allocation_eua, 1330)
})

test_that("the 2008 allocation column is read although it is spelled ALLOCATION2008", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  a <- quietly(co2_euets_allocations(year = 2008))
  expect_equal(sum(a$allocation_eua, na.rm = TRUE), 900 + 40)
  e <- quietly(co2_euets_emissions(country = "PL", year = 2008))
  expect_equal(e$allocation_eua, 900)
})

test_that("the blank code -1 of older files is NA, not a figure", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  e <- quietly(co2_euets_emissions(country = "GR", year = 2013))
  expect_true(is.na(e$verified_emissions_tco2e))
  expect_true(is.na(e$allocation_eua))
})

test_that("installations that share an identifier are not multiplied", {
  skip_if_not_installed("writexl")
  cy <- function(name, v) {
    c("CY", name, name, "2.1E+18", NA, "8", "1", "0", "0", v, rep("n/a", 6))
  }
  euets_fixture(local_cache(), extra = list(cy("A", "10"), cy("B", "20"), cy("C", "30")))
  e <- quietly(co2_euets_emissions(country = "CY", year = 2024))
  expect_equal(nrow(e), 3L)
  expect_equal(sum(e$verified_emissions_tco2e), 60)
})

test_that("aircraft operators are named", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  e <- quietly(co2_euets_emissions(country = "AT", year = 2024))
  expect_equal(e$installation_name, "Austrian Airlines AG")
})

test_that("EU ETS filters accept EL and UK and warn when nothing matches", {
  skip_if_not_installed("writexl")
  euets_fixture(local_cache())
  expect_equal(nrow(quietly(co2_euets_emissions(country = "EL", year = 2024))), 1L)
  expect_warning(suppressMessages(co2_euets_emissions(country = "UK")), "UK")
  expect_error(co2_euets_allocations(year = 2005), "between 2008")
})

test_that("compliance status is a status, and the year has its own column", {
  skip_if_not_installed("writexl")
  d <- local_cache()
  euets_fixture(d)
  # The 2018 and 2019 files spell the first column REGISTRY_COD.
  header <- c("REGISTRY_COD", "INSTALLATION_NAME", "INSTALLATION_IDENTIFIER",
              "PERMIT_IDENTIFIER", "MAIN_ACTIVITY_TYPE_CODE", "COMPLIANCE_CODE",
              "COMPLIANCE_STATUS_LATEST_YEAR", "TOTAL_VERIFIED_EMISSIONS",
              "TOTAL_SURRENDERED_ALLOWANCES", "YEAR_OF_FIRST_EMISSIONS",
              "YEAR_OF_LAST_EMISSIONS", "ACCOUNT_CLOSURE")
  write_sheets(file.path(d, "compliance_2024_code_en.xlsx"), Sheet = list(
    header, NA,
    c("FR", "Works", "1", "P", "20", "A", "2024", "10", "10", "2005", "NOT SET", "OPEN"),
    c("FR", "Kiln", "2", "P", "32", "B", "2023", "10", "5", "2005", "NOT SET", "OPEN"),
    c("FR", "Ship", "3", "P", "50", "C", "2024", "NOT CALCULATED", "0", "2024", "NOT SET", "OPEN"),
    c("FR", "Mill", "4", "P", "36", "EXCLUDED SINCE 2021", "0", "0", "0", "2005", "NOT SET", "OPEN")
  ))
  s <- quietly(co2_euets_surrendered(file_year = 2024))
  expect_equal(nrow(s), 4L)
  expect_equal(s$compliance_status,
               c("compliant", "not compliant", "emissions not reported", "excluded"))
  expect_equal(s$compliance_year, c(2024L, 2023L, 2024L, NA))
  expect_equal(s$scheme, c("ets1", "ets1", "maritime", "ets1"))
})

test_that("an EUA price range with only an end date starts in 2017", {
  local_cache()
  asked <- character(0)
  local_mocked_bindings(co2_download = function(url, dest, ...) {
    asked <<- c(asked, url)
    stop("enough")
  })
  expect_error(suppressMessages(co2_euets_price(to = "2025-12-31")), "enough")
  expect_match(asked[1], "report-2017-data")
  expect_error(co2_euets_price(from = "2015-01-01"), "start in 2017")
})

# --- UK ETS ----------------------------------------------------------------

test_that("the UK aviation table comes from the CSV, not its web preview", {
  local_cache()
  csv <- "https://assets.publishing.service.gov.uk/media/ab/uk-ets-aviation-allocation-table-april-2026.csv"
  html <- "https://www.gov.uk/csv-preview/ab/uk-ets-aviation-allocation-table-april-2026.csv"
  # A page cached by an earlier version under the CSV's name must not be used.
  writeLines(c("<!DOCTYPE html>", "<html lang=en>"),
             file.path(getOption("carbondata.cache_dir"), basename(csv)))
  local_mocked_bindings(
    co2_scrape_links = function(...) c(html, csv),
    co2_download = function(url, dest, ...) {
      writeLines(if (url == csv) c("Operator ID,2021", "7,100") else "<!DOCTYPE html>", dest)
      dest
    }
  )
  a <- suppressMessages(co2_ukets_allocations("aviation"))
  expect_equal(names(a), c("Operator ID", "2021"))
})

test_that("co2_latest_release ranks GOV.UK names by month", {
  u <- paste0("https://x/media/", c("zz", "aa"),
              "/uk-ets-allocation-table-", c("april", "october"), "-2026.xlsx")
  expect_match(co2_latest_release(u), "october")
})

test_that("co2_ukets returns one row per account-year with numeric emissions", {
  skip_if_not_installed("writexl")
  d <- local_cache()
  f <- "UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx"
  write_sheets(file.path(d, f), Information = list("Information"), Data = list(
    c("Operator ID", "Installation name", "Recorded emissions 2024",
      "Recorded emissions 2025", "Cumulative emissions",
      "Static surrender status 2024", "NACE"),
    c("1", "Works", "10", "20", "30", "A", "2410"),
    c("2", "Kiln", "EXCLUDED", "5", "5", "EXCLUDED", "2351")
  ))
  local_mocked_bindings(co2_scrape_links = function(...) paste0("https://x/", f))
  u <- suppressMessages(co2_ukets())
  expect_equal(nrow(u), 4L)
  expect_equal(u$year, c(2024L, 2025L, 2024L, 2025L))
  expect_equal(u$`Recorded emissions`, c(10, 20, NA, 5))
  expect_equal(u$`Emissions note`, c(NA, NA, "EXCLUDED", NA))
  expect_equal(u$`Static surrender status`, c("A", NA, "EXCLUDED", NA))
})

# --- RGGI ------------------------------------------------------------------

test_that("RGGI proceeds are numeric, without totals, and combine across states", {
  skip_if_not_installed("writexl")
  d <- local_cache()
  sold <- "Control Period Allowances Sold"
  paid <- "Control Period Allowance Proceeds"
  write_sheets(file.path(d, "rggi_NY_Proceeds_by_Auction.xlsx"), S = list(
    c("NY", paste("1st", sold), paste("1st", paid), paste("2nd", sold),
      paste("2nd", paid), "Total Allowances Sold", "Total Auction Proceeds"),
    c("Auction 1", rep("--", 6)),
    c("Auction 2", "12422161", "41986904.18", "--", "--", "12422161", "41986904.18"),
    c("Auction 3", "12422161", "43601785.11", "776385", "2367974.25", "13198546", "45969759.36"),
    c("All Auctions", "24844322", "85588689.29", "776385", "2367974.25", "25620707", "87956663.54"),
    NA, c(NA, "In addition, NY sold set-aside allowances:")
  ))
  # New Jersey calls its last column something else and lacks a period.
  write_sheets(file.path(d, "rggi_NJ_Proceeds_by_Auction.xlsx"), S = list(
    c("NJ", paste("2nd", sold), paste("2nd", paid), "Total Allowances Sold", "Total Proceeds"),
    c("Auction 3", "100", "307", "100", "307"),
    c("All Auctions", "100", "307", "100", "307")
  ))
  ny <- suppressMessages(co2_rggi_state_proceeds("NY"))
  expect_equal(ny$auction, paste("Auction", 1:3))
  expect_equal(sum(ny$`Total Auction Proceeds`, na.rm = TRUE), 87956663.54)
  both <- rbind(ny, suppressMessages(co2_rggi_state_proceeds("NJ")))
  expect_equal(both$state, c("NY", "NY", "NY", "NJ"))
  expect_equal(both$`Total Auction Proceeds`[4], 307)
})

test_that("RGGI footnote marks are stripped from names", {
  skip_if_not_installed("writexl")
  f <- tempfile(fileext = ".xlsx")
  write_sheets(f, S = list(
    "Title", c("State", "Set-Aside Allowances Retired4,5", "Early Reduction Allowances (ERAs)6"),
    c("Connecticut1,2", "1", "2"), c("Total", "1", "2")
  ))
  r <- co2_parse_rggi_allowances(f, 2009)
  expect_equal(names(r), c("state", "Set-Aside Allowances Retired",
                           "Early Reduction Allowances (ERAs)"))
  expect_equal(r$state[1], "Connecticut")
})

test_that("a vector of states or dates gets a clear error", {
  expect_error(co2_rggi_state_proceeds(c("NY", "MA")), "one two-letter")
  expect_error(co2_offsets_db(date = c("2026-01-01", "2026-02-01")), "single date")
})

# --- ECP -------------------------------------------------------------------

test_that("a collapsed ECP file is blamed on the publisher", {
  d <- local_cache()
  names <- paste(rep(c("Afghanistan", "Germany", "Zimbabwe"), 20), collapse = "")
  writeLines(c("ipcc_code,year,jurisdiction,ecp", paste0("1A1A1,2020,", names, ",3")),
             file.path(d, "ecp_prices-sector_CO2.csv"))
  expect_error(suppressMessages(co2_ecp_prices("sector", country = "Germany")),
               "malformed at source")
})

test_that("the missing ECP region file gives the intended message", {
  local_cache()
  local_mocked_bindings(co2_download = function(...) {
    stop(structure(class = c("co2_http_404", "error", "condition"),
                   list(message = "HTTP 404", call = NULL)))
  })
  expect_error(suppressMessages(co2_ecp_prices("region")), "no regional data file")
})

# --- Downloads and cache -----------------------------------------------------

test_that("offline errors name the connection, not the user's request", {
  local_cache()
  httr2::local_mocked_responses(offline)
  expect_error(suppressMessages(co2_rff_pricing("Germany")), "resolve host")
  expect_error(suppressMessages(co2_world_bank()), "resolve host")
  expect_error(suppressMessages(co2_ukets()), "resolve host")
  expect_error(suppressMessages(co2_ecp_prices()), "resolve host")
  httr2::local_mocked_responses(function(req) httr2::response(404))
  expect_error(suppressMessages(co2_rff_pricing("Narnia")), "No WCPD file")
})

test_that("a failed refresh keeps the cached copy", {
  d <- local_cache()
  f <- file.path(d, "rff_v2025.0.0_wcpd_co2_United_Kingdom.csv")
  writeLines(c("jurisdiction,year", "United Kingdom,2020"), f)
  httr2::local_mocked_responses(offline)
  expect_error(suppressMessages(co2_rff_pricing("United_Kingdom", refresh = TRUE)))
  expect_true(file.exists(f))
})

test_that("files replaced in place are refreshed after 30 days", {
  d <- local_cache()
  f <- file.path(d, "california_allowance_prices.csv")
  writeLines(c("Joint Auction,Quarter Year,Current Auction Settlement Price,Auction Reserve Price",
               "Joint Auction 1,Q4 2014,$12.10 ,$11.34 "), f)
  httr2::local_mocked_responses(offline)
  expect_no_warning(suppressMessages(co2_california_prices()))
  Sys.setFileTime(f, Sys.time() - 700 * 86400)
  # The attempt fails here, so the old copy is used and its age is given.
  expect_warning(p <- suppressMessages(co2_california_prices()), "700 days ago")
  expect_equal(p$settlement_price_usd, 12.10)
})

test_that("an auction report cached before its year ended is not final", {
  d <- local_cache()
  f <- file.path(d, "emission-spot-primary-market-auction-report-2024-data.xlsx")
  file.create(f)
  Sys.setFileTime(f, as.POSIXct("2024-06-30", tz = "UTC"))
  limit <- NULL
  local_mocked_bindings(co2_download = function(url, dest, refresh, max_age_days) {
    limit <<- max_age_days
    stop("enough")
  })
  expect_error(suppressMessages(co2_euets_price(year = 2024)), "enough")
  expect_equal(limit, 1)
  Sys.setFileTime(f, as.POSIXct("2025-02-01", tz = "UTC"))
  expect_error(suppressMessages(co2_euets_price(year = 2024)), "enough")
  expect_equal(limit, Inf)
})

test_that("co2_clear_cache deletes only what the package wrote", {
  d <- local_cache()
  ours <- c("icap_prices.json", "verified_emissions_2025_en.xlsx",
            "vrod_Voluntary-Registry-Offsets-Database--v2026-10.xlsx",
            "UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx",
            "ukets_price.csv", "compliance_2024_code_en.xlsx.part")
  dir.create(file.path(d, "results"))
  theirs <- c("thesis.docx", file.path("results", "model.csv"), "prices.csv")
  file.create(file.path(d, c(ours, theirs)))
  expect_equal(co2_cache_info()$n_files, length(ours))
  expect_message(co2_clear_cache(), "Left 3 other items")
  expect_setequal(list.files(d, recursive = TRUE), theirs)
})

# --- VROD ------------------------------------------------------------------

test_that("VROD year columns say what they count", {
  skip_if_not_installed("writexl")
  d <- local_cache()
  f <- "Voluntary-Registry-Offsets-Database--v2026-10.xlsx"
  write_sheets(file.path(d, paste0("vrod_", f)), PROJECTS = list(
    "Voluntary Registry Offsets Database", "All projects",
    c("Filter", NA, "Credits issued by vintage year >> for credits issued by issuance year scroll right",
      NA, "Credits retired or cancelled in:", NA, "Credits remaining by vintage:", NA,
      NA, "Credits issued by issuance year << for credits issued by vintage year, scroll left", NA),
    c("Project ID", "Name", "2023", "2024", "2023", "2024", "2023", "2024",
      "Website", "2023", "2024"),
    c("VCS1", "Forest", "1", "2", "3", "4", "5", "6", "w", "7", "8")
  ))
  local_mocked_bindings(co2_scrape_links = function(...) paste0("https://x/", f))
  v <- suppressMessages(co2_vrod())
  expect_equal(names(v), c("Project ID", "Name",
    "issued_vintage_2023", "issued_vintage_2024", "retired_2023", "retired_2024",
    "remaining_2023", "remaining_2024", "Website", "issued_2023", "issued_2024"))
  expect_equal(as.numeric(v$retired_2024), 4)
  expect_equal(as.numeric(v$issued_2024), 8)
})

test_that("changed VROD headings keep the file's names, with a warning", {
  expect_warning(
    n <- co2_vrod_names(c("Project ID", "1996...2"), c(NA, "Something new")),
    "headings"
  )
  expect_equal(n, c("Project ID", "1996...2"))
})

# --- Live files --------------------------------------------------------------

skip_unless_live <- function() {
  skip_on_cran()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("CARBONDATA_LIVE_TESTS")),
              "Set CARBONDATA_LIVE_TESTS=1 to run live tests.")
}

test_that("live: ICAP's EU prices equal EEX, and California's equal CARB", {
  skip_unless_live()
  local_cache()
  icap <- quietly(co2_icap_prices("EU ETS"))
  icap <- icap[icap$market_type == "primary", ]
  eex <- quietly(co2_euets_price(year = 2024))
  m <- merge(icap, eex[eex$contract == "T3PA", c("date", "price_eur")], by = "date")
  expect_gt(nrow(m), 200)
  expect_equal(median(m$price / m$price_eur.y), 1)
  ca <- quietly(co2_icap_prices("California"))
  ca <- ca[ca$market_type == "primary", ]
  ca$quarter_year <- paste0(quarters(ca$date), " ", format(ca$date, "%Y"))
  m <- merge(ca, quietly(co2_california_prices()), by = "quarter_year")
  expect_gt(nrow(m), 40)
  expect_equal(m$price, m$settlement_price_usd)
})

test_that("live: EU ETS totals match the columns of the DG CLIMA file", {
  skip_unless_live()
  d <- local_cache()
  e <- quietly(co2_euets_emissions(year = c(2023, 2024), scheme = "all", file_year = 2025))
  a <- quietly(co2_euets_allocations(year = c(2008, 2013), file_year = 2025))
  raw <- as.data.frame(quietly(readxl::read_excel(
    file.path(d, "verified_emissions_2025_en.xlsx"), "data", skip = 2, col_types = "text"
  )))
  total <- function(col, keep = TRUE) sum(quietly(as.numeric(raw[[col]]))[keep], na.rm = TRUE)
  sea <- raw$MAIN_ACTIVITY_TYPE_CODE == "50"
  got <- tapply(e$verified_emissions_tco2e, list(e$scheme, e$year), sum, na.rm = TRUE)
  expect_equal(got["ets1", "2024"], total("VERIFIED_EMISSIONS_2024", !sea))
  expect_equal(got["maritime", "2024"], total("VERIFIED_EMISSIONS_2024", sea))
  expect_equal(sum(a$allocation_eua[a$year == 2008], na.rm = TRUE), total("ALLOCATION2008"))
  expect_equal(sum(a$allocation_eua[a$year == 2013], na.rm = TRUE),
               total("ALLOCATION_2013") + total("ALLOCATION_RESERVE_2013") +
                 total("ALLOCATION_TRANSITIONAL_2013"))
})

test_that("live: RGGI proceeds of every state sum to RGGI's own totals", {
  skip_unless_live()
  d <- local_cache()
  for (s in c("CT", "NJ", "NY", "VA")) {
    p <- quietly(co2_rggi_state_proceeds(s))
    raw <- as.data.frame(quietly(readxl::read_excel(
      file.path(d, sprintf("rggi_%s_Proceeds_by_Auction.xlsx", s)), col_types = "text"
    )))
    col <- grep("^Total (Auction )?Proceeds$", names(raw))
    own <- as.numeric(raw[[col]][which(raw[[1]] == "All Auctions")])
    expect_equal(sum(p$`Total Auction Proceeds`, na.rm = TRUE), own, tolerance = 1e-6)
  }
})

# Figures read off the publishers' files and pages on 27 December 2026.
# Registries revise past years a little, hence the tolerances.
test_that("live: headline figures are the publishers'", {
  skip_unless_live()
  local_cache()
  total <- function(x) sum(quietly(as.numeric(x)), na.rm = TRUE)

  # Scheme totals in million tonnes, UK compliance report of June 2026.
  uk <- quietly(co2_ukets())
  mt <- tapply(uk[["Recorded emissions"]], uk$year, total) / 1e6
  expect_equal(as.numeric(mt[as.character(2021:2025)]),
               c(107.87, 110.55, 96.68, 85.61, 79.72), tolerance = 0.02)

  a <- quietly(co2_ukets_allocations())
  expect_equal(total(a[["(C) Allocation (Total) 2021"]]) / 1e6, 37.80, tolerance = 0.02)
  expect_equal(total(a[["(C) Allocation (Total) 2027"]]) / 1e6, 25.21, tolerance = 0.05)

  # CARB: the parts of the 2013 and 2026 budgets, in million allowances.
  caps <- quietly(co2_california_caps())
  by_year <- vapply(c("2013", "2026"), function(y) {
    total(gsub(",", "", caps[[grep(y, names(caps))[1L]]]))
  }, 0) / 1e6
  expect_equal(unname(by_year), c(162.8, 254.0), tolerance = 0.001)

  # Carbon Price Support of GBP 18 and the yearly UK ETS price.
  w <- quietly(co2_rff_pricing("United Kingdom"))
  power <- w[w$ipcc_code == "1A1A1" & w$Product == "Coal", ]
  expect_equal(power$ets_price[match(2021:2022, power$year)], c(51.62, 75.47))
  expect_equal(power$tax_rate_incl_ex_clcu[power$year == 2022], 18)
  ca <- quietly(co2_rff_pricing("California"))
  expect_gt(sum(ca$ets, na.rm = TRUE), 0)

  # A state's contribution to its country's average adds up to that average.
  e <- quietly(co2_ecp_prices())
  y <- e[e$year == 2024, ]
  expect_equal(y$ecp_all_jurCO2_usd_k, y$ecp_ets_jurCO2_usd_k + y$ecp_tax_jurCO2_usd_k,
               tolerance = 1e-4)
  expect_true(is.na(y$ecp_all_supraCO2_usd_k[y$jurisdiction == "United Kingdom"]))

  # Berkeley: 2.74 billion credits in version 2026-10.
  v <- quietly(co2_vrod())
  expect_gte(total(v[["Total Credits Issued"]]), 2.7e9)
  expect_setequal(intersect(v[["Voluntary Registry"]],
                            c("ACR", "ART", "CAR", "GOLD", "ISO", "VCS")),
                  c("ACR", "ART", "CAR", "GOLD", "ISO", "VCS"))

  i <- quietly(co2_euets_installations())
  expect_gte(nrow(i), 16394L)
})
