# Voluntary carbon market aggregators: Berkeley VROD, CarbonPlan
# OffsetsDB (Parquet files in a public S3 bucket; daily snapshots stopped
# after 2026-06-01).
#
# Climate Action Data Trust (CAD Trust) requires either self-hosting
# or a private partnership for API access, so it is not supported.

#' Berkeley Voluntary Registry Offsets Database
#'
#' Fetches the Berkeley GSPP Voluntary Registry Offsets Database, an
#' aggregator of project registrations and issuances from six registries:
#' Verra, Gold Standard, ACR, CAR, ART TREES, and Isometric. A new version
#' comes out about every two months, under CC BY 4.0.
#'
#' It counts credits and holds no prices. About a tenth of the credits were
#' issued for the compliance programmes of California and Washington: the
#' `ARB / WA Project` column marks those projects.
#'
#' @param sheet Character. Which workbook sheet to read. `"PROJECTS"`
#'   (default) is the project register and the only sheet that is a
#'   tidy table: it is parsed properly, with the header row located and
#'   tally rows dropped. The workbook's other sheets are charts,
#'   documentation, and drop-down lookups, except `"Archive"`, which lists
#'   projects removed from the registries. Naming one reads it as it is
#'   printed; the header of `"Archive"` is on its second row.
#' @param refresh Re-download? Default `FALSE`. Each call looks at the
#'   landing page for the latest release and downloads it if it is not in
#'   the cache. If the page cannot be read, the newest cached release is
#'   used, with a warning.
#' @return A data frame of project-level data, one row per project. Four
#'   blocks of columns hold credits by year, named for what they count:
#'   `issued_vintage_2024` (issued for reductions made in 2024),
#'   `retired_2024` (retired or cancelled in 2024), `remaining_2024`
#'   (2024 vintage still unretired), and `issued_2024` (issued in 2024,
#'   whatever the vintage).
#' @family voluntary markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   vrod <- co2_vrod()
#' })
#' options(op)
#' }
co2_vrod <- function(sheet = "PROJECTS", refresh = FALSE) {
  co2_check_string(sheet, "sheet")
  co2_check_flag(refresh)
  page_url <- "https://gspp.berkeley.edu/berkeley-carbon-trading-project/offsets-database"
  pattern <- "Voluntary-Registry-Offsets-Database--v[0-9-]+(-year-end)?\\.xlsx$"
  cli_inform(c("i" = "Resolving latest VROD release..."))
  hits <- tryCatch(co2_scrape_links(page_url, pattern), error = function(e) e)
  if (inherits(hits, "error")) {
    return(co2_read_vrod(co2_cached_instead(pattern, hits, refresh), sheet))
  }
  if (length(hits) == 0L) {
    cli_abort(c(
      "No VROD file found on {.url {page_url}}.",
      "i" = "Berkeley may have restructured the landing page."
    ))
  }
  # The archive mixes numbering schemes (v4-2021-year-end alongside
  # v2026-06), so rank by the date in the filename, not lexically.
  url <- co2_latest_release(hits)
  filename <- co2_safe_filename(basename(url))
  dest <- file.path(co2_cache_dir(), paste0("vrod_", filename))
  if (!co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Downloading {.file {filename}} (~16 MB)..."))
    co2_download(url, dest, refresh = refresh)
  } else {
    cli_inform(c("i" = "Loading {.file {filename}} from cache."))
  }
  co2_read_vrod(dest, sheet)
}

co2_read_vrod <- function(dest, sheet = "PROJECTS") {
  sheets <- readxl::excel_sheets(dest)
  if (!sheet %in% sheets) {
    cli_abort(c(
      "Sheet {.val {sheet}} not found in the VROD workbook.",
      "i" = "Available sheets: {.val {sheets}}"
    ))
  }
  # Only PROJECTS is a tidy table. Reading any other sheet is an escape
  # hatch, so parse it verbatim rather than imposing this layout on it.
  if (!identical(sheet, "PROJECTS")) {
    df <- suppressMessages(readxl::read_excel(dest, sheet = sheet, guess_max = 1048576L))
    return(co2_clean_names(as.data.frame(df, stringsAsFactors = FALSE)))
  }

  # Sheet 1 is a "READ FIRST" cover sheet, and PROJECTS carries three
  # banner rows above its header, so locate the header row.
  skip <- co2_find_header_row(dest, marker = "^Project ID$", sheet = sheet)
  # Several columns are blank for well over readxl's default 1000-row
  # type-guessing window and only fill in later. Guessing from that
  # window types them as logical and discards every later value: 9
  # columns and 13,156 values in the 2026-06 release, including all
  # project registration dates. Guess from the whole sheet instead.
  # Quietly: readxl announces a hundred repaired names that are replaced
  # below.
  df <- suppressMessages(readxl::read_excel(
    dest, sheet = sheet, skip = skip, guess_max = 1048576L
  ))
  heads <- suppressMessages(readxl::read_excel(
    dest, sheet = sheet, col_names = FALSE, col_types = "text",
    skip = skip - 1L, n_max = 1L
  ))
  names(df) <- co2_vrod_names(names(df), unlist(heads, use.names = FALSE))
  df <- co2_clean_names(as.data.frame(df, stringsAsFactors = FALSE))
  # The last two columns are the publisher's workings: one headed "hide", the
  # other with no heading.
  df <- df[!grepl("\\bhide\\)$|^\\.\\.\\.[0-9]+$", names(df))]
  # Drop trailing tally rows, which carry no project identifier.
  id <- as.character(co2_pick(df, c("Project ID"), required = TRUE))
  df <- df[!is.na(id) & nzchar(trimws(id)), , drop = FALSE]
  rownames(df) <- NULL
  df
}

# The sheet has four blocks of columns named only by year (1996, 1997,
# ...), told apart by a heading over the first column of each. Put what
# the block counts into the names. `names` are readxl's ("1996...24") and
# `headings` the row above the header.
co2_vrod_names <- function(names, headings) {
  blocks <- c(issued_vintage = "^Credits issued by vintage",
              retired = "^Credits retired",
              remaining = "^Credits remaining",
              issued = "^Credits issued by issuance")
  length(headings) <- length(names)
  is_year <- grepl("^(19|20)[0-9]{2}(\\.\\.\\.[0-9]+)?$", names)
  start <- vapply(blocks, function(p) grep(p, trimws(headings))[1L], 0L)
  if (anyNA(start) || !all(is_year[start])) {
    cli_warn(c(
      "!" = "The headings over the year columns of the VROD workbook have changed, so those columns keep the names in the file.",
      "i" = "Please report at https://github.com/charlescoverdale/carbondata/issues."
    ))
    return(names)
  }
  for (b in names(blocks)) {
    i <- start[[b]]
    while (i <= length(names) && is_year[i]) {
      if (i > start[[b]] && i %in% start) break
      names[i] <- paste0(b, "_", substr(names[i], 1L, 4L))
      i <- i + 1L
    }
  }
  names
}

#' CarbonPlan OffsetsDB
#'
#' Downloads a snapshot of CarbonPlan's OffsetsDB, a database of carbon
#' offset projects and credits, stored as Parquet files in a public S3
#' bucket. The last one, of 1 June 2026, covers seven registries: Verra,
#' Gold Standard, Climate Action Reserve, American Carbon Registry,
#' Cercarbono, Isometric, and ART TREES.
#'
#' The function returns the location of the file. Read it with the `arrow`
#' or the `nanoparquet` package.
#'
#' **Updates are paused.** CarbonPlan has published no snapshot since
#' 1 June 2026, and says it has paused updating OffsetsDB while it deals
#' with changes in upstream data access. When the walk back from `date`
#' finds nothing within `max_lookback` days, the function returns that
#' last snapshot and warns how old it is. Newer snapshots are picked up
#' automatically if publication resumes.
#'
#' @param kind Character. `"projects"` (default) or `"credits"`.
#' @param date Optional character. ISO date of the snapshot to fetch.
#'   The function walks backwards from this date to find a published
#'   snapshot. Default today. A date whose snapshot is in the cache needs
#'   no connection. If the bucket cannot be reached, the newest cached
#'   snapshot up to this date is used, with a warning.
#' @param max_lookback Integer. How many days to walk back, checking
#'   every day, before falling back to the last snapshot CarbonPlan
#'   published (1 June 2026). Default 180.
#' @param refresh Re-download? Default `FALSE`.
#'
#' @return The path of the downloaded Parquet file.
#'
#' @family voluntary markets
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   path <- co2_offsets_db("projects")
#'   if (requireNamespace("nanoparquet", quietly = TRUE)) {
#'     df <- nanoparquet::read_parquet(path)
#'   }
#' })
#' options(op)
#' }
co2_offsets_db <- function(kind = c("projects", "credits"),
                           date = NULL, max_lookback = 180L,
                           refresh = FALSE) {
  kind <- match.arg(kind)
  co2_check_flag(refresh)
  date <- co2_validate_date(date %||% co2_today(), "date")
  if (!is.numeric(max_lookback) || length(max_lookback) != 1L ||
      is.na(max_lookback) || max_lookback < 0) {
    cli_abort("{.arg max_lookback} must be a single non-negative number of days.")
  }

  # A published snapshot does not change, so one in the cache for the date
  # asked for needs no request.
  if (co2_cached(offsetsdb_dest(date, kind), refresh)) {
    snap <- list(date = date, fallback = FALSE)
  } else {
    snap <- tryCatch(
      offsetsdb_snapshot(kind, date, max_lookback),
      co2_no_answer = function(e) e
    )
  }
  if (inherits(snap, "error")) {
    have <- list.files(co2_cache_dir(), pattern = sprintf(
      "^offsetsdb_[0-9]{4}-[0-9]{2}-[0-9]{2}_%s-augmented\\.parquet$", kind
    ))
    have <- have[substr(have, 11L, 20L) <= date]
    if (length(have) == 0L) stop(snap)
    dest <- co2_cached_instead(paste0("^", max(have), "$"), snap, refresh)
    offsetsdb_reader_note()
    return(dest)
  }
  if (is.null(snap)) {
    last <- .offsetsdb_last_snapshot
    cli_abort(c(
      "No CarbonPlan OffsetsDB snapshot found within {max_lookback} days of {date}.",
      "i" = "CarbonPlan paused OffsetsDB after its {last} snapshot.",
      "i" = "Try {.code co2_vrod()} for an actively maintained voluntary market dataset."
    ))
  }
  found_date <- snap$date
  found_url <- offsetsdb_url(found_date, kind)
  stale_days <- as.integer(as.Date(date) - as.Date(found_date))
  if (snap$fallback) {
    cli_warn(c(
      "!" = "No OffsetsDB snapshot within {max_lookback} days of {date}, so returning the last one CarbonPlan published ({found_date}, {stale_days} days old).",
      "i" = "CarbonPlan has paused updating OffsetsDB."
    ))
  } else if (stale_days > 14L) {
    cli_warn(c(
      "!" = "Newest OffsetsDB snapshot is {stale_days} days old ({found_date}).",
      "i" = "CarbonPlan's publication cadence became irregular in 2026."
    ))
  }

  dest <- offsetsdb_dest(found_date, kind)
  if (!co2_cached(dest, refresh)) {
    cli_inform(c("i" = "Downloading OffsetsDB {kind} snapshot from {found_date}..."))
    co2_download(found_url, dest, refresh = refresh)
  } else {
    cli_inform(c("i" = "Using {.file {basename(dest)}} from cache."))
  }
  offsetsdb_reader_note()
  dest
}

offsetsdb_dest <- function(date, kind) {
  file.path(co2_cache_dir(), sprintf("offsetsdb_%s_%s-augmented.parquet", date, kind))
}

offsetsdb_reader_note <- function() {
  if (!requireNamespace("arrow", quietly = TRUE) &&
      !requireNamespace("nanoparquet", quietly = TRUE)) {
    cli_warn(c(
      "!" = "Install the {.pkg arrow} or {.pkg nanoparquet} package to read the returned Parquet file."
    ))
  }
  invisible()
}

# CarbonPlan paused OffsetsDB after this snapshot: every later date to
# 2026-12-03 answered 403 when checked that day. The bucket refuses
# listing, so a walk that starts more than max_lookback days later cannot
# reach it on its own.
.offsetsdb_last_snapshot <- "2026-06-01"

offsetsdb_url <- function(date, kind) {
  sprintf(
    "https://carbonplan-offsets-db.s3.amazonaws.com/final/%s/%s-augmented.parquet",
    date, kind
  )
}

# Newest snapshot on or before `date`: checks every day back to
# `max_lookback` days, newest first, then falls back to the last snapshot
# CarbonPlan published. Returns list(date, fallback), or NULL when there
# is none. `exists` maps dates to TRUE or FALSE, NA when the host did not
# answer; tests pass a fake.
offsetsdb_snapshot <- function(kind, date, max_lookback,
                               exists = offsetsdb_exists) {
  days <- format(as.Date(date) - seq.int(0L, as.integer(max_lookback)),
                 "%Y-%m-%d")
  answered <- FALSE
  # Publication went from daily to irregular before it paused, so a
  # coarse step could jump over an isolated snapshot: check every day,
  # thirty at a time in parallel. A healthy bucket answers in the first
  # round; a quiet one costs a few rounds rather than one request after
  # another (about half a second each from Europe).
  for (batch in split(days, ceiling(seq_along(days) / 30L))) {
    ok <- exists(batch, kind)
    answered <- answered || any(!is.na(ok))
    hit <- batch[ok %in% TRUE]
    if (length(hit) > 0L) return(list(date = hit[1L], fallback = FALSE))
  }
  last <- .offsetsdb_last_snapshot
  if (as.Date(last) < as.Date(days[length(days)])) {
    ok <- exists(last, kind)
    answered <- answered || !is.na(ok)
    if (isTRUE(ok)) return(list(date = last, fallback = TRUE))
  }
  if (!answered) {
    cli_abort(c(
      "Could not reach the CarbonPlan OffsetsDB bucket.",
      "i" = "Check the connection and try again."
    ), class = "co2_no_answer")
  }
  NULL
}

# Which of `dates` have a published snapshot. Bare HEAD requests: skip the
# shared throttle and retry policy but keep the stall timeouts. A missing
# key answers 403 rather than 404, because the bucket refuses listing.
offsetsdb_exists <- function(dates, kind) {
  reqs <- lapply(offsetsdb_url(dates, kind), function(u) {
    req <- httr2::req_error(co2_base_request(u), is_error = function(resp) FALSE)
    httr2::req_method(req, "HEAD")
  })
  resps <- httr2::req_perform_parallel(reqs, on_error = "continue",
                                       progress = FALSE)
  vapply(resps, function(r) {
    if (!inherits(r, "httr2_response")) return(NA)
    httr2::resp_status(r) == 200L
  }, logical(1))
}

#' Climate Action Data Trust (not supported)
#'
#' CAD Trust is the Chia-Network "cadt" software designed to be
#' self-hosted. There is no unauthenticated public API. To use CAD
#' Trust data you must either:
#' \itemize{
#'   \item Self-host a cadt node, or
#'   \item Arrange a private partnership for API access via
#'     <https://climateactiondata.org/how-to-connect/>
#' }
#'
#' This function is a placeholder that errors with guidance. It will
#' gain an implementation once CAD Trust offers a stable public
#' endpoint.
#'
#' @param ... Ignored.
#' @return Never returns (always errors).
#' @family voluntary markets
#' @export
#' @examples
#' \dontrun{
#' co2_cad_trust()
#' }
co2_cad_trust <- function(...) {
  cli_abort(c(
    "CAD Trust is not supported by carbondata.",
    "i" = "CAD Trust has no unauthenticated public API.",
    "i" = "Self-host a cadt node from https://github.com/Chia-Network/cadt, or",
    " " = "request partnership access at https://climateactiondata.org/how-to-connect/.",
    "i" = "{.fn co2_vrod} covers six registries, Verra and Gold Standard among them."
  ))
}
