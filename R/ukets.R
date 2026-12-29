#' Emissions in the UK ETS
#'
#' The verified emissions of every installation and airline in the UK Emissions Trading
#' Scheme, and whether enough allowances were handed in for them, for each year since the
#' scheme started in 2021. The registry publishes them after the deadline of 30 April.
#'
#' @section What the figures are:
#' Tonnes of CO2 equivalent, checked by an independent verifier. The scheme covers energy
#' intensive industry, power generation and aviation, and domestic shipping from 1 July
#' 2026. Power stations in Northern Ireland are not here: they stayed in the EU ETS, and
#' [co2_euets_emissions()] has them under `XI`. From 2005 to 2020 the United Kingdom was in
#' the EU ETS, where its code is `GB`.
#'
#' @section Source and licence:
#' UK Emissions Trading Registry,
#' [UK ETS Public Reports](https://reports.view-emissions-trading-registry.service.gov.uk/ets-reports.html),
#' "Compliance Report". The registry's page names no licence. The default for
#' most UK government information is the
#' [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/):
#' use it freely and name the source.
#'
#' @param refresh `TRUE` to download the report again. By default a saved copy is used
#'   for 7 days, unless the registry publishes a new report.
#'
#' @return A data frame with one row for each account and year:
#' * `regulator`: `EA` (England and most airlines), `SEPA` (Scotland), `NRW` (Wales),
#'   `DAERA` (Northern Ireland) or `OPRED` (offshore)
#' * `account_holder`, `account_type`, `account_status`, `operator_id` and `permit_id`
#' * `installation_name`, `NA` for an airline
#' * `first_year` and `last_year` of verified emissions. `last_year` is `NA` for
#'   most open accounts, but not for all of them: `account_status` says which are open
#' * `nace` and `nace_description`, the industry
#' * `year`
#' * `verified_emissions_tco2e`, in tonnes of CO2 equivalent. `NA` where the report has no
#'   figure: none was reported by the deadline, or the account was not in the scheme
#' * `excluded`, `TRUE` where the report has the word "EXCLUDED" in place of a figure. Its
#'   notes explain the word only for the surrender status, below
#' * `surrender_status`: `A`, enough allowances were handed in by the deadline for all
#'   emissions so far. `B`, too few. `C`, emissions were not reported in time.
#'   `NOT_APPLICABLE`, the operator had not started. `EXCLUDED`, an airline account whose
#'   holder has never been an aircraft operator under the rules of the scheme. `NA`, the
#'   report has no status.
#' * `cumulative_emissions_tco2e` and `cumulative_surrenders`, totals of the account over
#'   all years. They are the same in each of its rows, so do not add them up.
#'
#' A year is left out while the report has a column for it but no figures.
#'
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   uk <- co2_ukets()
#'   tapply(uk$verified_emissions_tco2e, uk$year, sum, na.rm = TRUE)
#' })
#' options(op)
#' }
co2_ukets <- function(refresh = FALSE) {
  found <- find_files("ukets", check_flag(refresh, "refresh"))
  read_ukets(get_files(found, found$years[1L]))
}

read_ukets <- function(path) {
  what <- .sources$ukets$what
  d <- read_table(path, "Account Holder Name", "^Data$", what, .sources$ukets$page[1L])
  names <- c(
    regulator = "Regulator", account_holder = "Account Holder Name", account_type = "Account type",
    account_status = "Account status", operator_id = "Operator ID",
    permit_id = "Permit ID or Monitoring plan ID", installation_name = "Installation name",
    first_year = "First Year of Operation", last_year = "Last Year of Operation",
    nace = "NACE", nace_description = "NACE Description",
    cumulative_emissions_tco2e = "Cumulative emissions", cumulative_surrenders = "Cumulative surrenders"
  )
  at <- match(tolower(names), tolower(names(d)))
  if (anyNA(at)) {
    changed(what, paste0("It has no column ", paste(names[is.na(at)], collapse = " or "), "."), .sources$ukets$page[1L])
  }
  account <- d[at]
  names(account) <- names(names)
  number <- function(x) suppressWarnings(as.numeric(x))
  for (col in c("first_year", "last_year")) account[[col]] <- as.integer(number(account[[col]]))
  for (col in c("cumulative_emissions_tco2e", "cumulative_surrenders")) account[[col]] <- number(account[[col]])

  # A column for each year. Turn them into rows.
  by_year <- function(start) {
    cols <- grep(paste0("^", start, " 20[0-9]{2}$"), names(d), ignore.case = TRUE, value = TRUE)
    stats::setNames(cols, sub("^.* ", "", cols))
  }
  emissions <- by_year("Recorded emissions")
  status <- by_year("Static surrender status")
  # The report has a column for the present year before anybody reports.
  emissions <- emissions[vapply(emissions, function(col) any(!is.na(number(d[[col]]))), NA)]
  if (length(emissions) == 0L) changed(what, "It has no emissions by year.", .sources$ukets$page[1L])
  rows <- lapply(sort(names(emissions)), function(y) {
    cell <- trimws(d[[emissions[[y]]]])
    value <- number(cell)
    odd <- setdiff(cell[is.na(value)], c(NA, "", "EXCLUDED", "N/A"))
    if (length(odd) > 0L) {
      changed(what, paste0("It has \"", odd[1L], "\" where the emissions for ", y, " should be."), .sources$ukets$page[1L])
    }
    cbind(account[1:11], year = as.integer(y), verified_emissions_tco2e = value,
          excluded = cell %in% "EXCLUDED",
          surrender_status = if (y %in% names(status)) d[[status[[y]]]] else NA_character_, account[12:13])
  })
  out <- do.call(rbind, rows)
  out <- out[order(rep(seq_len(nrow(d)), length(rows)), out$year), ]
  rownames(out) <- NULL
  out
}
