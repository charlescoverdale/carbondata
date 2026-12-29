#' Prices at EU ETS auctions
#'
#' The price and the volume of every auction of EU allowances on the European Energy
#' Exchange (EEX) since 2017, in euros for an allowance of one tonne of CO2 equivalent.
#' There are several auctions a week. EEX adds each one to its report for the year.
#'
#' General allowances and aviation allowances were sold in separate auctions at separate
#' prices, so you get one or the other. EEX last sold aviation allowances in 2024.
#'
#' Until the end of 2020 the United Kingdom sold its allowances on another exchange, ICE
#' Futures Europe. Those auctions are not here, so `volume_t` does not add up to all that
#' was sold. The Commission's [report for 2020](https://op.europa.eu/en/publication-detail/-/publication/363c0cd0-363e-11ec-bd8e-01aa75ed71a1/language-en)
#' has the totals in table 3. For general allowances EEX's auctions are 11 per cent short of
#' them in 2017 and 2018 and 14 per cent short in 2020. For aviation allowances they are 15
#' per cent short in 2017 and 2018 and 22 per cent short in 2020. In 2019 nothing is missing.
#'
#' Sometimes an auction is cancelled, for example when the bids are too low. It has no
#' price and nothing is sold, so it is left out, and a message gives its date.
#'
#' These are prices at auction, not on the market between auctions. For 2012 to 2016 EEX
#' has a zip file on its [auctions page](https://www.eex.com/en/markets/environmentals/eu-ets1-eu-ets2-auctions/eu-ets1-auctions).
#'
#' @section Source and licence:
#' EEX, [Emission Spot Primary Market Auction Report](https://public.eex-group.com/eex/eua-auction-report/).
#' EU law has EEX publish the results of its auctions ([Regulation 2023/2830](https://op.europa.eu/en/publication-detail/-/publication/327b30d8-9ed9-11ee-b164-01aa75ed71a1/language-en),
#' Articles 51 and 52), but the reports are not open data. The [disclaimer](https://www.eex.com/en/disclaimer)
#' on EEX's website allows one copy for personal, non-commercial use. It asks for EEX's
#' written approval before content is used commercially, published or passed on. The
#' function downloads the reports from EEX to your own computer. Ask EEX before you do
#' more with them.
#'
#' @param from,to The first and the last day, as a date or text such as `"2024-06-30"`.
#'   With `to` alone the result starts in 2017.
#' @param year One or more years, from 2017, in place of `from` and `to`. With none of
#'   the three you get the newest report. In January that can be the one for last year.
#' @param allowance `"general"` or `"aviation"`.
#' @param refresh `TRUE` to download the reports again. By default the report for the
#'   present year is saved for a day, and those for earlier years for good.
#'
#' @return A data frame with one row for each auction, the oldest first:
#' * `date`
#' * `auction_name`, which says who sold: the countries that auction together (EU),
#'   Germany (DE), Poland (PL), or the United Kingdom for Northern Ireland (NIR)
#' * `contract`, EEX's code: `T3PA` for general allowances, `EAA3` for aviation
#' * `status`: `"successful"`, or `NA` before 2020, when the report does not say
#' * `price_eur`, the price that all winning bidders paid, in euros for each tonne
#' * `min_bid_eur` and `max_bid_eur`, the lowest and the highest bid
#' * `volume_t`, allowances sold, in tonnes of CO2 equivalent
#'
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   prices <- co2_euets_price(year = 2025)
#'   weighted.mean(prices$price_eur, prices$volume_t)
#' })
#' options(op)
#' }
co2_euets_price <- function(from = NULL, to = NULL, year = NULL,
                            allowance = c("general", "aviation"), refresh = FALSE) {
  from <- check_date(from, "from")
  to <- check_date(to, "to")
  allowance <- check_choice(allowance, c("general", "aviation"), "allowance")
  by_date <- !is.null(from) || !is.null(to)
  if (by_date && !is.null(year)) cli_abort("Give {.arg year}, or {.arg from} and {.arg to}, but not both.", call = NULL)
  if (!is.null(from) && !is.null(to) && from > to) cli_abort("{.arg from} ({from}) must not be after {.arg to} ({to}).", call = NULL)

  found <- find_files("eex", check_flag(refresh, "refresh"))
  if (by_date) {
    year <- euets_price_years(found, from, to)
  } else {
    year <- pick_years(found, year, "year")
  }
  paths <- get_files(found, year)
  d <- do.call(rbind, lapply(names(paths), function(y) read_eex(paths[[y]], y)))

  code <- c(general = "T3PA", aviation = "EAA3")[[allowance]]
  new <- setdiff(d$contract, c("T3PA", "EAA3"))
  if (length(new) > 0L) {
    cli_warn(c("Left out {sum(d$contract %in% new)} auction{?s} of a product that this version of carbondata does not know: {.val {new}}."))
  }
  d <- d[d$contract %in% code, ]
  if (!is.null(from)) d <- d[d$date >= from, ]
  if (!is.null(to)) d <- d[d$date <= to, ]
  failed <- is.na(d$price_eur) | !(is.na(d$status) | tolower(d$status) == "successful")
  if (any(failed)) {
    cli_inform(c("i" = "Left out {sum(failed)} auction{?s} that did not clear: {format(sort(d$date[failed]))}."))
  }
  d <- d[!failed, ]
  d <- d[order(d$date), ]
  rownames(d) <- NULL
  if (nrow(d) == 0L) cli_warn("EEX's reports have no auctions of {allowance} allowances for this choice, so the result has no rows.")
  d
}

# The years whose reports cover the days asked for.
euets_price_years <- function(found, from, to) {
  number <- function(day) as.integer(format(day, "%Y"))
  first <- min(found$years)
  wanted <- seq(if (is.null(from)) first else number(from), max(if (is.null(to)) max(found$years) else number(to), number(from %||% to)))
  if (min(wanted) < first && is.null(found$problem)) {
    cli_abort(c("EEX's reports start in {first}.",
                "i" = "{.url https://www.eex.com/en/markets/environmentals/eu-ets1-eu-ets2-auctions/eu-ets1-auctions} has a zip file with the years from 2012."), call = NULL)
  }
  # The report for a new year appears after its first auction, in January.
  years <- wanted[wanted <= max(found$years)]
  if (length(years) == 0L) {
    if (!is.null(found$problem)) stop(found$problem)
    cli_abort(c("EEX has no report for {min(wanted)} yet.", "i" = "The newest is for {max(found$years)}."), call = NULL)
  }
  pick_years(found, years, "from")
}

read_eex <- function(path, year) {
  what <- paste("EEX's auction report for", year)
  # The first sheet name is from 2026. A sheet for ETS2 would be another product.
  d <- read_table(path, "Auction Name", c("ETS ?1", "^Primary Market Auction"), what, .sources$eex$page)
  # Headings end in the unit, so they are known by how they start.
  column <- function(start, need = TRUE) {
    hit <- names(d)[startsWith(names(d), start)]
    if (length(hit) > 0L) return(d[[hit[1L]]])
    if (need) changed(what, paste0("It has no column ", start, "."), .sources$eex$page)
    rep(NA_character_, nrow(d))
  }
  number <- function(x) suppressWarnings(as.numeric(x))
  out <- data.frame(
    date = as.Date(floor(number(column("Date"))), origin = "1899-12-30"),
    auction_name = trimws(column("Auction Name")),
    contract = trimws(column("Contract")),
    status = column("Status", need = FALSE),
    price_eur = number(column("Auction Price")),
    min_bid_eur = number(column("Minimum Bid")),
    max_bid_eur = number(column("Maximum Bid")),
    volume_t = number(column("Auction Volume"))
  )
  out <- out[!is.na(out$auction_name) & !is.na(out$contract), ]
  if (nrow(out) == 0L || anyNA(out$date) || any(format(out$date, "%Y") != year)) {
    changed(what, "Its dates cannot be read.", .sources$eex$page)
  }
  out
}
