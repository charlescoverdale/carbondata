# Cross-market aggregators: ICAP, World Bank, WCPD, ECP.

# Public API behind worldcarbonpricing.org. Serves the emissions-
# weighted carbon price (ECP) dataset without a key.
.ecp_api_base <- "https://wcpd-dashboard.onrender.com/api/ecp"

#' ICAP Allowance Price Explorer
#'
#' Fetches allowance prices across 20+ Emissions Trading Systems from
#' the International Carbon Action Partnership (ICAP) Allowance Price
#' Explorer. Covers EU ETS, UK ETS, California, RGGI, New Zealand,
#' Korea, and other jurisdictions with auction and secondary-market
#' prices where available.
#'
#' **How current it is.** ICAP updates the feed about once a quarter, so the
#' latest prices can be several months old. For the latest auctions use
#' [co2_euets_price()] and [co2_california_prices()].
#'
#' **What a series holds.** EU ETS secondary prices are spot prices up to
#' 2018 and December futures from 2019. RGGI prices are per metric tonne,
#' 10.2% above the prices RGGI publishes per short ton: divide by 1.1023
#' before multiplying by allowances from [co2_rggi_allowances()].
#'
#' **Terms of use.** ICAP allows non-commercial use only, and asks for its
#' written permission before the data are reproduced: see the
#' [terms of use](https://icapcarbonaction.com/en/terms-use-and-documentation-notes-allowance-price-explorer).
#'
#' @param jurisdiction Optional character vector. Filter by
#'   jurisdiction name: a short name such as `"EU ETS"`, `"UK ETS"` or
#'   `"RGGI"`, an exact name, or part of one, in upper or lower case. When
#'   `NULL`, returns all. Use [co2_icap_systems()] to list the exact
#'   names.
#' @param include_download Logical. ICAP publishes a second "(download)"
#'   series for several systems: the same auctions, and a weekly average
#'   of secondary prices that ends six months earlier. It is the series
#'   ICAP offers for download. Excluded by default, so that a system does
#'   not appear twice in a chart or average. Set `TRUE` to keep it.
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than a day old.
#'
#' @return A data frame with `date`, `jurisdiction`, `market_type`
#'   (`"primary"` auction or `"secondary"`), `price`, `currency`,
#'   `price_usd`, and `price_eur`. `price` is in the currency named in
#'   `currency`, which is the system's own; `price_usd` and `price_eur`
#'   are ICAP's conversions of it at monthly average exchange rates, for
#'   comparing systems. Swiss auctions have been held in euros since November 2020,
#'   so `currency` is `"EUR"` for those, although ICAP labels the whole
#'   Swiss series CHF.
#'
#'   The three prices are `NA` for an auction that did not clear, which
#'   ICAP publishes as a price of zero (10 of the 12 New Zealand auctions
#'   between 2023 and March 2026, for example).
#'
#' @family aggregators
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   prices <- co2_icap_prices(jurisdiction = "EU ETS")
#' })
#' options(op)
#' }
co2_icap_prices <- function(jurisdiction = NULL, include_download = FALSE,
                            refresh = FALSE) {
  co2_check_flag(refresh)
  co2_check_flag(include_download, "include_download")
  if (!is.null(jurisdiction) &&
      (!is.character(jurisdiction) || length(jurisdiction) == 0L ||
       anyNA(jurisdiction) || !all(nzchar(trimws(jurisdiction))))) {
    cli_abort("{.arg jurisdiction} must be one or more names, such as {.val EU ETS}.")
  }
  body <- .icap_body(refresh)
  if (length(body) == 0L) return(data.frame())

  # Build one long vector per column rather than rbind-ing ~45,000
  # single-row data frames.
  parts <- list()
  for (sys in body) {
    name <- trimws(sys$name %||% NA_character_)
    curr <- if (!is.null(sys$currency)) sys$currency[[1L]] else "USD"
    for (mt in c("primary", "secondary")) {
      vals <- sys$values[[mt]]
      if (is.null(vals) || length(vals) == 0L) next
      # Each observation starts with the price in USD, EUR, and local
      # currency (checked against EEX, CARB, and UK auction results).
      # Auctions add price floors and reserve tiers after those three.
      usd <- .icap_value(vals, 1L)
      eur <- .icap_value(vals, 2L)
      price <- .icap_value(vals, 3L)
      keep <- !is.na(price)
      if (!any(keep)) next
      date <- names(vals)
      currency <- rep(curr, length(vals))
      # The Swiss registry has published its results in EUR since the first
      # auction after the link with the EU ETS (4 November 2020).
      swiss_eur <- curr == "CHF" & date >= "2020-11-04" & (price == eur) %in% TRUE
      currency[swiss_eur] <- "EUR"
      if (mt == "primary") {
        unsold <- price %in% 0
        usd[unsold] <- eur[unsold] <- price[unsold] <- NA
      }
      parts[[length(parts) + 1L]] <- list(
        date = date[keep],
        jurisdiction = rep(name, sum(keep)),
        market_type = rep(mt, sum(keep)),
        price = price[keep],
        currency = currency[keep],
        price_usd = usd[keep],
        price_eur = eur[keep]
      )
    }
  }
  if (length(parts) == 0L) return(data.frame())

  out <- data.frame(
    date = as.Date(unlist(lapply(parts, `[[`, "date"), use.names = FALSE)),
    jurisdiction = unlist(lapply(parts, `[[`, "jurisdiction"), use.names = FALSE),
    market_type = unlist(lapply(parts, `[[`, "market_type"), use.names = FALSE),
    price = unlist(lapply(parts, `[[`, "price"), use.names = FALSE),
    currency = unlist(lapply(parts, `[[`, "currency"), use.names = FALSE),
    price_usd = unlist(lapply(parts, `[[`, "price_usd"), use.names = FALSE),
    price_eur = unlist(lapply(parts, `[[`, "price_eur"), use.names = FALSE),
    stringsAsFactors = FALSE
  )

  # Every "(download)" entry has a main series for the same system, with the
  # same auctions and daily secondary prices in place of weekly averages, so
  # dropping them loses no system and avoids plotting a market twice.
  if (!include_download) {
    out <- out[!grepl("download\\)$", out$jurisdiction), , drop = FALSE]
  }

  if (!is.null(jurisdiction)) {
    out <- out[.icap_match(out$jurisdiction, jurisdiction), , drop = FALSE]
  }
  out <- out[order(out$jurisdiction, out$market_type, out$date), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# The i-th number of every ICAP observation in a series.
#' @noRd
.icap_value <- function(vals, i) {
  suppressWarnings(as.numeric(unlist(
    lapply(vals, function(v) {
      if (length(v) < i || is.null(v[[i]])) NA_real_ else v[[i]]
    }),
    use.names = FALSE
  )))
}

#' ICAP systems available
#'
#' Lists the emissions trading systems carried by the ICAP Allowance
#' Price Explorer, with the date range and number of observations for
#' each. Use this to find the exact `jurisdiction` names accepted by
#' [co2_icap_prices()].
#'
#' @inheritParams co2_icap_prices
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame with `jurisdiction`, `currency`, `market_type`,
#'   `first_date`, `last_date`, and `n_obs`.
#' @family aggregators
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try(co2_icap_systems())
#' options(op)
#' }
co2_icap_systems <- function(include_download = FALSE, refresh = FALSE) {
  df <- co2_icap_prices(include_download = include_download, refresh = refresh)
  if (nrow(df) == 0L) return(data.frame())
  key <- paste(df$jurisdiction, df$market_type, sep = "\r")
  split_df <- split(df, key)
  out <- do.call(rbind, lapply(split_df, function(g) {
    data.frame(
      jurisdiction = g$jurisdiction[1L],
      currency = paste(unique(g$currency), collapse = "/"),
      market_type = g$market_type[1L],
      first_date = min(g$date),
      last_date = max(g$date),
      n_obs = nrow(g),
      stringsAsFactors = FALSE
    )
  }))
  out <- out[order(out$jurisdiction, out$market_type), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' @noRd
.icap_body <- function(refresh = FALSE) {
  url <- "https://allowancepriceexplorer.icapcarbonaction.com/api/systems"
  dest <- file.path(co2_cache_dir(), "icap_prices.json")
  if (!co2_cached(dest, refresh, 1)) {
    cli_inform(c("i" = "Downloading ICAP Allowance Price Explorer data..."))
  }
  co2_download(url, dest, refresh = refresh, max_age_days = 1)
  jsonlite::fromJSON(dest, simplifyVector = FALSE)
}

# Common short names mapped to a regex over ICAP's official names.
# ICAP spells systems out in full and versions them ("European Union
# Emissions Trading System (from 2019)"), so the abbreviations people
# actually type match nothing on their own.
.icap_aliases <- list(
  "eu ets"      = "^European Union Emissions Trading System",
  "eu"          = "^European Union Emissions Trading System",
  "uk ets"      = "^United Kingdom Emissions Trading Scheme",
  "uk"          = "^United Kingdom Emissions Trading Scheme",
  "rggi"        = "^Regional Greenhouse Gas Initiative",
  "california"  = "^California Cap-and-(Trade|Invest)",
  "quebec"      = "^Qu.{1,2}bec Cap-and-(Trade|Invest)",
  "korea"       = "^Korean Emissions Trading System",
  "china"       = "^China National Emissions Trading System",
  "new zealand" = "^New Zealand Emissions Trading System",
  "nz ets"      = "^New Zealand Emissions Trading System",
  "germany"     = "^German National Emissions Trading System",
  "switzerland" = "^Switzerland Emissions Trading System",
  "washington"  = "^Washington Cap-and-Invest"
)

# Match user-supplied jurisdiction names against ICAP's official names,
# via alias, exact match, or substring, in that order.
#' @noRd
.icap_match <- function(available, wanted) {
  hit <- rep(FALSE, length(available))
  unmatched <- character(0L)
  clean <- tolower(trimws(available))
  for (w in wanted) {
    key <- tolower(trimws(w))
    this <- if (!is.null(.icap_aliases[[key]])) {
      grepl(.icap_aliases[[key]], trimws(available), ignore.case = TRUE)
    } else {
      clean == key | grepl(key, clean, fixed = TRUE)
    }
    if (!any(this)) unmatched <- c(unmatched, w)
    hit <- hit | this
  }
  if (length(unmatched) > 0L) {
    cli_abort(c(
      "No ICAP jurisdiction matches {.val {unmatched}}.",
      "i" = "Available: {.val {sort(unique(trimws(available)))}}",
      "i" = "Short names ({.val EU ETS}, {.val RGGI}), exact names, and parts of names all work.",
      "i" = "See {.fn co2_icap_systems} for the full list."
    ))
  }
  hit
}

.wb_dashboard_page <- "https://carbonpricingdashboard.worldbank.org/about-us"

# A file that was there on 2 August 2026, with data to August 2025. Tried
# when the page that names the current one cannot be read.
.wb_known_file <- paste0(
  "https://carbonpricingdashboard.worldbank.org",
  "/sites/default/files/2026-04/data_08_2025.xlsx"
)

#' World Bank Carbon Pricing Dashboard
#'
#' Reads the World Bank Carbon Pricing Dashboard Excel file, which
#' covers carbon taxes and emissions trading systems worldwide (87 of them
#' in 2026) with price, coverage, and revenue data.
#'
#' **Manual download may be required.** Since 2026 the dashboard host
#' has refused automated requests from some networks with HTTP 403, while
#' others still get the file. From a blocked network, open
#' <https://carbonpricingdashboard.worldbank.org/about-us> in a browser,
#' download the data file, and pass its location as `path`. A cached copy,
#' if there is one, is used with a warning.
#'
#' @param path Optional path to a locally downloaded dashboard `.xlsx`
#'   file. When supplied, no network request is made.
#' @param sheet Sheet to read. Default `1`. The workbook carries
#'   several sheets; pass a name or number to read another.
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame.
#' @family aggregators
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' wb <- try(co2_world_bank(), silent = TRUE)
#' options(op)
#' }
co2_world_bank <- function(path = NULL, sheet = 1L, refresh = FALSE) {
  co2_check_flag(refresh)
  if (length(sheet) != 1L || is.na(sheet) ||
      !(is.character(sheet) || is.numeric(sheet))) {
    cli_abort("{.arg sheet} must be the name or number of one sheet.")
  }
  if (!is.null(path)) {
    co2_check_string(path, "path")
    if (!file.exists(path)) {
      cli_abort("{.arg path} does not exist: {.file {path}}.")
    }
    return(co2_read_wb(path, sheet))
  }

  cli_inform(c("i" = "Resolving latest World Bank Carbon Pricing file..."))
  hits <- tryCatch(
    co2_scrape_links(.wb_dashboard_page, "/sites/default/files/[^\"]+\\.xlsx$"),
    error = function(e) e
  )
  if (inherits(hits, "error")) {
    cached <- tryCatch(co2_cached_instead("^wb_.*\\.xlsx$", hits, refresh),
                       error = function(e) NULL)
    if (!is.null(cached)) return(co2_read_wb(cached, sheet))
    hits <- character(0L)
  }
  known <- length(hits) == 0L
  url <- if (known) .wb_known_file else co2_latest_release(hits)

  filename <- co2_safe_filename(basename(url))
  dest <- file.path(co2_cache_dir(), paste0("wb_", filename))
  if (co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  } else {
    cli_inform(c("i" = "Downloading {.file {filename}}..."))
    tryCatch(co2_download(url, dest, refresh = refresh), co2_http_403 = function(e) {
      cli_abort(c(
        "The World Bank dashboard host refused the request (HTTP 403).",
        "i" = "It blocks automated clients from some networks, so {.pkg carbondata} cannot fetch this file from here.",
        "*" = "Open {.url {(.wb_dashboard_page)}} in a browser and download the data file.",
        "*" = "Then give its location: {.code co2_world_bank(path = \"...\")}"
      ))
    })
  }
  if (known) {
    cli_warn(c(
      "!" = "The dashboard page names no file that could be read, so this is the file with data to August 2025.",
      "i" = "Look for a newer one at {.url {(.wb_dashboard_page)}} and pass it with {.arg path}."
    ))
  }
  co2_read_wb(dest, sheet)
}

co2_read_wb <- function(path, sheet) {
  df <- readxl::read_excel(path, sheet = sheet, guess_max = 1048576L)
  co2_clean_names(as.data.frame(df, stringsAsFactors = FALSE))
}

#' World Carbon Pricing Database (WCPD)
#'
#' Fetches the World Carbon Pricing Database of Dolphin and Xiahou (2022)
#' for one country, state, or province: the carbon tax rate and emissions
#' trading price that apply to CO2 from each IPCC sector and fuel, by year
#' from 1989 to 2022.
#'
#' **National files hold national schemes only.** Canada and the United
#' States therefore show no carbon price. Their schemes are in the files for
#' provinces and states, such as `"British_Columbia"` and `"California"`.
#' There are also files for the provinces of China and the prefectures and
#' states of Japan and Mexico.
#'
#' **Not the newest release.** The function reads the `v2025.0.0` release,
#' the last on GitHub: 201 national and 175 subnational files. On 30 May 2026
#' the publisher moved new releases to <https://worldcarbonpricing.org>. For
#' average prices to a more recent year, from the same publisher, see
#' [co2_ecp_prices()].
#'
#' **Terms of use.** The database is licensed under CC BY-NC-ND 4.0, which
#' does not allow commercial use.
#'
#' @param country Character. Name of a country, state, or province. Spaces
#'   and underscores are the same. Country names follow the World Bank's:
#'   `"United Kingdom"`, `"Korea_Rep"`, `"Russian_Federation"`.
#' @param version Character. Git tag of the dataset release to read.
#'   Default `"v2025.0.0"`.
#' @param refresh Re-download? Default `FALSE`.
#'
#' @return A data frame with one row per year, IPCC sector (`ipcc_code`),
#'   and fuel (`Product`). `tax` and `ets` are 1 where a tax or a trading
#'   system applies. `tax_rate_incl_ex_clcu` is the tax rate net of
#'   exemptions (the highest, where fuels within a category are taxed at
#'   different rates) and `ets_price` the allowance price, both per tonne of
#'   CO2 in the currency in `tax_curr_code` and `ets_curr_code`. The `ets_2_`
#'   columns hold a second trading system.
#'
#' @references
#' Dolphin, G. and Xiahou, Q. (2022). "World carbon pricing database:
#' sources and methods." \emph{Scientific Data}, 9, 573.
#' <doi:10.1038/s41597-022-01659-x>
#'
#' @family aggregators
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   uk <- co2_rff_pricing("United Kingdom")
#' })
#' options(op)
#' }
co2_rff_pricing <- function(country, version = "v2025.0.0", refresh = FALSE) {
  if (missing(country)) cli_abort("{.arg country} is required.")
  co2_check_string(country, "country")
  co2_check_string(version, "version")
  co2_check_flag(refresh)
  name <- gsub(" +", "_", trimws(country))
  filename <- sprintf("wcpd_co2_%s.csv", name)
  dest <- file.path(co2_cache_dir(), paste0("rff_", version, "_", filename))
  if (!co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Downloading World Carbon Pricing Database for {name}..."))
    fetch <- function(level) {
      co2_download(sprintf(
        "https://raw.githubusercontent.com/g-dolphin/WorldCarbonPricingDatabase/%s/_dataset/data/CO2/%s/%s",
        version, level, utils::URLencode(filename)
      ), dest, refresh = refresh)
    }
    not_there <- function(e) {
      cli_abort(c(
        "No WCPD file for {.val {country}} in release {.val {version}}.",
        "i" = "Country names follow the World Bank's, such as {.val United_Kingdom}, {.val Korea_Rep} and {.val Russian_Federation}.",
        "i" = "All names: {.url https://github.com/g-dolphin/WorldCarbonPricingDatabase/tree/{version}/_dataset/data/CO2}"
      ))
    }
    tryCatch(fetch("national"), co2_http_404 = function(e) {
      tryCatch(fetch("subnational"), co2_http_404 = not_there)
    })
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  df <- utils::read.csv(dest, stringsAsFactors = FALSE, check.names = FALSE,
                        na.strings = c("", "NA"))
  if (name %in% c("Canada", "United_States") && !any(df$tax %in% 1 | df$ets %in% 1)) {
    cli_inform(c(
      "!" = "This file holds national schemes only, so it shows no carbon price for {gsub('_', ' ', name)}.",
      "i" = "Schemes of {if (name == 'Canada') 'provinces' else 'states'} are in files of their own, such as {.val {if (name == 'Canada') 'British_Columbia' else 'California'}}."
    ))
  }
  df
}

#' Emissions-weighted carbon prices (ECP)
#'
#' Fetches the emissions-weighted carbon price dataset published at
#' <https://worldcarbonpricing.org>: the average price paid per tonne across
#' all of a jurisdiction's emissions, those with no price counted as zero.
#' It is derived from the World Carbon Pricing Database ([co2_rff_pricing()]).
#'
#' `level = "jurisdiction"` returns average effective carbon prices by
#' jurisdiction and year and `"sector"` disaggregates by IPCC sector.
#' Coverage shares, the fraction of emissions subject to a price, come
#' from `"coverage"` (by jurisdiction) and `"coverage_sector"`.
#'
#' `"region"` is accepted because the publisher documents the endpoint,
#' but their server currently has no data file behind it for any gas;
#' the call errors with that explanation until they restore it. Their
#' `"sector"` and `"coverage_sector"` files are also unusable as of
#' December 2026: every country is run together into one row per sector
#' and year. The function checks for this and stops, and will return the
#' data again once the publisher repairs the files.
#'
#' **Terms of use.** The data are for non-commercial use: the publisher's
#' website gives the licence as CC BY-NC-SA 4.0.
#'
#' @param level Character. One of `"jurisdiction"` (default),
#'   `"sector"`, `"coverage"`, `"coverage_sector"`, or `"region"`.
#' @param gas Character. Greenhouse gas: `"CO2"` (default), `"CH4"`, or
#'   `"N2O"`.
#' @param country Optional character vector of jurisdiction names to
#'   filter (matched case-insensitively, e.g. `"United Kingdom"`).
#' @param refresh Re-download? Default `FALSE`. Cached copies refresh
#'   automatically after 30 days.
#'
#' @return A data frame with one row per jurisdiction and year. Prices are
#'   in constant 2021 US dollars per tonne, converted at the 2019 exchange
#'   rate and adjusted for each country's inflation.
#'
#'   In the names of the price columns, `ets` is the part from emissions
#'   trading, `tax` the part from carbon taxes, and `all` their sum. `jurCO2`
#'   averages over all of the jurisdiction's CO2 emissions and `jurGHG` over
#'   all of its greenhouse gases. `supra` columns give what a state or
#'   province contributes to its country's average, and are `NA` for
#'   countries.
#'
#'   Countries, their states and provinces, and `World` are rows of the same
#'   table, so do not add or average over all of them.
#'
#' @references
#' Dolphin, G. and Merkle, M. (2024). "Emissions-weighted carbon price:
#' sources and methods." \emph{Scientific Data}, 11, 1017.
#' <doi:10.1038/s41597-024-03121-6>
#'
#' @family aggregators
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   ecp <- co2_ecp_prices(country = "United Kingdom")
#' })
#' options(op)
#' }
co2_ecp_prices <- function(level = c("jurisdiction", "sector", "coverage",
                                     "coverage_sector", "region"),
                           gas = "CO2", country = NULL, refresh = FALSE) {
  level <- match.arg(level)
  co2_check_string(gas, "gas")
  co2_check_flag(refresh)
  if (!is.null(country) &&
      (!is.character(country) || length(country) == 0L || anyNA(country))) {
    cli_abort("{.arg country} must be one or more names, such as {.val United Kingdom}.")
  }
  endpoint <- switch(level,
    jurisdiction    = "prices-jurisdiction",
    sector          = "prices-sector",
    region          = "prices-region",
    coverage        = "coverage-jurisdiction",
    coverage_sector = "coverage-sector"
  )
  url <- sprintf("%s/%s?gas=%s&format=csv", .ecp_api_base, endpoint,
                 utils::URLencode(gas, reserved = TRUE))
  dest <- file.path(co2_cache_dir(), sprintf("ecp_%s_%s.csv", endpoint, gas))
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading ECP {level} data..."))
  }
  tryCatch(
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age),
    co2_http_404 = function(e) {
      if (level == "region") {
        cli_abort(c(
          "The publisher has no regional data file behind this endpoint.",
          "i" = "{.url {(.ecp_api_base)}/prices-region} returns 404 for every gas.",
          "i" = "Use {.code level = \"jurisdiction\"} and aggregate, or retry later."
        ))
      }
      cli_abort(c(
        "The publisher has no ECP {level} data for gas {.val {gas}}.",
        "i" = "Endpoint: {.url {url}}"
      ))
    }
  )

  df <- utils::read.csv(dest, stringsAsFactors = FALSE, check.names = FALSE,
                        na.strings = c("", "NA"))
  if (.ecp_collapsed(df)) {
    cli_abort(c(
      "The ECP {level} file is malformed at source: all countries are run together in one row.",
      "i" = "The fault is in the publisher's file, not in your request: {.url {url}}",
      "i" = "Use {.code level = \"jurisdiction\"} or {.code level = \"coverage\"}, which are intact, or pass {.code refresh = TRUE} later to look for a repaired file."
    ))
  }
  if (!is.null(country) && nrow(df) > 0L) {
    jur <- co2_pick(df, c("jurisdiction", "region", "country"), required = TRUE)
    df <- df[tolower(trimws(jur)) %in% tolower(trimws(country)), , drop = FALSE]
    if (nrow(df) == 0L) {
      cli_warn(c("!" = "No rows matched {.val {country}}."))
    }
    rownames(df) <- NULL
  }
  df
}

# A jurisdiction cell holding many names pasted together. The longest real
# name in the intact files has 39 characters.
#' @noRd
.ecp_collapsed <- function(df) {
  "jurisdiction" %in% names(df) && any(nchar(df$jurisdiction, "bytes") > 200L, na.rm = TRUE)
}
