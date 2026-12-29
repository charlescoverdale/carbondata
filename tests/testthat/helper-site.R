# A stand-in for the five websites. The files in fixtures/ are described in
# data-raw/test_fixtures.R.

quiet <- function(x) suppressMessages(suppressWarnings(x))
fixture <- function(name) readBin(testthat::test_path("fixtures", name), "raw", 1e6)
page <- function(...) paste0("<!DOCTYPE html><html>", paste0("<a href=\"", c(...), "\">x</a>", collapse = "\n"), "</html>")

EU <- "https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en"
EU_FILE <- "https://climate.ec.europa.eu/document/download/abc_en?filename=verified_emissions_2025_en.xlsx"
EU_OLD <- "https://climate.ec.europa.eu/document/download/def_en?filename=verified_emissions_2015_en.xlsx"
EEX <- "https://public.eex-group.com/eex/eua-auction-report/"
EEX_FILE <- paste0(EEX, "emission-spot-primary-market-auction-report-%d-data.xlsx")
UK <- "https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports/section5/section5.html"
UK_4 <- gsub("section5", "section4", UK)
UK_FILE <- "https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports/files/UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx"
RGGI <- "https://www.rggi.org/allowance-tracking/allowance-distribution"
RGGI_FILE <- "https://www.rggi.org/sites/default/files/Uploads/Allowance-Tracking/%d_Allowance-Distribution.xlsx"
CARB <- "https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard"
CARB_FILE <- "https://ww2.arb.ca.gov/sites/default/files/2026-12/allowance_prices.csv"

site <- function() {
  stats::setNames(
    list(
      page("/other", sub("https://climate.ec.europa.eu", "", c(EU_FILE, EU_OLD), fixed = TRUE)),
      fixture("euets_2025.xlsx"), fixture("euets_2015.xlsx"),
      page("../", basename(sprintf(EEX_FILE, c(2022, 2026)))),
      fixture("eex_2022.xlsx"), fixture("eex_2026.xlsx"),
      page("../files/UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx"), fixture("ukets.xlsx"),
      page(sprintf(RGGI_FILE, c(2009, 2024))), fixture("rggi_2009.xlsx"), fixture("rggi_2024.xlsx"),
      page("/sites/default/files/2026-12/allowance_prices.csv"), fixture("california.csv")
    ),
    c(EU, EU_FILE, EU_OLD, EEX, sprintf(EEX_FILE, c(2022, 2026)), UK, UK_FILE,
      RGGI, sprintf(RGGI_FILE, c(2009, 2024)), CARB, CARB_FILE)
  )
}

# Answer for the websites for the length of a test, with an empty folder for files.
# `change` replaces or removes (NULL) addresses, and a number is sent as an error code.
# Returns a function that gives the addresses asked for so far.
local_site <- function(change = list(), env = parent.frame()) {
  withr::local_options(carbondata.cache_dir = withr::local_tempdir(.local_envir = env), .local_envir = env)
  serve(change, env)
}

# The same, keeping the folder: a later day, on which the websites may have changed.
serve <- function(change = list(), env = parent.frame()) {
  forget()
  pages <- site()
  for (url in names(change)) pages[url] <- change[url]
  asked <- character()
  httr2::local_mocked_responses(function(req) {
    asked <<- c(asked, req$url)
    body <- pages[[req$url]]
    if (is.null(body)) return(httr2::response(404))
    if (is.numeric(body)) return(httr2::response(body))
    httr2::response(200, body = if (is.raw(body)) body else charToRaw(body))
  }, env = env)
  function() asked
}

# No connection at all.
unplug <- function(env = parent.frame()) {
  forget()
  httr2::local_mocked_responses(function(req) stop("Could not resolve host"), env = env)
}

forget <- function() rm(list = ls(.session), envir = .session)
saved <- function() list.files(getOption("carbondata.cache_dir"), full.names = TRUE)
make_old <- function(days = 40) invisible(lapply(saved(), Sys.setFileTime, Sys.time() - days * 86400))

# Read a table and change it first: the publisher has changed its file.
real_read_table <- read_table
alter_table <- function(change, env = parent.frame()) {
  testthat::local_mocked_bindings(read_table = function(...) change(real_read_table(...)), .env = env)
}
