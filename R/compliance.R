# Compliance carbon markets: UK ETS, RGGI, California.

#' UK ETS verified emissions and surrenders
#'
#' Fetches the UK Emissions Trading Registry's compliance report (section 5
#' of its public reports): verified emissions and surrender status per
#' account and scheme year from 2021, published after the 30 April
#' reconciliation deadline.
#'
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with one row per account-year: the account's
#'   details as published, `year`, `Recorded emissions` (numeric, tonnes
#'   of CO2e), `Emissions note` (`"EXCLUDED"` or `"N/A"` where the report
#'   has that in place of a figure), and `Static surrender status`: `A`
#'   (allowances surrendered cover verified emissions), `B` (they do not),
#'   `C` (emissions were not reported), `EXCLUDED`, or `NOT_APPLICABLE`.
#'   A year for which the report has columns but no emissions yet is left
#'   out.
#'   `Cumulative emissions` and `Cumulative surrenders` are totals for the
#'   account over all years, so they repeat on each of its rows and should
#'   not be summed.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   uk <- co2_ukets()
#' })
#' options(op)
#' }
co2_ukets <- function(refresh = FALSE) {
  co2_check_flag(refresh)
  # The registry moved this report from section 4 to section 5 during
  # 2026 and renamed it (" and " became " & ", scheme year appended),
  # so try both sections and match the filename loosely.
  index_urls <- c(
    "https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports/section5/section5.html",
    "https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports/section4/section4.html"
  )
  cli_inform(c("i" = "Resolving UK ETS compliance report URL..."))
  pattern <- "Compliance_Report_Emissions_(and|&|%26)_Surrenders[^/]*\\.xlsx$"
  hits <- character(0L)
  failures <- list()
  for (index_url in index_urls) {
    hits <- tryCatch(co2_scrape_links(index_url, pattern), error = function(e) {
      failures[[length(failures) + 1L]] <<- e
      character(0L)
    })
    if (length(hits) > 0L) break
  }
  # Only say the report is missing if a page could be read.
  if (length(hits) == 0L && length(failures) == length(index_urls)) {
    dest <- co2_cached_instead(
      "Compliance_Report_Emissions_.*Surrenders.*\\.xlsx$", failures[[1L]], refresh
    )
    return(co2_read_ukets(dest))
  }
  if (length(hits) == 0L) {
    cli_abort(c(
      "No UK ETS compliance report found on {.url {index_urls}}.",
      "i" = "The UK Emissions Trading Registry may have restructured its reports page.",
      "i" = "Please report at https://github.com/charlescoverdale/carbondata/issues."
    ))
  }
  # Prefer the most recent scheme year when several are listed.
  url <- co2_latest_release(hits)
  filename <- co2_safe_filename(basename(url))
  dest <- file.path(co2_cache_dir(), filename)
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading {.file {filename}}..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  co2_read_ukets(dest)
}

# Sheet 1 is an empty "Information" cover sheet; the table lives in the "Data"
# sheet.
co2_read_ukets <- function(path) {
  sheets <- readxl::excel_sheets(path)
  sheet <- if ("Data" %in% sheets) "Data" else sheets[length(sheets)]
  df <- readxl::read_excel(path, sheet = sheet, guess_max = 1048576L)
  co2_ukets_long(co2_clean_names(as.data.frame(df, stringsAsFactors = FALSE)))
}

# The report has one row per account and one column per year for emissions
# and for surrender status; return one row per account-year.
co2_ukets_long <- function(df) {
  em <- grep("^Recorded emissions 20[0-9]{2}$", names(df), value = TRUE)
  st <- grep("^Static surrender status 20[0-9]{2}$", names(df), value = TRUE)
  if (length(em) == 0L) {
    cli_abort(c(
      "No yearly emissions columns found in the UK ETS compliance report.",
      "i" = "Columns present: {.val {utils::head(names(df), 20)}}."
    ))
  }
  years <- sort(as.integer(sub(".* ", "", em)))
  # The report has columns for the current scheme year before anyone reports.
  reported <- vapply(years, function(y) {
    any(!is.na(suppressWarnings(as.numeric(df[[paste("Recorded emissions", y)]]))))
  }, logical(1L))
  years <- years[reported]
  id <- df[setdiff(names(df), c(em, st))]
  out <- do.call(rbind, lapply(years, function(y) {
    raw <- trimws(as.character(df[[paste("Recorded emissions", y)]]))
    value <- suppressWarnings(as.numeric(raw))
    status <- df[[paste("Static surrender status", y)]] %||% NA
    data.frame(id, year = y, `Recorded emissions` = value,
               `Emissions note` = ifelse(is.na(value), raw, NA_character_),
               `Static surrender status` = as.character(status),
               check.names = FALSE, stringsAsFactors = FALSE)
  }))
  # Keep each account's years together, in the order the report lists them.
  out <- out[order(rep(seq_len(nrow(df)), length(years)), out$year), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' UK ETS free allocations
#'
#' Fetches the UK ETS free-allocation tables published by DESNZ on GOV.UK.
#'
#' For installations there are two: one for 2021 to 2026, and one for 2027
#' (added on 22 December 2026). They are joined by installation, with the
#' names from the newer table, so some installations have figures from only
#' one of them. DESNZ marks with an asterisk after the name an installation
#' where part of the site closed in 2025 and the 2027 figure does not
#' allow for it yet. Allocations for 2028 to 2030 have not been published.
#'
#' For aviation the table covers 2021 to 2025.
#'
#' @param sector Character. `"installations"` (default) for stationary
#'   installations, `"aviation"` for aviation allocations.
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with one row per installation or operator, its
#'   details as published, and columns by year, in allowances (tonnes of
#'   CO2e). For installations each year has `(A) Allocation (Standard)`,
#'   `(B) Allocation (NER)` from the new entrants' reserve, and
#'   `(C) Allocation (Total)`. Where DESNZ gives a total but not its
#'   parts, the parts are `NA`: that is so for 23 installations in 2026,
#'   whose totals are provisional.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   alloc <- co2_ukets_allocations()
#' })
#' options(op)
#' }
co2_ukets_allocations <- function(sector = c("installations", "aviation"),
                                  refresh = FALSE) {
  sector <- match.arg(sector)
  co2_check_flag(refresh)
  page <- switch(sector,
    installations = "https://www.gov.uk/government/publications/uk-ets-allocation-table-for-operators-of-installations",
    aviation      = "https://www.gov.uk/government/publications/uk-ets-aviation-allocation-table"
  )
  cli_inform(c("i" = "Resolving UK ETS {sector} allocation URL..."))
  # File names vary: "uk-ets-allocation-table-october-2026.xlsx",
  # "uk-ets-allocation-table-2026.xlsx", "UK_ETS_Allocation_Table_for_2027.xlsx".
  pattern <- if (sector == "installations") {
    "uk[-_]ets[-_]allocation[-_]table[^/]*\\.(xlsx|csv|ods)$"
  } else {
    "uk[-_]ets[-_]aviation[-_]allocation[-_]table[^/]*\\.(xlsx|csv|ods)$"
  }
  # GOV.UK also links a "csv-preview" web page for each CSV; the files
  # themselves are on the assets host.
  hits <- tryCatch(
    grep("^https://assets\\.publishing\\.service\\.gov\\.uk/",
         co2_scrape_links(page, paste0("(?i)", pattern)), value = TRUE),
    error = function(e) e
  )
  if (inherits(hits, "error")) {
    paths <- co2_cached_instead(pattern, hits, refresh, all = TRUE)
  } else if (length(hits) == 0L) {
    cli_abort(c(
      "No UK ETS {sector} allocation file found on {.url {page}}.",
      "i" = "DESNZ may have renamed the published file.",
      "i" = "Please report at https://github.com/charlescoverdale/carbondata/issues."
    ))
  } else {
    paths <- vapply(co2_by_release(unique(hits)), function(url) {
      filename <- co2_safe_filename(basename(url))
      dest <- file.path(co2_cache_dir(), filename)
      if (!co2_cached(dest, refresh, .co2_max_age)) {
        cli_inform(c("i" = "Downloading {.file {filename}}..."))
        co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
      } else {
        cli_inform(c("i" = "Loading {.file {filename}} from cache."))
      }
      dest
    }, character(1L), USE.NAMES = FALSE)
  }
  co2_join_allocations(lapply(paths, co2_read_allocations))
}

co2_read_allocations <- function(path) {
  df <- if (tolower(tools::file_ext(path)) == "csv") {
    utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE,
                    na.strings = "")
  } else {
    as.data.frame(readxl::read_excel(path, guess_max = 1048576L),
                  stringsAsFactors = FALSE)
  }
  co2_clean_names(df)
}

# Join allocation tables that cover different years, given newest first. A year
# in more than one comes from the newest, and so do an installation's details.
co2_join_allocations <- function(tables) {
  if (length(tables) == 1L) return(tables[[1L]])
  id <- "Installation ID"
  if (!all(vapply(tables, function(x) id %in% names(x), logical(1L)))) {
    id <- "Operator ID"
  }
  is_year <- function(x) grepl("20[0-9]{2}$", names(x))
  out <- tables[[1L]]
  for (x in tables[-1L]) {
    years <- setdiff(names(x)[is_year(x)], names(out))
    if (length(years) == 0L) next
    if (is.null(x[[id]]) || is.null(out[[id]]) || anyDuplicated(x[[id]]) ||
        anyDuplicated(out[[id]])) {
      cli_abort(c(
        "The UK ETS allocation tables could not be joined by installation.",
        "i" = "Please report at https://github.com/charlescoverdale/carbondata/issues."
      ))
    }
    new <- which(!x[[id]] %in% out[[id]])
    added <- out[rep(NA_integer_, length(new)), , drop = FALSE]
    details <- intersect(names(out)[!is_year(out)], names(x))
    added[details] <- x[new, details]
    out <- rbind(out, added)
    out[years] <- x[match(out[[id]], x[[id]]), years]
  }
  # Details first, then the years in order.
  year <- rep(0L, length(out))
  year[is_year(out)] <- as.integer(sub(".*(20[0-9]{2})$", "\\1", names(out)[is_year(out)]))
  out <- out[order(year)]
  out <- out[order(out[[id]]), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' RGGI allowance distribution by state and year
#'
#' Fetches the Regional Greenhouse Gas Initiative (RGGI) annual CO2
#' allowance distribution table from the public RGGI website. Covers the
#' states taking part in each year from 2009: between 9 and 11, and 11 in
#' 2026.
#'
#' **Units.** An RGGI allowance is for one short ton of CO2, which is 0.907
#' metric tonnes.
#'
#' **Prices.** Clearing prices are not returned here. RGGI lists them, per
#' short ton, at
#' <https://www.rggi.org/auctions/auction-results/prices-volumes>.
#' [co2_icap_prices()] with `jurisdiction = "RGGI"` gives them per metric
#' tonne, which is 10.2% more: divide by 1.1023 before multiplying by
#' allowances.
#'
#' @param year Integer year (2009-present). Default is the current year,
#'   or the year before, with a message, while RGGI has not published the
#'   current one.
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with one row per participating state plus a
#'   `"Total"` row: `state` and one numeric column per measure in RGGI's
#'   table (allowance budget, sold at auction, cost containment reserve,
#'   and so on; the set varies a little by year). Cells RGGI marks `N/A`
#'   are `NA`.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   a <- co2_rggi_allowances(year = 2026)
#' })
#' options(op)
#' }
co2_rggi_allowances <- function(year = NULL, refresh = FALSE) {
  co2_check_flag(refresh)
  default <- is.null(year)
  year <- co2_validate_year(year %||% co2_this_year(), min_year = 2009L)
  if (length(year) != 1L) {
    cli_abort("{.arg year} must be a single integer for RGGI allowances.")
  }

  filename <- sprintf("%d_Allowance-Distribution.xlsx", year)
  url <- sprintf("https://www.rggi.org/sites/default/files/Uploads/Allowance-Tracking/%s",
                 filename)
  dest <- file.path(co2_cache_dir(), paste0("rggi_", filename))
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading RGGI allowance distribution for {year}..."))
    found <- tryCatch({
      co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
      TRUE
    }, co2_http_404 = function(e) if (year == co2_this_year()) FALSE else stop(e))
    if (!found && !default) {
      cli_abort("RGGI has not published its allowance table for {year}.")
    }
    if (!found) {
      cli_inform(c("i" = "RGGI has not published its table for {year}, so returning {year - 1L}."))
      return(co2_rggi_allowances(year - 1L, refresh = refresh))
    }
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  co2_parse_rggi_allowances(dest, year)
}

# The RGGI workbook opens with a title block (title, date, a note and a
# sub-title), so the header is the row whose first cell is "State", not
# row 1. States follow, then a "Total" row (with a footnote digit in older
# years, e.g. "Total3"), then notes and a legend.
co2_parse_rggi_allowances <- function(path, year) {
  raw <- readxl::read_excel(path, col_names = FALSE, col_types = "text",
                            .name_repair = "minimal")
  first <- trimws(as.character(raw[[1]]))
  hdr <- which(first == "State")[1]
  if (is.na(hdr)) {
    cli_abort(c(
      "Could not find the header row of the RGGI allowance table for {year}.",
      "i" = "RGGI may have changed the workbook layout."
    ))
  }
  header <- as.character(unlist(raw[hdr, ], use.names = FALSE))
  rows <- seq.int(hdr + 1L, nrow(raw))
  label <- first[rows]
  total <- grep("^Total[0-9]*$", label)[1]
  if (!is.na(total)) {
    rows <- rows[seq_len(total)]
    label <- label[seq_len(total)]
  }
  keep <- !is.na(label) & nzchar(label)
  rows <- rows[keep]
  # Footnote markers are digits glued to the last word ("Delaware1",
  # "Retired4,5", "(ERAs)6"); a digit after a lowercase letter or a bracket
  # is never part of a name here, while "CO2" (after a capital) is left
  # alone.
  strip_note <- function(x) sub("(?<=[a-z)])[0-9](,[0-9])*$", "", x, perl = TRUE)
  label <- strip_note(sub("^Total[0-9]*$", "Total", label[keep]))

  cols <- which(!is.na(header) & nzchar(header))
  cols <- cols[cols > 1L]
  values <- lapply(cols, function(j) {
    v <- trimws(as.character(raw[[j]][rows]))
    v[toupper(v) %in% c("N/A", "NA", "")] <- NA
    suppressWarnings(as.numeric(gsub(",", "", v, fixed = TRUE)))
  })
  names(values) <- strip_note(trimws(header[cols]))
  df <- data.frame(state = label, values, check.names = FALSE,
                   stringsAsFactors = FALSE)
  co2_clean_names(df)
}

#' RGGI state proceeds by auction
#'
#' Fetches allowances sold and proceeds for one RGGI state at each
#' auction since 2008, from the per-state XLSX files on rggi.org. Allowances
#' are for one short ton (0.907 metric tonnes) of CO2. The
#' columns are the same for every state, so states can be combined with
#' `rbind()`.
#'
#' @param state Two-letter state code (one of: CT, DE, MA, MD, ME, NH,
#'   NJ, NY, RI, VA, VT).
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with one row per auction: `auction`, numeric
#'   columns for allowances sold and proceeds (USD) by control period,
#'   `Total Allowances Sold`, `Total Auction Proceeds`, and `state`. The
#'   figures are for that auction alone, not cumulative. A cell is `NA`
#'   where the state sold nothing for that control period. Virginia and
#'   New Jersey have a row such as `"Auctions 63-72"` for a run of
#'   auctions they took no part in.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   ny <- co2_rggi_state_proceeds("NY")
#' })
#' options(op)
#' }
co2_rggi_state_proceeds <- function(state, refresh = FALSE) {
  valid_states <- c("CT", "DE", "MA", "MD", "ME", "NH",
                    "NJ", "NY", "RI", "VA", "VT")
  co2_check_flag(refresh)
  if (!is.character(state) || length(state) != 1L) {
    cli_abort("{.arg state} must be one two-letter state code.")
  }
  state <- toupper(state)
  if (!state %in% valid_states) {
    cli_abort(c(
      "{.arg state} must be one of {.val {valid_states}}.",
      "x" = "Got {.val {state}}."
    ))
  }
  filename <- sprintf("%s_Proceeds_by_Auction.xlsx", state)
  url <- sprintf("https://www.rggi.org/sites/default/files/Uploads/Auction-Materials/Cumulative-State-Charts/%s",
                 filename)
  dest <- file.path(co2_cache_dir(), paste0("rggi_", filename))
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading RGGI {state} proceeds..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  co2_parse_rggi_proceeds(dest, state)
}

# One row per auction, headed by the state's code and followed by an "All
# Auctions" total and, for some states, notes. New Jersey and Virginia have
# no columns for control periods they missed.
co2_parse_rggi_proceeds <- function(path, state) {
  df <- co2_clean_names(as.data.frame(
    readxl::read_excel(path, col_types = "text"), stringsAsFactors = FALSE
  ))
  names(df)[names(df) == "Total Proceeds"] <- "Total Auction Proceeds"
  df <- df[grepl("^Auctions? [0-9]", df[[1L]]), , drop = FALSE]
  if (nrow(df) == 0L) {
    cli_abort(c(
      "Could not find the auction rows of the RGGI proceeds table for {state}.",
      "i" = "RGGI may have changed the workbook layout."
    ))
  }
  ordinal <- c("1st", "2nd", "3rd", paste0(4:20, "th"))
  last <- max(which(vapply(ordinal, function(o) any(startsWith(names(df), o)), NA)), 0L)
  period <- c("Control Period Allowances Sold", "Control Period Allowance Proceeds")
  cols <- c(paste(rep(ordinal[seq_len(last)], each = 2L), period),
            "Total Allowances Sold", "Total Auction Proceeds")
  values <- lapply(cols, function(col) {
    x <- df[[col]] %||% rep(NA, nrow(df))
    suppressWarnings(as.numeric(x))
  })
  names(values) <- cols
  data.frame(auction = df[[1L]], values, state = state,
             check.names = FALSE, stringsAsFactors = FALSE)
}

#' California Cap-and-Invest auction settlement prices
#'
#' Fetches the California Air Resources Board auction settlement
#' price time series for the programme formerly called Cap-and-Trade,
#' updated quarterly after each joint California-
#' Quebec auction. The series starts with the first joint auction, in the
#' fourth quarter of 2014.
#'
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with `joint_auction`, `quarter_year` (such as
#'   `"Q3 2024"`), `settlement_price_usd`, `reserve_price_usd`.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   prices <- co2_california_prices()
#' })
#' options(op)
#' }
co2_california_prices <- function(refresh = FALSE) {
  co2_check_flag(refresh)
  url <- "https://ww2.arb.ca.gov/sites/default/files/2022-12/nc-allowance_prices.csv"
  dest <- file.path(co2_cache_dir(), "california_allowance_prices.csv")
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading California auction prices..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading California prices from cache."))
  }
  df <- utils::read.csv(dest, stringsAsFactors = FALSE, check.names = FALSE)
  data.frame(
    joint_auction = as.character(co2_pick(df, c("Joint Auction", "auction"))),
    quarter_year = as.character(co2_pick(df, c("Quarter Year", "quarter"))),
    settlement_price_usd = suppressWarnings(as.numeric(gsub("[$,]", "",
      co2_pick(df, c("Current Auction Settlement Price", "settlement_price"))
    ))),
    reserve_price_usd = suppressWarnings(as.numeric(gsub("[$,]", "",
      co2_pick(df, c("Auction Reserve Price", "reserve_price"))
    ))),
    stringsAsFactors = FALSE
  )
}

#' California allowance budgets
#'
#' Fetches the allowance budgets of California's Cap-and-Invest programme
#' (formerly Cap-and-Trade) by vintage year.
#'
#' @param refresh Re-download? Default `FALSE`. The cached copy is
#'   refreshed automatically when it is more than 30 days old.
#' @return A data frame with one row per part of the budget and one column
#'   per vintage year, 2013 to 2030, in allowances (tonnes of CO2e). For
#'   2013 to 2026 there is no row for the cap itself: add the parts to get
#'   it. For 2027 to 2030 only the budget and the reserve are given.
#' @family compliance markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   caps <- co2_california_caps()
#' })
#' options(op)
#' }
co2_california_caps <- function(refresh = FALSE) {
  co2_check_flag(refresh)
  url <- "https://ww2.arb.ca.gov/sites/default/files/2025-06/nc-OverallCaps.csv"
  dest <- file.path(co2_cache_dir(), "california_overall_caps.csv")
  if (!co2_cached(dest, refresh, .co2_max_age)) {
    cli_inform(c("i" = "Downloading California overall caps..."))
    co2_download(url, dest, refresh = refresh, max_age_days = .co2_max_age)
  } else {
    cli_inform(c("i" = "Loading California caps from cache."))
  }
  df <- utils::read.csv(dest, stringsAsFactors = FALSE, check.names = FALSE)
  df
}
