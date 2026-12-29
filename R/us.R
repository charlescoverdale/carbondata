#' Allowances in RGGI, by state
#'
#' How many allowances each state in the Regional Greenhouse Gas Initiative (RGGI) had
#' for a year, and what became of them. RGGI limits the CO2 of power stations in the
#' north-east of the United States. The first year is 2009.
#'
#' **The unit is the short ton.** An RGGI allowance is for one short ton of CO2, which is
#' 0.907 metric tonnes. Multiply by 0.90718474 before you compare with Europe.
#'
#' States join and leave, so totals of different years are not for the same places. There
#' were ten states up to 2011, nine from 2012 to 2019, ten in 2020, eleven from 2021 to
#' 2023, ten in 2024 and 2025, and eleven in 2026. New Jersey was out from 2012 to 2019.
#' Virginia was in from 2021 to 2023 and came back on 1 July 2026, so its budget for 2026
#' is for half a year.
#'
#' RGGI brings the tables up to date for past years too, for example when a state retires
#' allowances. The table for the present year fills up with each quarterly auction.
#'
#' For the prices at auction see RGGI's
#' [Allowance Prices and Volumes](https://www.rggi.org/auctions/auction-results/prices-volumes).
#'
#' @section Source and licence:
#' RGGI, Inc., [Allowance Distribution](https://www.rggi.org/allowance-tracking/allowance-distribution).
#' RGGI's [terms of use](https://www.rggi.org/sites/default/files/Uploads/RGGI-Inc-Documents/Website_Terms_Of_Use.pdf)
#' offer the information for informational purposes only and as it is, without any
#' promise that it is right. They say nothing about copying it, so ask RGGI if you want
#' to republish the tables.
#'
#' @param year One or more years, from 2009. The default is the newest.
#' @param refresh `TRUE` to download the tables again. By default a saved copy is used
#'   for 7 days.
#'
#' @return A data frame with one row for each state and year. All figures are in
#'   allowances of one short ton of CO2, and `NA` where RGGI has "N/A" or no such column:
#' * `state` and `year`
#' * `budget`, the allowances that the state set for the year
#' * `adjusted_budget`, the budget less the adjustment for allowances left over from
#'   earlier years, which RGGI made for 2014 to 2025. In other years it is the budget
#' * `sold_at_auction`, `sold_from_reserve` (extra allowances, on top of the budget, that
#'   are sold when prices are high: the cost containment reserve) and `sold_at_fixed_price`.
#'   To count all the allowances for a year, add `sold_from_reserve` to `adjusted_budget`
#' * `from_set_aside`, handed out by the state for purposes of its own, `left_in_set_aside`
#'   and `retired_set_aside`
#' * `retired_unsold` and `retired_sold`, retired after an auction, and `unsold`, offered
#'   but neither sold nor retired
#' * `early_reduction`, early reduction allowances for 2009 to 2011, on top of the budget.
#'   Only the table for 2009 has them
#' * `offsets`, allowances awarded to projects outside the power sector
#'
#' @family United States
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   rggi <- co2_rggi_allowances(2024)
#'   rggi[c("state", "adjusted_budget", "sold_at_auction")]
#' })
#' options(op)
#' }
co2_rggi_allowances <- function(year = NULL, refresh = FALSE) {
  year <- check_years(year, 2009:(as.integer(format(Sys.Date(), "%Y")) + 1L), "year")
  found <- find_files("rggi", check_flag(refresh, "refresh"))
  paths <- get_files(found, sort(pick_years(found, year, "year")))
  out <- do.call(rbind, lapply(names(paths), function(y) read_rggi(paths[[y]], as.integer(y))))
  rownames(out) <- NULL
  out
}

# How each heading starts, and the name that it gets. RGGI changes them a little from
# year to year, and adds digits that point to its notes.
.rggi_columns <- c(
  budget = "^CO2 Allowance (Base )?Budget",
  adjusted_budget = "^CO2 Allowance Adjusted Budget",
  sold_at_auction = "^Sold at Auction",
  sold_from_reserve = "^Sold Cost Containment Reserve",
  sold_at_fixed_price = "^Sold at Fixed Price",
  from_set_aside = "^Transferred from State Set-Aside",
  left_in_set_aside = "^Remaining Set-Aside",
  retired_set_aside = "^Set-Aside Allowances Retired",
  retired_unsold = "^Unsold Allowances Retired",
  retired_sold = "^Sold Allowances Retired",
  unsold = "^Offered but Unsold",
  early_reduction = "^Early Reduction Allowances",
  offsets = "^Awarded CO2 Offset"
)

read_rggi <- function(path, year) {
  what <- paste("RGGI's allowance table for", year)
  page <- .sources$rggi$page
  d <- read_table(path, "State", "^Numbers?$", what, page)
  headings <- names(d)[-1L]
  at <- lapply(.rggi_columns, grep, headings)
  if (any(lengths(at) > 1L) || any(lengths(at[c("budget", "sold_at_auction")]) == 0L)) {
    changed(what, "Its headings have changed.", page)
  }
  # The adjustments are the difference of the two budgets, and what was offered is what
  # was sold and what was not.
  known <- c(unlist(at), grep("Adjustment|^Offered at Auction", headings))
  if (length(known) < length(headings)) {
    cli_warn("Left out {length(headings) - length(known)} column{?s} of {what} that this version of carbondata does not know: {.val {headings[-known]}}.")
  }

  label <- trimws(d[[1L]])
  total <- grep("^Total[0-9]*$", label)
  if (length(total) != 1L || total == 1L) changed(what, "It has no row of totals.", page)
  cells <- as.data.frame(lapply(at, function(i) {
    if (length(i) == 0L) return(rep(NA_real_, total))
    x <- trimws(d[[i + 1L]][seq_len(total)])
    x[x %in% c("N/A", "")] <- NA
    number <- suppressWarnings(as.numeric(gsub(",", "", x, fixed = TRUE)))
    if (any(is.na(number) & !is.na(x))) changed(what, paste0("It has \"", x[is.na(number) & !is.na(x)][1L], "\" where a number should be."), page)
    number
  }))
  if (length(at$adjusted_budget) == 0L) cells$adjusted_budget <- cells$budget
  states <- seq_len(total - 1L)
  if (any(abs(colSums(cells[states, ], na.rm = TRUE) - ifelse(is.na(cells[total, ]), 0, unlist(cells[total, ]))) > 1)) {
    changed(what, "The states do not add up to the total.", page)
  }
  data.frame(state = sub("(?<=[a-z])[0-9,]+$", "", label[states], perl = TRUE), year = year, cells[states, ])
}

#' Prices at California's auctions
#'
#' The price of an allowance at each quarterly auction that California holds with Québec,
#' and the lowest price allowed, in US dollars for a metric tonne of CO2 equivalent. The
#' first joint auction was in November 2014. California calls its system Cap-and-Invest
#' now. It used to be Cap-and-Trade.
#'
#' The price is that of the Current Auction, which sells what CARB calls current vintage
#' allowances. Prices of the separate Advance Auction are not in this file.
#'
#' @section Source and licence:
#' California Air Resources Board (CARB),
#' [Cap-and-Invest Program Data Dashboard](https://ww2.arb.ca.gov/our-work/programs/cap-and-trade-program/program-data/cap-and-invest-program-data-dashboard),
#' "Carbon Allowance Prices". CARB's [conditions of use](https://ww2.arb.ca.gov/privacy-conditions-use)
#' set no licence. The information is offered as it is, and CARB asks you to link to its
#' website and not to copy information from there to another website.
#'
#' @param refresh `TRUE` to download the file again. By default a saved copy is used for
#'   7 days.
#'
#' @return A data frame with one row for each auction, the oldest first:
#' * `joint_auction`, such as `"Joint Auction 1"`
#' * `quarter_year`, such as `"Q4 2014"`
#' * `settlement_price_usd`, the price at which the allowances sold, in US dollars
#' * `reserve_price_usd`, the lowest price allowed, in US dollars
#'
#' @family United States
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   tail(co2_california_prices())
#' })
#' options(op)
#' }
co2_california_prices <- function(refresh = FALSE) {
  found <- find_files("california", check_flag(refresh, "refresh"))
  read_california(get_files(found, found$years[1L]))
}

read_california <- function(path) {
  what <- .sources$california$what
  d <- utils::read.csv(path, check.names = FALSE, colClasses = "character", fileEncoding = "UTF-8-BOM")
  names <- c(joint_auction = "Joint Auction", quarter_year = "Quarter Year",
             settlement_price_usd = "Current Auction Settlement Price", reserve_price_usd = "Auction Reserve Price")
  at <- match(tolower(names), tolower(trimws(names(d))))
  if (anyNA(at)) {
    changed(what, paste0("There is no column ", paste(names[is.na(at)], collapse = " or "), "."), .sources$california$page)
  }
  d <- as.data.frame(lapply(d[at], trimws))
  names(d) <- names(names)
  d <- d[rowSums(d != "" & !is.na(d)) > 0L, ]
  for (col in names(d)[3:4]) d[[col]] <- suppressWarnings(as.numeric(gsub("[$,]", "", d[[col]])))
  if (nrow(d) == 0L || anyNA(d) || !all(grepl("^Q[1-4] 20[0-9]{2}$", d$quarter_year))) {
    changed(what, "Some of the auctions cannot be read.", .sources$california$page)
  }
  d <- d[order(substr(d$quarter_year, 4L, 7L), d$quarter_year), ]
  rownames(d) <- NULL
  d
}
