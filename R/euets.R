# EU ETS data from DG CLIMA Union Registry (bulk XLSX) and EEX
# (public auction XLSX reports).
#
# DG CLIMA publishes three families of files per compliance year:
#   - verified_emissions_YYYY_en.xlsx  (emissions + allocations)
#   - compliance_YYYY_code_en.xlsx     (cumulative surrendered totals)
#   - stationary_installations_union_registryr.xls  (registry snapshot)
#
# EEX publishes per-year primary auction reports:
#   - emission-spot-primary-market-auction-report-YYYY-data.xlsx
#
# The DG CLIMA document IDs are year-specific and change with each
# annual release; the EEX files use a stable year-parameterised URL.

.euets_dgclima_base <- "https://climate.ec.europa.eu/document/download"
.euets_eex_base <- "https://public.eex-group.com/eex/eua-auction-report"

# Landing page listing every Union Registry file with its UUID. Scraped
# at runtime so new annual releases work without a package update; the
# hardcoded lists below are the offline fallback (verified 2026-12-25).
.euets_registry_page <- "https://climate.ec.europa.eu/eu-action/eu-emissions-trading-system-eu-ets/union-registry_en"

.euets_verified_emissions_uuids <- list(
  "2025" = "53018483-62b3-499e-9ab9-b4a831cc44f4",
  "2024" = "385daec1-0970-44ab-917d-f500658e72aa",
  "2023" = "ebb2c20e-8737-4a73-b6ba-a4b7e78ecc01",
  "2022" = "8f79885d-c567-4db2-9711-71ee8a29a037",
  "2021" = "9bcb5ebd-47bd-49af-8c19-a24df8077cf9"
)

.euets_compliance_uuids <- list(
  "2025" = "f7de3320-ca3d-43d1-afd4-bf0b5d3d355f",
  "2024" = "b80300cf-7608-405d-969e-8b016687640e",
  "2023" = "42495a32-cb4c-4772-9a2a-d08781c8ed61",
  "2022" = "7e7268a1-fa21-4f73-b368-6e9571262e2f",
  "2021" = "86a31a71-dff3-4729-86d0-943685c20dc1"
)

.euets_installations_uuid <- "9662827d-33a4-48ac-bf3f-d0b3712cd3f8"

# Scrape current file UUIDs from the Union Registry page, returning a
# named list year -> uuid for the given kind ("verified_emissions" or
# "compliance"). Results are memoised per session in co2_env. Returns
# NULL when the page is unreachable so callers can fall back to the
# hardcoded lists.
.euets_live_uuids <- function(kind) {
  memo_key <- paste0("euets_uuids_", kind)
  if (!is.null(co2_env[[memo_key]])) return(co2_env[[memo_key]])

  html <- tryCatch({
    resp <- httr2::req_perform(co2_request(.euets_registry_page))
    if (httr2::resp_status(resp) >= 400L) return(NULL)
    httr2::resp_body_string(resp)
  }, error = function(e) NULL)
  if (is.null(html)) return(NULL)

  pattern <- sprintf(
    "download/([a-f0-9-]+)_en\\?filename=%s_(\\d{4})[^\"&]*\\.xlsx",
    if (kind == "verified_emissions") "verified_emissions" else "compliance"
  )
  m <- regmatches(html, gregexpr(pattern, html))[[1L]]
  if (length(m) == 0L) return(NULL)
  uuid <- sub(pattern, "\\1", m)
  year <- sub(pattern, "\\2", m)
  keep <- !duplicated(year)
  out <- as.list(uuid[keep])
  names(out) <- year[keep]
  co2_env[[memo_key]] <- out
  out
}

# Live UUIDs when the registry page is reachable, hardcoded fallback
# otherwise. Live years extend the fallback so a new April release is
# picked up automatically.
.euets_uuids <- function(kind) {
  fallback <- if (kind == "verified_emissions") {
    .euets_verified_emissions_uuids
  } else {
    .euets_compliance_uuids
  }
  live <- .euets_live_uuids(kind)
  if (is.null(live)) {
    cli_inform(
      c("i" = "The Union Registry page could not be read, so using the file list bundled with the package, which may miss the newest file."),
      .frequency = "once", .frequency_id = "carbondata_registry_page"
    )
    return(fallback)
  }
  merged <- fallback
  merged[names(live)] <- live
  merged[order(as.integer(names(merged)), decreasing = TRUE)]
}

#' EU ETS verified emissions
#'
#' Fetches annual verified greenhouse-gas emissions for installations
#' covered by the EU Emissions Trading System, from the DG CLIMA
#' Union Registry bulk download. Coverage: ~10,000 stationary
#' installations plus ~1,500 aircraft operators across the EU and EEA,
#' and from 2024 shipping companies. Emissions data from 2008 onwards;
#' each file is published in April and runs to the year before.
#'
#' @section What the totals cover:
#' DG CLIMA's file leaves out installations and aircraft operators that
#' closed before 2013, so sums for 2008 to 2012 are lower than the
#' official totals for those years. Swiss ETS emissions of aircraft
#' operators sit in separate columns of the file and are not returned.
#' A year in which an operator reported nothing, or was excluded from the
#' system, is `NA`.
#'
#' @param country Optional character vector of two-letter registry
#'   codes to filter (e.g. `c("DE", "FR", "PL")`). Greece is `GR` and the
#'   United Kingdom `GB` in the file; `EL` and `UK` are accepted too.
#' @param year Optional integer vector of emissions years, from 2008.
#'   When `NULL`, returns all years in the latest published file.
#' @param file_year Compliance year of the DG CLIMA file to use, which is
#'   the last year of data in it: the 2025 file was published in April
#'   2026 and covers 2008 to 2025. Default is the latest year available
#'   (see [co2_euets_files()]).
#' @param scheme Which part of the file to return. `"ets1"` (default) is
#'   power, industry, and aviation. `"maritime"` is the shipping
#'   companies that joined the EU ETS for 2024. They are kept apart
#'   because they break the series, and because DG CLIMA reports their
#'   emissions in full, before the share that must be covered by
#'   allowances is applied (40% for 2024, 70% for 2025 and all of it from
#'   2026). `"ets2"` is the separate system for buildings, road
#'   transport, and small industry, which DG CLIMA has published in the
#'   same file as one account per member state; none of the files
#'   published as of December 2026 holds any. `"all"` returns every row:
#'   use the `scheme` column to keep the parts apart before summing.
#'   Accounts with an activity code this package does not know get the
#'   scheme `"unknown"`, appear only under `"all"`, and raise a warning.
#' @param refresh Logical. Re-download? Default `FALSE`. The cached copy
#'   is refreshed automatically when it is more than 30 days old.
#'
#' @return A data frame with columns `country`, `installation_id`,
#'   `installation_name`, `activity`, `scheme`, `year`,
#'   `verified_emissions_tco2e`, `allocation_eua`. For aircraft operators
#'   `installation_name` is the operator's name. `allocation_eua` is total
#'   free allocation; [co2_euets_allocations()] splits it into its parts.
#'
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' de <- co2_euets_emissions(country = "DE")
#' options(op)
#' }
co2_euets_emissions <- function(country = NULL, year = NULL,
                                file_year = NULL,
                                scheme = c("ets1", "maritime", "ets2", "all"),
                                refresh = FALSE) {
  scheme <- match.arg(scheme)
  year <- co2_validate_year(year, min_year = 2005L)
  file_year <- .euets_resolve_file_year(file_year)
  path <- .euets_download_xlsx("verified_emissions", file_year, refresh)
  tab <- .euets_read_table(path)
  df <- .euets_long(tab, "VERIFIED_EMISSIONS")
  names(df)[names(df) == "value"] <- "verified_emissions_tco2e"

  # Both blocks come from the same rows of one sheet, so match on the row,
  # not the identifier: the 2023 file repeats one identifier for twelve
  # Cypriot installations.
  alloc <- .euets_long_allocation(tab)
  hit <- match(paste(df$row, df$year), paste(alloc$row, alloc$year))
  df$allocation_eua <- alloc$allocation_eua[hit]
  df <- df[, c("country", "installation_id", "installation_name", "activity",
               "scheme", "year", "verified_emissions_tco2e", "allocation_eua")]
  .euets_filter(df, scheme, country, year, file_year)
}

#' EU ETS free allowance allocations
#'
#' Returns free allowance allocations per installation per year, from
#' 2008. Same source file as [co2_euets_emissions()].
#'
#' `allocation_eua` is the total an installation received free of charge.
#' From 2013 the file splits it into three parts, returned beside the
#' total: allowances for existing installations under Article 10a(1) of
#' the EU ETS Directive, allowances from the new entrants' reserve
#' (Article 10a(7)), and transitional allowances for modernising
#' electricity generation (Article 10c). The European Environment Agency
#' adds up the same three parts for "freely allocated allowances" in its
#' EU ETS data viewer.
#'
#' Two small items in the file are not included: allowances issued to
#' aircraft operators by Iceland (56,034 in 2025) and Swiss ETS
#' allowances.
#'
#' @inheritParams co2_euets_emissions
#' @return A data frame with `country`, `installation_id`,
#'   `installation_name`, `activity`, `scheme`, `year`,
#'   `allocation_eua` (the total), and its parts
#'   `allocation_existing_eua` (Article 10a(1), or an aircraft operator's
#'   free allocation), `allocation_new_entrants_eua`, and
#'   `allocation_art10c_eua`. Before 2013 the file gives one figure, so
#'   the last two are `NA`.
#' @references
#' European Environment Agency. EU Emissions Trading System data viewer.
#' <https://www.eea.europa.eu/en/analysis/maps-and-charts/emissions-trading-viewer-1-dashboards>
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' alloc <- co2_euets_allocations(country = "DE")
#' options(op)
#' }
co2_euets_allocations <- function(country = NULL, year = NULL,
                                  file_year = NULL,
                                  scheme = c("ets1", "maritime", "ets2", "all"),
                                  refresh = FALSE) {
  scheme <- match.arg(scheme)
  year <- co2_validate_year(year, min_year = 2005L)
  file_year <- .euets_resolve_file_year(file_year)
  path <- .euets_download_xlsx("verified_emissions", file_year, refresh)
  df <- .euets_long_allocation(.euets_read_table(path))
  df$row <- NULL
  .euets_filter(df, scheme, country, year, file_year)
}

#' EU ETS compliance status and cumulative surrendered units
#'
#' Returns cumulative total surrendered allowances per installation,
#' compliance code, and account closure date. Per-year surrender events
#' are only in the EUTL transaction log, a ~1.5 GB file this package does
#' not read.
#'
#' The totals run over one trading period, from its first year to the
#' file year: from 2021 in files for 2021 onwards, from 2013 in files for
#' 2015 to 2020, and 2008 to 2012 in the 2012 file, whose surrendered
#' total also counts international credits.
#'
#' Shipping companies are included from 2024 (`scheme` is `"maritime"`).
#' Their emissions are given in full although only part had to be covered
#' by allowances, so the two totals should not be compared for them.
#'
#' @param country Optional two-letter registry codes. `EL` and `UK` are
#'   accepted for `GR` and `GB`.
#' @param file_year Compliance year of the file. Default is the latest
#'   available.
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#'
#' @return A data frame with `country`, `installation_id`,
#'   `installation_name`, `compliance_code`, `compliance_status`,
#'   `total_verified_emissions`, `total_surrendered_allowances`,
#'   `year_of_first_emissions`, `year_of_last_emissions`,
#'   `account_closure`, `compliance_year`, `activity`, and `scheme`.
#'   `compliance_status` puts the code in words: `"compliant"` (A,
#'   surrendered allowances cover verified emissions), `"not compliant"`
#'   (B, they do not), `"emissions not reported"` (C), `"excluded"`, or
#'   `"not calculated"`. `compliance_year` is the latest year the code was
#'   calculated for. For aircraft operators this file gives only a number
#'   in `installation_name`; [co2_euets_emissions()] has the name.
#'
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   comp <- co2_euets_surrendered(country = "FR")
#' })
#' options(op)
#' }
co2_euets_surrendered <- function(country = NULL, file_year = NULL,
                                  refresh = FALSE) {
  file_year <- .euets_resolve_file_year(file_year,
                                        kind = "compliance")
  # Resolve against the same list the year was validated against;
  # reading the hardcoded fallback here rejected years that the live
  # registry scrape had just accepted.
  uuids <- .euets_uuids("compliance")
  uuid <- uuids[[as.character(file_year)]]
  if (is.null(uuid)) {
    cli_abort(c(
      "No compliance file available for year {file_year}.",
      "i" = "Available: {.val {names(uuids)}}"
    ))
  }
  filename <- sprintf("compliance_%d_code_en.xlsx", file_year)
  url <- sprintf("%s/%s_en?filename=%s",
                 .euets_dgclima_base, uuid, filename)
  dest <- file.path(co2_cache_dir(), filename)
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading DG CLIMA compliance file for {file_year}..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }

  # The header sits on row 1 in recent files but below a preamble in
  # older ones (row 11 in the 2015 file). Reading from row 1 there gave
  # every identifier as NA, so any country filter returned no rows. The
  # 2018 and 2019 files call the first column REGISTRY_COD.
  skip <- co2_find_header_row(dest, marker = "^REGISTRY_CODE?$")
  df <- readxl::read_excel(dest, skip = skip, guess_max = 1048576L)
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  activity <- trimws(as.character(co2_pick(df, "MAIN_ACTIVITY_TYPE_CODE")))
  compliance_year <- suppressWarnings(as.integer(
    co2_pick(df, "COMPLIANCE_STATUS_LATEST_YEAR")
  ))
  compliance_year[compliance_year %in% 0L] <- NA
  out <- data.frame(
    country = toupper(as.character(co2_pick(df, c("REGISTRY_CODE", "REGISTRY", "country"), required = TRUE))),
    installation_id = as.character(co2_pick(df, c("INSTALLATION_IDENTIFIER", "INSTALLATION_ID"), required = TRUE)),
    installation_name = as.character(co2_pick(df, c("INSTALLATION_NAME", "NAME"))),
    compliance_code = as.character(co2_pick(df, c("COMPLIANCE_CODE"))),
    compliance_status = .euets_compliance_status(co2_pick(df, c("COMPLIANCE_CODE"))),
    total_verified_emissions = suppressWarnings(as.numeric(
      # The 2012 file misspells this column.
      co2_pick(df, c("TOTAL_VERIFIED_EMISSIONS", "TOTAL_VERIFIED_EMISIONS"))
    )),
    total_surrendered_allowances = suppressWarnings(as.numeric(
      co2_pick(df, c("TOTAL_SURRENDERED_ALLOWANCES", "TOTAL_SURRENDERED_UNITS"))
    )),
    year_of_first_emissions = suppressWarnings(as.integer(
      co2_pick(df, c("YEAR_OF_FIRST_EMISSIONS"))
    )),
    year_of_last_emissions = suppressWarnings(as.integer(
      co2_pick(df, c("YEAR_OF_LAST_EMISSIONS"))
    )),
    account_closure = as.character(co2_pick(df, c("ACCOUNT_CLOSURE"))),
    compliance_year = compliance_year,
    activity = activity,
    stringsAsFactors = FALSE
  )
  # Some files have an empty row under the header.
  out <- out[!is.na(out$installation_id), , drop = FALSE]
  out$scheme <- .euets_scheme(out$activity)
  out <- .euets_filter_country(out, country)
  rownames(out) <- NULL
  out
}

# The compliance code in words, as defined in the notes of the 2018 file
# (Annex XIV of Registry Regulation 389/2013).
#' @noRd
.euets_compliance_status <- function(code) {
  code <- toupper(trimws(as.character(code)))
  out <- rep("not calculated", length(code))
  out[code %in% "A"] <- "compliant"
  out[code %in% "B"] <- "not compliant"
  out[code %in% "C"] <- "emissions not reported"
  out[startsWith(code, "EXCLUDED") & !is.na(code)] <- "excluded"
  out[is.na(code)] <- NA
  out
}

#' EU ETS installation registry (historical 2012 snapshot)
#'
#' Returns the registry of stationary EU ETS installations with
#' operator name, activity type, country, and permit details.
#'
#' **Vintage warning**: the only bulk installation registry DG CLIMA
#' publishes is a Union Registry snapshot dated 28 August 2012 (Phase
#' 2). It predates every installation added since, and permit statuses
#' have not been updated. For current installation-level detail, use
#' the identifier columns returned by [co2_euets_emissions()], which
#' come from the latest annual verified-emissions file.
#'
#' @param country Optional two-letter registry codes.
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame.
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   inst <- co2_euets_installations(country = "PL")
#' })
#' options(op)
#' }
co2_euets_installations <- function(country = NULL, refresh = FALSE) {
  uuid <- .euets_installations_uuid
  filename <- "stationary_installations_union_registry.xls"
  url <- sprintf("%s/%s_en?filename=%s",
                 .euets_dgclima_base, uuid, filename)
  dest <- file.path(co2_cache_dir(), filename)
  if (!co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Downloading EU ETS installation registry..."))
    co2_download(url, dest, refresh = refresh)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  cli_warn(c(
    "!" = "This registry file is a Union Registry snapshot dated 2012-08-28.",
    "i" = "DG CLIMA publishes no newer bulk snapshot; treat as historical."
  ))

  skip <- co2_find_header_row(dest, marker = "MS Registry")
  # As text: a guessed type for a contact column that is not returned
  # raised thousands of warnings.
  df <- readxl::read_excel(dest, skip = skip, col_types = "text")
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  out <- data.frame(
    country = toupper(as.character(co2_pick(df, c("MS Registry", "country", "REGISTRY"), required = TRUE))),
    installation_id = as.character(co2_pick(df, c("Installation ID", "installation_id"), required = TRUE)),
    installation_name = as.character(co2_pick(df, c("Installation Name", "installation_name"))),
    account_holder = as.character(co2_pick(df, c("Account Holder Name", "account_holder"))),
    activity = as.character(co2_pick(df, c("Activity Type", "activity"))),
    permit_id = as.character(co2_pick(df, c("Permit ID", "permit"))),
    permit_status = as.character(co2_pick(df, c("Permit Status"))),
    city = as.character(co2_pick(df, c("Contact City", "city"))),
    postcode = as.character(co2_pick(df, c("Contact PCode", "postcode"))),
    stringsAsFactors = FALSE
  )
  out <- .euets_filter_country(out, country)
  rownames(out) <- NULL
  out
}

#' EU ETS allowance (EUA) auction settlement prices
#'
#' Fetches EU Allowance (EUA) primary-auction settlement prices from
#' the EEX public auction report. Auctions are held several times per
#' week; each year's file accumulates all auctions for that year. EEX
#' publishes these files from 2017. For earlier prices see
#' [co2_icap_prices()].
#'
#' From 2017 to 2024 each year also has 5 to 8 auctions of aviation
#' allowances, a separate product with its own price. They have `contract`
#' `"EAA3"`; keep `"T3PA"` for general allowances only.
#'
#' @param from,to Optional character or Date. Date range. With `to` alone
#'   the range starts in 2017; with neither, only the current year is
#'   returned.
#' @param year Optional integer year, from 2017. If supplied, only the
#'   file for that year is fetched (faster than `from`/`to`).
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame with `date`, `auction_name`, `contract`,
#'   `status`, `price_eur`, `min_bid_eur`, `max_bid_eur`, `volume_t`.
#'   A cancelled auction has a price of `NA`.
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   prices <- co2_euets_price(year = 2025)
#' })
#' options(op)
#' }
co2_euets_price <- function(from = NULL, to = NULL, year = NULL,
                            refresh = FALSE) {
  from <- co2_validate_date(from, "from")
  to   <- co2_validate_date(to, "to")

  current_year <- as.integer(format(Sys.Date(), "%Y"))
  years <- if (is.null(year)) {
    .euets_price_years(from, to, current_year)
  } else {
    co2_validate_year(year, min_year = 2017L)
  }

  results <- lapply(years, function(y) {
    ext <- if (y < 2020L) "xls" else "xlsx"
    filename <- sprintf("emission-spot-primary-market-auction-report-%d-data.%s", y, ext)
    url <- paste0(.euets_eex_base, "/", filename)
    dest <- file.path(co2_cache_dir(), filename)
    # The file accumulates new auctions under the same filename, so cap
    # its cache age unless the copy was fetched after the year ended.
    final <- file.exists(dest) &&
      as.Date(file.mtime(dest)) > as.Date(sprintf("%d-01-15", y + 1L))
    max_age <- if (final) Inf else 1
    if (!co2_cached(dest, refresh, max_age)) {
      cli_inform(c("i" = "Downloading EEX EUA auction report for {y}..."))
    }
    co2_download(url, dest, refresh = refresh, max_age_days = max_age)
    df <- readxl::read_excel(dest, skip = 5L)
    as.data.frame(df, stringsAsFactors = FALSE)
  })
  df <- do.call(rbind, lapply(results, .euets_tidy_price))
  if (!is.null(from)) df <- df[df$date >= as.Date(from), , drop = FALSE]
  if (!is.null(to))   df <- df[df$date <= as.Date(to), , drop = FALSE]
  rownames(df) <- NULL
  df
}

# Which annual EEX files cover the dates asked for.
#' @noRd
.euets_price_years <- function(from, to, current_year) {
  if (is.null(from) && is.null(to)) return(current_year)
  first <- if (is.null(from)) 2017L else as.integer(substr(from, 1L, 4L))
  last <- if (is.null(to)) current_year else as.integer(substr(to, 1L, 4L))
  if (first < 2017L || last < 2017L) {
    cli_abort(c(
      "EEX auction reports start in 2017.",
      "i" = "Use {.fn co2_icap_prices} for earlier EU ETS prices."
    ))
  }
  if (first > last || first > current_year) {
    cli_abort("There are no auctions between {.arg from} and {.arg to}.")
  }
  seq(first, min(last, current_year))
}

#' List the EU ETS data file vintages available
#'
#' Returns a data frame of the DG CLIMA file vintages available. The
#' package scrapes the Union Registry page at runtime so new annual
#' releases appear automatically; when the page is unreachable, the
#' vintages bundled with the package are listed instead.
#'
#' @return A data frame.
#' @family EU ETS
#' @export
#' @examples
#' co2_euets_files()
co2_euets_files <- function() {
  ve <- .euets_uuids("verified_emissions")
  comp <- .euets_uuids("compliance")
  out <- data.frame(
    kind = c(rep("verified_emissions", length(ve)),
             rep("compliance", length(comp))),
    file_year = c(as.integer(names(ve)), as.integer(names(comp))),
    uuid = c(unlist(ve, use.names = FALSE),
             unlist(comp, use.names = FALSE)),
    stringsAsFactors = FALSE
  )
  rownames(out) <- NULL
  out
}

#' @noRd
.euets_resolve_file_year <- function(file_year, kind = "verified_emissions") {
  uuids <- .euets_uuids(kind)
  if (is.null(file_year)) {
    return(max(as.integer(names(uuids))))
  }
  if (!as.character(file_year) %in% names(uuids)) {
    cli_abort(c(
      "No {kind} file available for year {file_year}.",
      "i" = "Available: {.val {names(uuids)}}"
    ))
  }
  as.integer(file_year)
}

#' @noRd
.euets_download_xlsx <- function(kind, file_year, refresh) {
  uuid <- .euets_uuids(kind)[[as.character(file_year)]]
  filename <- if (kind == "verified_emissions") {
    sprintf("verified_emissions_%d_en.xlsx", file_year)
  } else {
    sprintf("compliance_%d_code_en.xlsx", file_year)
  }
  url <- sprintf("%s/%s_en?filename=%s",
                 .euets_dgclima_base, uuid, filename)
  dest <- file.path(co2_cache_dir(), filename)
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading DG CLIMA {kind} file for {file_year}..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  dest
}

# Read the installation table and its identifiers from a DG CLIMA
# verified-emissions workbook.
#' @noRd
.euets_read_table <- function(path) {
  # The sheet name and the depth of the preamble above the header both
  # vary by vintage: the 2021 file names its sheet after the year, the
  # 2022-2024 files put the whole Read Me inside the data sheet with the
  # header around row 21, and the 2025 file moved the Read Me out and
  # left three banner rows. Find both rather than assuming either.
  sheet <- .euets_data_sheet(path)
  skip <- co2_find_header_row(path, marker = "^REGISTRY_CODE$", sheet = sheet)
  df <- readxl::read_excel(path, sheet = sheet, skip = skip)
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  activity <- trimws(as.character(co2_pick(df, c("MAIN_ACTIVITY_TYPE_CODE", "ACTIVITY"))))
  name <- as.character(co2_pick(df, c("INSTALLATION_NAME", "NAME")))
  # For aircraft operators the name column holds a number and the
  # operator is named in the registry identifier.
  operator <- as.character(co2_pick(df, "IDENTIFIER_IN_REG"))
  air <- activity %in% "10" & !is.na(operator)
  name[air] <- operator[air]
  list(
    data = df,
    id = data.frame(
      row = seq_len(nrow(df)),
      country = toupper(as.character(co2_pick(df, c("REGISTRY_CODE", "country"), required = TRUE))),
      installation_id = as.character(co2_pick(df, c("INSTALLATION_IDENTIFIER", "INSTALLATION_ID"), required = TRUE)),
      installation_name = name,
      activity = activity,
      scheme = .euets_scheme(activity),
      stringsAsFactors = FALSE
    )
  )
}

# Activity codes from the "activity codes" sheet of DG CLIMA's files:
# 1 to 9 and 20 to 47 are industry and power, 10 aviation, 50 maritime, 99
# opted-in activities. 60 marked the ETS2 national accounts in the first
# issue of the 2024 file. A code outside this list is a part of the system
# the package has not seen, so it is kept out of every total and reported.
#' @noRd
.euets_scheme <- function(activity) {
  out <- rep("unknown", length(activity))
  out[activity %in% c(1:10, 20:47, 99)] <- "ets1"
  out[activity %in% "50"] <- "maritime"
  out[activity %in% "60"] <- "ets2"
  if (any(out == "unknown")) {
    codes <- sort(unique(activity[out == "unknown"]), na.last = TRUE)
    n <- sum(out == "unknown")
    cli_warn(c(
      "!" = "{n} account{?s} in the DG CLIMA file {?has/have} an activity code this version of carbondata does not know: {.val {codes}}.",
      "i" = "They are marked {.val unknown} and returned only with {.code scheme = \"all\"}."
    ))
  }
  out
}

# Year columns of a DG CLIMA table as one long data frame. The files use
# "n/a" for a blank (-1 up to the 2024 file) and "Excluded" for a year
# outside the system.
#' @noRd
.euets_long <- function(tab, measure) {
  # The underscore is optional because recent files call one column
  # ALLOCATION2008.
  pattern <- paste0("^", measure, "_?(\\d{4})$")
  cols <- grep(pattern, names(tab$data), value = TRUE)
  if (length(cols) == 0L) {
    cli_abort(c(
      "No {.val {measure}} columns found in DG CLIMA file.",
      "i" = "Columns present: {.val {utils::head(names(tab$data), 12)}}"
    ))
  }
  do.call(rbind, lapply(cols, function(col) {
    out <- tab$id
    out$year <- as.integer(sub(pattern, "\\1", col))
    out$value <- .euets_number(tab$data[[col]])
    out
  }))
}

#' @noRd
.euets_number <- function(x) {
  x <- suppressWarnings(as.numeric(x))
  x[x %in% -1] <- NA
  x
}

# Free allocation: the total and its three parts. Files published up to
# 2016 spell the columns ALLOCATED_ rather than ALLOCATION_.
#' @noRd
.euets_long_allocation <- function(tab) {
  prefix <- if (any(grepl("^ALLOCATED_", names(tab$data)))) "ALLOCATED" else "ALLOCATION"
  df <- .euets_long(tab, prefix)
  names(df)[names(df) == "value"] <- "allocation_existing_eua"
  part <- function(which) {
    unlist(lapply(unique(df$year), function(y) {
      col <- tab$data[[paste0(prefix, "_", which, "_", y)]]
      if (is.null(col)) rep(NA_real_, nrow(tab$data)) else .euets_number(col)
    }), use.names = FALSE)
  }
  df$allocation_new_entrants_eua <- part("RESERVE")
  df$allocation_art10c_eua <- part("TRANSITIONAL")
  parts <- c("allocation_existing_eua", "allocation_new_entrants_eua",
             "allocation_art10c_eua")
  total <- rowSums(df[parts], na.rm = TRUE)
  total[rowSums(!is.na(df[parts])) == 0L] <- NA
  df$allocation_eua <- total
  df[, c("row", "country", "installation_id", "installation_name", "activity",
         "scheme", "year", "allocation_eua", parts)]
}

# Locate the sheet holding the installation table. It is called "data"
# in most vintages but "verified_emissions_YYYY" in the 2021 file.
#' @noRd
.euets_data_sheet <- function(path) {
  sheets <- readxl::excel_sheets(path)
  if ("data" %in% sheets) return("data")
  hit <- grep("^verified_emissions", sheets, ignore.case = TRUE, value = TRUE)
  if (length(hit) > 0L) return(hit[1L])
  sheets[1L]
}

# The parts of a DG CLIMA file are separate systems or accounting bases,
# so filter to the requested one.
#' @noRd
.euets_filter_scheme <- function(df, scheme) {
  if (scheme == "all") return(df)
  df[df$scheme == scheme, , drop = FALSE]
}

# Apply the scheme, country, and year filters, warning about anything
# asked for that the file does not hold.
#' @noRd
.euets_filter <- function(df, scheme, country, year, file_year) {
  df <- .euets_filter_scheme(df, scheme)
  if (nrow(df) == 0L) {
    cli_warn(c("!" = "The {file_year} DG CLIMA file holds no {.val {scheme}} accounts."))
    return(df)
  }
  df <- .euets_filter_country(df, country)
  if (!is.null(year) && nrow(df) > 0L) {
    have <- range(df$year)
    absent <- setdiff(year, df$year)
    if (length(absent) > 0L) {
      cli_warn(c("!" = "No data for {absent}: the {file_year} DG CLIMA file covers {have[1L]} to {have[2L]}."))
    }
    df <- df[df$year %in% year, , drop = FALSE]
  }
  df <- df[order(df$country, df$installation_id, df$year), , drop = FALSE]
  rownames(df) <- NULL
  df
}

#' @noRd
.euets_filter_country <- function(df, country) {
  if (is.null(country)) return(df)
  code <- toupper(trimws(country))
  # Eurostat and Commission codes for registries filed under ISO codes.
  code[code == "EL"] <- "GR"
  code[code == "UK"] <- "GB"
  absent <- !code %in% df$country
  if (any(absent)) {
    cli_warn(c(
      "!" = "No rows for country {.val {country[absent]}}.",
      "i" = "Registry codes in the file: {.val {sort(unique(df$country))}}."
    ))
  }
  df[df$country %in% code, , drop = FALSE]
}

#' @noRd
.euets_tidy_price <- function(df) {
  data.frame(
    date = suppressWarnings(as.Date(co2_pick(df, c("Date", "^date$")))),
    auction_name = as.character(co2_pick(df, c("Auction Name", "auction"))),
    contract = as.character(co2_pick(df, c("Contract", "contract"))),
    status = as.character(co2_pick(df, c("Status", "status"))),
    price_eur = suppressWarnings(as.numeric(co2_pick(df, c("Auction Price", "Mean", "price")))),
    min_bid_eur = suppressWarnings(as.numeric(co2_pick(df, c("Minimum Bid", "Minimum")))),
    max_bid_eur = suppressWarnings(as.numeric(co2_pick(df, c("Maximum Bid", "Maximum")))),
    volume_t = suppressWarnings(as.numeric(co2_pick(df, c("Auction Volume", "Volume")))),
    stringsAsFactors = FALSE
  )
}
