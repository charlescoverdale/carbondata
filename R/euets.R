# EU ETS data from DG CLIMA Union Registry (bulk XLSX) and EEX
# (public auction XLSX reports).
#
# DG CLIMA publishes three families of files per compliance year:
#   - verified_emissions_YYYY_en.xlsx  (emissions + allocations)
#   - compliance_YYYY_code_en.xlsx     (cumulative surrendered totals)
#   - policy_ets_registry_operators_ets_en.xlsx  (list of operators, April
#     2024; stationary_installations_union_registry.xls is the 2012 one)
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
.euets_registry_page <- "https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en"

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

# Lists of operators, by the date of the snapshot.
.euets_operator_lists <- list(
  "2024" = list(uuid = "ab2c1214-decb-40bc-bb0d-d37f080bdebd",
                file = "policy_ets_registry_operators_ets_en.xlsx"),
  "2012" = list(uuid = "9662827d-33a4-48ac-bf3f-d0b3712cd3f8",
                file = "stationary_installations_union_registry.xls")
)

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
#' Union Registry bulk download. About 8,500 stationary installations and
#' 360 aircraft operators in the EU, Iceland, Liechtenstein, and Norway
#' reported emissions for 2024; the file lists 13,490 and 1,516, those that
#' have closed included. Shipping companies are covered from 2024. Emissions
#' data from 2008 onwards; each file is published in April and runs to the
#' year before.
#'
#' @section The latest year is incomplete:
#' DG CLIMA extracts the file on about 1 April, before every operator has
#' reported. In the 2025 file about 1,100 accounts, with 90 million tonnes
#' between them in 2024, have no figure for 2025. Later files raised the
#' last year's total by 4% to 12% (2015 to 2024 files). So do not compare the
#' last year with the one before: use the accounts that reported in both, or
#' stop a year earlier. The function warns, with the number of accounts, when
#' the last year of the file is in the result.
#'
#' @section What the totals cover:
#' The United Kingdom left after 2020: its installations (`GB`) have no
#' figures from 2021. Power stations in Northern Ireland stay in the EU ETS
#' and have the code `XI` in every year, so `country = "UK"` leaves them out.
#' Leave out `GB` to compare years on either side of 2021. The scope of the
#' system also grew in 2013, and DG CLIMA advises against comparing later
#' years with 2012 and before.
#'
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
#' try({
#'   de <- co2_euets_emissions(country = "DE")
#' })
#' options(op)
#' }
co2_euets_emissions <- function(country = NULL, year = NULL,
                                file_year = NULL,
                                scheme = c("ets1", "maritime", "ets2", "all"),
                                refresh = FALSE) {
  scheme <- match.arg(scheme)
  co2_check_flag(refresh)
  year <- co2_validate_year(year, min_year = 2008L)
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
  out <- .euets_filter(df, scheme, country, year, file_year)
  .euets_warn_incomplete(df, out)
  out[, c("country", "installation_id", "installation_name", "activity",
          "scheme", "year", "verified_emissions_tco2e", "allocation_eua")]
}

# Say how many of the accounts in a result have emissions for the year before
# the file's last one but none for the last, and how much they emitted.
#' @noRd
.euets_warn_incomplete <- function(all, out) {
  last <- max(all$year)
  before <- last - 1L
  out <- out[out$year == last, , drop = FALSE]
  earlier <- all[all$year == before, , drop = FALSE]
  was <- earlier$verified_emissions_tco2e[match(out$row, earlier$row)]
  gone <- is.na(out$verified_emissions_tco2e) & (was > 0) %in% TRUE
  n <- sum(gone)
  if (n == 0L) return(invisible())
  tonnes <- format(round(sum(was[gone]) / 1e6, 1), nsmall = 1)
  share <- format(round(100 * sum(was[gone]) / sum(was, na.rm = TRUE), 1), nsmall = 1)
  cli_warn(c(
    "!" = "{last} is incomplete: {n} account{?s} with emissions in {before} {cli::qty(n)}{?has/have} no figure for {last}.",
    "i" = "In {before} they emitted {tonnes} million tonnes, {share}% of the total for the accounts returned.",
    "i" = "DG CLIMA extracts the file before every operator has reported, so do not compare {last} with {before}."
  ))
  invisible()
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
#' electricity generation (Article 10c). These are the definitions in the
#' file's own notes.
#'
#' Three small items in the file are not included: allowances issued to
#' aircraft operators by Iceland (56,034 in 2025), Swiss ETS allowances, and
#' the 2025 file's column for support for sustainable aviation fuel, which
#' records none.
#'
#' Later files revise the last year a little: 2024 went from 525.2 to 513.2
#' million allowances between the 2024 and the 2025 file.
#'
#' @inheritParams co2_euets_emissions
#' @return A data frame with `country`, `installation_id`,
#'   `installation_name`, `activity`, `scheme`, `year`,
#'   `allocation_eua` (the total), and its parts
#'   `allocation_existing_eua` (Article 10a(1), or an aircraft operator's
#'   free allocation), `allocation_new_entrants_eua`, and
#'   `allocation_art10c_eua`. Before 2013 the file gives one figure, so
#'   the last two are `NA`.
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   alloc <- co2_euets_allocations(country = "DE")
#' })
#' options(op)
#' }
co2_euets_allocations <- function(country = NULL, year = NULL,
                                  file_year = NULL,
                                  scheme = c("ets1", "maritime", "ets2", "all"),
                                  refresh = FALSE) {
  scheme <- match.arg(scheme)
  co2_check_flag(refresh)
  year <- co2_validate_year(year, min_year = 2008L)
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
#' are only in the registry's list of transactions, which this package does
#' not read.
#'
#' The totals run over one trading period, from its first year to the
#' file year: from 2021 in files for 2021 onwards, from 2013 in files for
#' 2015 to 2020, and 2008 to 2012 in the 2012 file, whose surrendered
#' total also counts international credits.
#'
#' Shipping companies are included from 2024 (`scheme` is `"maritime"`).
#' Their emissions are given in full although only part had to be covered
#' by allowances, so the two totals should not be compared for them. For
#' aircraft operators the surrendered total also covers flights under the
#' linked Swiss ETS, whose emissions are not in `total_verified_emissions`,
#' so it can be higher without any over-surrender.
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
  co2_check_flag(refresh)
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

#' EU ETS list of operators
#'
#' Returns the Union Registry's list of operators, with the account holder,
#' activity, permit, and address of each. The latest list DG CLIMA publishes
#' is dated April 2024 and holds 15,107 installations and shipping companies
#' and 1,287 aircraft operators, those whose permits have been revoked
#' included. Operators added since are missing: the identifiers returned by
#' [co2_euets_emissions()] come from the latest annual file.
#'
#' @param country Optional two-letter registry codes. `EL` and `UK` are
#'   accepted for `GR` and `GB`.
#' @param snapshot `"2024"` (default) for the list of April 2024, or
#'   `"2012"` for the one of 28 August 2012. The older list has stationary
#'   installations only, but includes the United Kingdom, which the 2024 list
#'   does not (Northern Ireland's power stations are there under `XI`).
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame with `country`, `installation_id`,
#'   `installation_name`, `account_holder`, `activity`, `permit_id`,
#'   `permit_status` (`"ACTIVE"` or `"REVOKED"`), `city`, `postcode`,
#'   `company_number`, `lei` (Legal Entity Identifier), and
#'   `permit_revoked`, the date a permit was revoked. The last two are `NA`
#'   in the 2012 list. The two lists word `activity` differently.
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
co2_euets_installations <- function(country = NULL,
                                    snapshot = c("2024", "2012"),
                                    refresh = FALSE) {
  snapshot <- match.arg(as.character(snapshot), c("2024", "2012"))
  co2_check_flag(refresh)
  source <- .euets_operator_lists[[snapshot]]
  url <- sprintf("%s/%s_en?filename=%s",
                 .euets_dgclima_base, source$uuid, source$file)
  dest <- file.path(co2_cache_dir(), source$file)
  if (!co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Downloading the EU ETS list of operators..."))
    co2_download(url, dest, refresh = refresh)
  } else {
    cli_inform(c("i" = "Loading {.file {source$file}} from cache."))
  }
  out <- .euets_filter_country(.euets_read_operators(dest), country)
  rownames(out) <- NULL
  out
}

#' @noRd
.euets_read_operators <- function(path) {
  skip <- co2_find_header_row(path, marker = "MS Registry")
  # As text: a guessed type for a contact column that is not returned
  # raised thousands of warnings.
  df <- suppressMessages(readxl::read_excel(path, skip = skip, col_types = "text"))
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  # The 2024 list has the headings of its two permit columns the wrong way
  # round: the status sits under "Permit Expiry/Revocation Date". Tell them
  # apart by what they hold.
  permit <- df[grepl("permit", names(df), ignore.case = TRUE)]
  is_status <- vapply(permit, function(x) {
    x <- x[!is.na(x)]
    length(x) > 0L && all(grepl("^[A-Za-z_ ]+$", x))
  }, logical(1L))
  is_date <- vapply(permit, function(x) {
    x <- x[!is.na(x)]
    length(x) > 0L && all(grepl("^\\d{2}/\\d{2}/\\d{2}$", x))
  }, logical(1L))
  none <- rep(NA_character_, nrow(df))
  name <- as.character(co2_pick(df, "Installation Name"))
  holder <- as.character(co2_pick(df, "Account Holder Name"))
  activity <- as.character(co2_pick(df, "Activity Type"))
  # An aircraft operator has a number for an installation name.
  aircraft <- grepl("^aircraft operator", activity, ignore.case = TRUE)
  name[aircraft] <- holder[aircraft]
  data.frame(
    country = toupper(as.character(co2_pick(df, "MS Registry", required = TRUE))),
    installation_id = as.character(co2_pick(df, "Installation ID", required = TRUE)),
    installation_name = name,
    account_holder = holder,
    activity = activity,
    permit_id = as.character(co2_pick(df, "Permit ID")),
    permit_status = if (any(is_status)) permit[[which(is_status)[1L]]] else none,
    city = as.character(co2_pick(df, "Contact City")),
    postcode = as.character(co2_pick(df, "Contact PCode")),
    company_number = as.character(co2_pick(df, "Company Registration")),
    lei = as.character(co2_pick(df, "^LEI$")),
    permit_revoked = as.Date(
      if (any(is_date)) permit[[which(is_date)[1L]]] else none, "%d/%m/%y"
    ),
    stringsAsFactors = FALSE
  )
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
#'   returned. The first auction of a year is held between 7 and 29 January.
#'   Until then the call returns the year before, with a message.
#' @param year Optional integer year, from 2017. If supplied, only the
#'   file for that year is fetched (faster than `from`/`to`).
#' @param refresh Re-download? Default `FALSE`.
#' @return A data frame, oldest auction first, with `date`,
#'   `auction_name`, `contract`, `status`, `price_eur`, `min_bid_eur`,
#'   `max_bid_eur`, `volume_t`. A cancelled auction has a price of `NA` but
#'   keeps the volume offered: leave it out before adding up volumes.
#'   `status` is `NA` before 2020, when EEX did not publish it.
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
  co2_check_flag(refresh)
  if (!is.null(from) && !is.null(to) && from > to) {
    cli_abort("{.arg from} ({from}) is after {.arg to} ({to}).")
  }

  current_year <- co2_this_year()
  default <- is.null(from) && is.null(to) && is.null(year)
  years <- if (is.null(year)) {
    .euets_price_years(from, to, current_year)
  } else {
    unique(co2_validate_year(year, min_year = 2017L))
  }

  results <- lapply(years, .euets_price_file, refresh = refresh)
  if (default && nrow(results[[1L]]) == 0L) {
    cli_inform(c("i" = "Returning {current_year - 1L} instead."))
    results <- list(.euets_price_file(current_year - 1L, refresh))
  }
  df <- do.call(rbind, results)
  if (!is.null(from)) df <- df[df$date >= as.Date(from), , drop = FALSE]
  if (!is.null(to))   df <- df[df$date <= as.Date(to), , drop = FALSE]
  # Each file runs newest first.
  df <- df[order(df$date), , drop = FALSE]
  rownames(df) <- NULL
  df
}

# One year's auctions. No rows, and a message, when the year is too young for
# EEX to have published its file.
#' @noRd
.euets_price_file <- function(year, refresh = FALSE) {
  ext <- if (year < 2020L) "xls" else "xlsx"
  filename <- sprintf("emission-spot-primary-market-auction-report-%d-data.%s", year, ext)
  url <- paste0(.euets_eex_base, "/", filename)
  dest <- file.path(co2_cache_dir(), filename)
  # The file accumulates new auctions under the same filename, so cap
  # its cache age unless the copy was fetched after the year ended.
  final <- file.exists(dest) &&
    as.Date(file.mtime(dest)) > as.Date(sprintf("%d-01-15", year + 1L))
  max_age <- if (final) Inf else 1
  if (!co2_cached(dest, refresh, max_age)) {
    cli_inform(c("i" = "Downloading EEX EUA auction report for {year}..."))
  }
  # The first auction of a year has been as late as 29 January. A missing file
  # after February means that it has moved, which is an error.
  young <- year == co2_this_year() &&
    co2_today() < as.Date(sprintf("%d-03-01", year))
  found <- tryCatch({
    co2_download(url, dest, refresh = refresh, max_age_days = max_age)
    TRUE
  }, co2_http_404 = function(e) if (young) FALSE else stop(e))
  out <- if (found) {
    .euets_tidy_price(as.data.frame(readxl::read_excel(dest, skip = 5L),
                                    stringsAsFactors = FALSE))
  } else {
    .euets_tidy_price(data.frame())
  }
  if (nrow(out) == 0L && young) {
    cli_inform(c("i" = "EEX has published no auctions for {year} yet."))
  }
  out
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
  if (length(file_year) != 1L || is.na(file_year)) {
    cli_abort("{.arg file_year} must be a single year.")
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
