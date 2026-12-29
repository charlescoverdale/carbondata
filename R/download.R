# Everything the package downloads goes through get_files().
#
# Publishers rename and move their files, so no address of a file is written down
# here. Each source has a page that links to its files. The page is read, the files
# are recognised by their names, and the year in a name says what the file is for.

.sources <- list(
  euets = list(
    what = "the EU ETS emissions file",
    page = "https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en",
    file = "verified_emissions_(20[0-9]{2})[^/]*\\.xlsx$",
    days = 30
  ),
  eex = list(
    what = "EEX's auction report",
    page = "https://public.eex-group.com/eex/eua-auction-report/",
    file = "auction-report-(20[0-9]{2})-data\\.xlsx?$",
    days = 1,
    # The report for a year does not change once the year is over.
    final = TRUE
  ),
  ukets = list(
    what = "the UK ETS compliance report",
    # The registry's page of reports puts these eight pages together. The report has
    # moved between them, so look through the others if it is not on the fifth.
    page = sprintf("https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports/section%1$d/section%1$d.html",
                   c(5L, 4L, 6L, 3L, 7L, 2L, 8L, 1L)),
    file = "Compliance_Report_Emissions[^/]*Surrenders[^/]*?(20[0-9]{2})?\\.xlsx$",
    days = 7
  ),
  rggi = list(
    what = "RGGI's allowance table",
    page = "https://www.rggi.org/allowance-tracking/allowance-distribution",
    file = "(20[0-9]{2})_Allowance-Distribution[^/]*\\.xlsx$",
    days = 7
  ),
  california = list(
    what = "California's auction prices",
    page = "https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard",
    file = "allowance_prices[^/]*\\.csv$",
    days = 7
  )
)

# What there is of a source: the addresses on its page or, when the page cannot be
# read, the saved copies. `years` are the years that they are for, the newest first.
find_files <- function(id, refresh) {
  if (refresh) .session[[id]] <- NULL
  problem <- NULL
  listed <- tryCatch(list_files(id), carbondata_error = function(e) {
    problem <<- e
    character()
  })
  years <- as.integer(names(if (is.null(problem)) listed else saved_files(id)))
  if (length(years) == 0L) stop(problem)
  list(id = id, listed = listed, years = years, problem = problem, refresh = refresh)
}

# The years to read, out of those that there are. The newest if `x` is NULL.
pick_years <- function(found, x, arg, one = FALSE) {
  if (is.null(x)) return(found$years[1L])
  # With the page out of reach, only some years are saved. That is not the user's fault.
  if (!is.null(found$problem) && is.numeric(x) && !all(x %in% found$years)) stop(found$problem)
  check_years(x, found$years, arg, one)
}

# The paths of a source's files for some years. A file is downloaded when there is no
# saved copy or it is more than `days` old. If that cannot be done the saved copy is
# used, with a warning that gives its date.
get_files <- function(found, years) {
  id <- found$id
  source <- .sources[[id]]
  problem <- found$problem
  stands <- !is.null(problem)
  paths <- used <- character()
  reason <- NULL
  for (year in sprintf("%04d", years)) {
    if (!stands) {
      problem <- NULL
      path <- file.path(cache_dir(), file_name(id, year, found$listed[[year]]))
      if (!is_current(path, source, year, found$refresh)) {
        cli_inform(c("i" = "Downloading {source$what}{if (year != '0000') paste(' for', year)}."))
        problem <- tryCatch({
          download(found$listed[[year]], path, source$what)
          NULL
        }, carbondata_error = function(e) e)
        # A site that is down is not asked for the other years.
        stands <- inherits(problem, "carbondata_down")
      }
    }
    if (!is.null(problem)) {
      path <- saved_files(id)[year]
      if (is.na(path)) stop(problem)
      if (found$refresh) {
        cli_abort(c("There is no new copy of {source$what}.",
                    "i" = "Leave out {.arg refresh} to use the one saved on {format(file.mtime(path), '%Y-%m-%d')}."),
                  class = "carbondata_error", parent = problem, call = NULL)
      }
      used <- c(used, path)
      reason <- strsplit(conditionMessage(problem), "\n", fixed = TRUE)[[1L]][2L]
    }
    paths[year] <- path
  }
  if (length(used) > 0L) {
    cli_warn(c("Using the copy of {source$what} saved on {format(min(file.mtime(used)), '%Y-%m-%d')}, because there may be a newer one but it could not be downloaded.",
               "{reason}"), class = "carbondata_old_copy")
  }
  paths
}

`%||%` <- function(a, b) if (is.null(a)) b else a

# The addresses of a source's files, named by year with the newest first. A file with
# no year in its name has the year "0000". A page is read once an hour at most.
list_files <- function(id) {
  known <- .session[[id]]
  if (!is.null(known) && difftime(Sys.time(), known$time, units = "hours") < 1) return(known$files)
  source <- .sources[[id]]
  for (page in source$page) {
    reply <- tryCatch(request(page, source$what), carbondata_missing = function(e) NULL)
    if (is.null(reply)) next
    html <- iconv(rawToChar(reply[reply != 0]), "UTF-8", "UTF-8", sub = " ")
    links <- regmatches(html, gregexpr("href=[\"'][^\"']+[\"']", html))[[1L]]
    links <- gsub("&amp;", "&", substr(links, 7L, nchar(links) - 1L), fixed = TRUE)
    links <- grep(source$file, links, perl = TRUE, value = TRUE)
    if (length(links) == 0L) next
    year <- vapply(regmatches(links, regexec(source$file, links, perl = TRUE)), function(m) {
      if (length(m) > 1L && nzchar(m[2L])) m[2L] else "0000"
    }, "")
    files <- vapply(links, function(link) httr2::url_modify_relative(page, link), "", USE.NAMES = FALSE)
    names(files) <- year
    files <- files[!duplicated(year)]
    files <- files[order(names(files), decreasing = TRUE)]
    .session[[id]] <- list(time = Sys.time(), files = files)
    return(files)
  }
  changed(source$what, "There is no link to it on its page any more.", source$page[1L])
}

# One request. Returns the bytes of the reply. Tries three times when the site is busy
# or cannot be reached. The errors are of class "carbondata_error" and of one of
#   "carbondata_down"      no answer, or the site refuses or has a fault
#   "carbondata_missing"   there is nothing at the address
#   "carbondata_changed"   something else came than what was asked for
request <- function(url, what) {
  host <- sub("^https?://([^/]+).*$", "\\1", url)
  fail <- function(reason, class, advice) {
    cli_abort(c("Could not get {what}.", "x" = "{reason}", "i" = "{advice}", "i" = "Address: {.url {url}}"),
              class = c(class, "carbondata_error"), call = NULL)
  }
  req <- httr2::request(url)
  req <- httr2::req_user_agent(req, "carbondata R package (https://CRAN.R-project.org/package=carbondata)")
  # The largest file is 8 MB. Give up when nothing has come for a minute, but let a
  # slow download finish.
  req <- httr2::req_timeout(req, 1200)
  req <- httr2::req_options(req, connecttimeout = 20, low_speed_limit = 1, low_speed_time = 60)
  req <- httr2::req_throttle(req, capacity = 2, fill_time_s = 2, realm = host)
  req <- httr2::req_retry(
    req, max_tries = 3L, max_seconds = 60, retry_on_failure = TRUE, backoff = function(i) 2,
    # httr2 would sleep for as long as a site asks, so a long wait is not a retry.
    is_transient = function(resp) {
      httr2::resp_status(resp) %in% c(429L, 500L, 502L, 503L, 504L) && !isTRUE(httr2::resp_retry_after(resp) > 20)
    }
  )
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- tryCatch(httr2::req_perform(req), error = function(e) e)
  if (inherits(resp, "error")) {
    cause <- strsplit(conditionMessage(resp$parent %||% resp), "\n", fixed = TRUE)[[1L]][1L]
    fail(paste0("No answer from ", host, ": ", cause), "carbondata_down",
         "Check your internet connection, or try again later.")
  }
  status <- httr2::resp_status(resp)
  if (status %in% c(404L, 410L)) {
    fail(paste(host, "says that there is no such file."), "carbondata_missing",
         "Try again tomorrow. If it still fails, please report it at https://github.com/charlescoverdale/carbondata/issues.")
  }
  if (status == 429L) {
    fail(paste(host, "limits how often it can be asked (HTTP error 429)."), "carbondata_down",
         "Wait a minute and try again. Files that are already saved are not downloaded a second time.")
  }
  if (status >= 400L) {
    fail(sprintf("%s answered with HTTP error %d.", host, status), "carbondata_down", "Try again later.")
  }
  if (!httr2::resp_has_body(resp)) changed(what, paste(host, "sent an empty reply."), url)
  httr2::resp_body_raw(resp)
}

# Stop because a source is not as this version of the package expects it.
changed <- function(what, detail, address) {
  cli_abort(c(
    "Could not read {what}.", "x" = "{detail}",
    "i" = "Try again later. If it still fails, please report it at {.url https://github.com/charlescoverdale/carbondata/issues}.",
    "i" = "Address: {.url {address}}"
  ), class = c("carbondata_changed", "carbondata_error"), call = NULL)
}

# Download a file. It is put in its place only when it is complete and is data.
download <- function(url, path, what) {
  body <- request(url, what)
  new <- tempfile("carbondata_", dirname(path), ".part")
  on.exit(unlink(new))
  writeBin(body, new)
  if (!is_data(new, path)) {
    changed(what, "The site sent something else: a web page, or a file that is damaged or of a new kind.", url)
  }
  if (!file.rename(new, path) && !file.copy(new, path, overwrite = TRUE)) {
    cli_abort("Could not save a downloaded file in {.path {dirname(path)}}.", call = NULL)
  }
}

# Whether a file holds what the ending of its name promises. A workbook is a zip
# archive with its index at the end, so one that was cut short does not open.
is_data <- function(file, name = file) {
  start <- readBin(file, "raw", 512L)
  if (length(start) < 2L) return(FALSE)
  if (endsWith(name, ".csv")) {
    text <- rawToChar(start[start != 0])
    return(!grepl("^[^[:alnum:]]*<", text, useBytes = TRUE) && grepl(",", text, fixed = TRUE, useBytes = TRUE))
  }
  if (identical(start[1:2], as.raw(c(0xd0, 0xcf)))) return(TRUE) # .xls
  inside <- tryCatch(utils::unzip(file, list = TRUE)$Name, error = function(e) NULL, warning = function(w) NULL)
  "xl/workbook.xml" %in% inside
}

# --- Saved files ------------------------------------------------------------------

cache_dir <- function() {
  dir <- getOption("carbondata.cache_dir", tools::R_user_dir("carbondata", "cache"))
  if (!is.character(dir) || length(dir) != 1L || is.na(dir) || !nzchar(dir)) {
    cli_abort("The option {.code carbondata.cache_dir} must be the path of one folder.", call = NULL)
  }
  if (!dir.exists(dir) && !dir.create(dir, recursive = TRUE, showWarnings = FALSE)) {
    cli_abort("Could not create the folder {.path {dir}} for saved files.", call = NULL)
  }
  dir
}

# Source, year and a mark of the address, so that a file published anew at another
# address is a new file.
file_name <- function(id, year, url) {
  sprintf("%s_%s_%s.%s", id, year, substr(cli::hash_md5(url), 1L, 8L), tolower(tools::file_ext(url)))
}

is_current <- function(path, source, year, refresh) {
  if (refresh || !file.exists(path) || !is_data(path)) return(FALSE)
  saved <- file.mtime(path)
  if (isTRUE(source$final) && format(saved, "%Y") > year) return(TRUE)
  difftime(Sys.time(), saved, units = "days") <= source$days
}

# The saved copies of a source's files, named by year, the newest year and copy first.
saved_files <- function(id) {
  files <- list.files(cache_dir(), sprintf("^%s_[0-9]{4}_[0-9a-f]{8}\\.(xlsx?|csv)$", id), full.names = TRUE)
  files <- files[vapply(files, is_data, NA)]
  year <- substr(sub(paste0("^", id, "_"), "", basename(files)), 1L, 4L)
  newest <- order(year, file.mtime(files), decreasing = TRUE)
  files <- files[newest]
  names(files) <- year[newest]
  files[!duplicated(names(files))]
}

#' Delete the saved files
#'
#' Deletes the files that carbondata has downloaded and saved. The next call to a
#' function downloads its data again.
#'
#' Files are saved in `tools::R_user_dir("carbondata", "cache")`, or in the folder
#' given by `options(carbondata.cache_dir = )`. Only files with the names that
#' carbondata gives them are deleted. Anything else in the folder stays.
#'
#' There is no need to delete files to get newer data. The functions look for a newer
#' file themselves, and `refresh = TRUE` downloads one now.
#'
#' @return Nothing. A message says how many files were deleted.
#'
#' @export
#' @examples
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' co2_clear_cache()
#' options(op)
co2_clear_cache <- function() {
  dir <- cache_dir()
  files <- list.files(dir, paste0("^(", paste(.saved_names, collapse = "|"), ")$"), full.names = TRUE)
  files <- files[!dir.exists(files)]
  unlink(files)
  rm(list = ls(.session), envir = .session)
  n <- sum(!file.exists(files))
  cli_inform("Deleted {n} saved file{?s} from {.path {dir}}.")
  left <- length(list.files(dir))
  if (left > 0L) cli_inform("Left {left} other file{?s} or folder{?s} there alone.")
  invisible(NULL)
}

.saved_names <- c(
  "(euets|eex|ukets|rggi|california)_[0-9]{4}_[0-9a-f]{8}\\.(xlsx?|csv)",
  "carbondata_[0-9a-f]+\\.part",
  # Version 0.2.2 and before. A download that was cut off ends in .part.
  paste0("(", paste(c(
    "(verified_emissions|compliance)_[0-9]{4}(_code)?_en\\.xlsx",
    "(stationary_installations_union_registry|policy_ets_registry_operators_ets_en)\\.xlsx?",
    "emission-spot-primary-market-auction-report-[0-9]{4}-data\\.xlsx?",
    "[^/]*Compliance_Report_Emissions_[^/]*Surrenders[^/]*\\.xlsx",
    "(uk|UK)[-_](ets|ETS)[-_]([Aa]viation[-_])?[Aa]llocation[-_][Tt]able[^/]*\\.(xlsx|csv|ods)",
    "rggi_([0-9]{4}_Allowance-Distribution|[A-Z]{2}_Proceeds_by_Auction)\\.xlsx",
    "california_(allowance_prices|overall_caps|price|emissions|auction)\\.csv",
    "icap_prices\\.(json|csv)", "wb_[^/]*\\.xlsx", "rff_[^/]*wcpd_co2_[^/]*\\.csv",
    "ecp_(prices|coverage)-(jurisdiction|sector|region)_[^/]*\\.csv", "vrod(_[^/]*)?\\.xlsx",
    "offsetsdb_[0-9-]{10}_(projects|credits)-augmented\\.parquet",
    "euets_(verified_emissions|allocations|surrendered|installations|prices)\\.csv",
    "ukets_(price|emissions|allocations)\\.csv", "rggi_(price|emissions|allowances)\\.csv",
    "world_bank_carbon_pricing\\.csv", "rff_carbon_pricing\\.csv"
  ), collapse = "|"), ")(\\.part)?")
)
