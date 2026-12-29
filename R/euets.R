# EU ETS: emissions and free allocation of every account, from one file that the
# European Commission's climate department (DG CLIMA) publishes each April.

#' Emissions in the EU ETS
#'
#' The verified emissions of every power station, factory, airline and shipping company
#' in the EU Emissions Trading System, for each year since 2008.
#'
#' @section What the figures are:
#' Tonnes of CO2 equivalent, as reported by each operator and checked by an independent
#' verifier. `installation_name` is the name of an airline or a shipping company where
#' the account belongs to one.
#'
#' The system covers electricity and heat, manufacturing, aviation and, since 2024,
#' shipping, in the EU, Iceland, Liechtenstein and Norway. In 2025 that was about 37 per
#' cent of the EU's greenhouse gas emissions. Road transport, homes, farming and small
#' businesses are not in these figures.
#'
#' @section What to watch for:
#' \describe{
#'   \item{The latest year is incomplete}{The file is made about 1 April, before every
#'     operator has reported. Later files raised the last year's total by 1 to 12 per
#'     cent. Leave the last year out, or compare the accounts that reported in both
#'     years. A warning says how much is missing.}
#'   \item{The United Kingdom}{It left after 2020, so `GB` has no figures from 2021.
#'     Leave `GB` out of every year to compare years on either side. Power stations in
#'     Northern Ireland stayed in, and have the code `XI` in every year.}
#'   \item{Airlines}{`country` is the state that looks after an airline, not where it
#'     flies. Airlines cannot be compared across the years, with or without `GB`. After
#'     2020 flights from Britain no longer count. The accounts of British airlines moved to
#'     Spain, Italy and other countries with their earlier figures, but easyJet's old
#'     account, with 4.3 million tonnes in 2013, stayed under `GB`. Since 2024 more
#'     flights to and from outermost regions, such as the Canary Islands, count.}
#'   \item{Shipping}{It joined in 2024 and is left out unless you ask for it, because it
#'     breaks the series. The figures are all the emissions that a company reported.
#'     Allowances are due on only 40 per cent of them for 2024 and 70 per cent for 2025.}
#'   \item{2012 and before}{More industries and gases were added in 2013, and the
#'     Commission says that later years are not directly comparable with earlier ones.
#'     Accounts that closed before 2013 are not in the file, so totals for 2008 to 2012
#'     are too low.}
#'   \item{Switzerland}{Its own system is not included. Nor are the EU emissions of the
#'     few airlines that Switzerland looks after, about 1 million tonnes in 2025, which
#'     the Commission gives in a separate table.}
#' }
#'
#' @section Source and licence:
#' European Commission,
#' [Union Registry](https://climate.ec.europa.eu/areas-action/carbon-markets/eu-emissions-trading-system-eu-ets/union-registry_en),
#' "Verified emissions". Content owned by the EU on that website is under the
#' [Creative Commons Attribution 4.0](https://creativecommons.org/licenses/by/4.0/)
#' licence unless it says otherwise: use it freely, name the source and say what you
#' changed. See the Commission's [legal notice](https://commission.europa.eu/legal-notice_en).
#'
#' @param country Two-letter country codes, such as `c("DE", "PL")`. The default is
#'   all. `UK` and `EL` are taken as `GB` and `GR`.
#' @param year Years of emissions, from 2008. The default is all.
#' @param file_year The file to read, by its last year of data. The default is the
#'   newest. Older files show what was known at the time.
#' @param scheme `"ets1"` for power, industry and aviation, `"maritime"` for shipping,
#'   `"ets2"` for the coming system for buildings and road transport, or `"all"`. No
#'   file that the Commission offers today has any accounts of `"ets2"`. The column
#'   `scheme` keeps the parts of `"all"` apart.
#' @param refresh `TRUE` to download the file again. By default a saved copy is used
#'   for 30 days, unless the Commission publishes a new file.
#'
#' @return A data frame with one row for each account and year:
#' * `country`, `installation_id` and `installation_name`. The two together, not the
#'   number alone, identify an account.
#' * `activity`, the Commission's code: 20 burning fuels (mostly power stations), 21 oil
#'   refining, 24 iron and steel, 29 cement, 30 lime, 35 and 36 pulp and paper, 42 bulk
#'   chemicals, 10 aircraft, 50 shipping. The sheet "activity codes" of the file has all.
#' * `scheme`, as above. `"unknown"` marks a code that this version does not know. Such
#'   accounts come only with `"all"`, and a warning.
#' * `year`
#' * `verified_emissions_tco2e`, in tonnes of CO2 equivalent. `NA` for a year with no
#'   report or outside the system.
#' * `allocation_eua`, allowances received free of charge. [co2_euets_allocations()]
#'   splits them.
#'
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   poland <- co2_euets_emissions("PL", year = 2019:2024)
#'   tapply(poland$verified_emissions_tco2e, poland$year, sum, na.rm = TRUE)
#' })
#' options(op)
#' }
co2_euets_emissions <- function(country = NULL, year = NULL, file_year = NULL,
                                scheme = c("ets1", "maritime", "ets2", "all"), refresh = FALSE) {
  tab <- euets_file(country, year, file_year, scheme, refresh)
  d <- euets_long(tab, "VERIFIED_EMISSIONS", "verified_emissions_tco2e")
  # Both come from the same rows of one sheet, so match on the row. The 2023 file gives
  # twelve installations in Cyprus the same number.
  free <- euets_free(tab)
  d$allocation_eua <- free$allocation_eua[match(euets_key(d), euets_key(free))]
  out <- euets_filter(d, tab)
  warn_incomplete(d, out)
  euets_done(out, "verified_emissions_tco2e")
}

#' Free allowances in the EU ETS
#'
#' How many allowances every installation and airline in the EU Emissions Trading System
#' received free of charge, for each year since 2008. It comes from the same file as
#' [co2_euets_emissions()].
#'
#' One allowance covers one tonne of CO2 equivalent. Operators who emit more than they
#' get have to buy the rest, at auction or from others. Those who emit less can sell.
#'
#' Since 2013 the file has free allowances in three parts, and `allocation_eua` is their
#' sum. The names of the articles are from the file's own notes and refer to the
#' [EU ETS Directive](https://op.europa.eu/en/publication-detail/-/publication/1c8a1afb-f104-11ee-8e14-01aa75ed71a1/language-en),
#' here in its text of 1 March 2024.
#'
#' Three small things in the file are left out: allowances that Iceland gives to airlines
#' (56,034 for 2025), allowances of the Swiss system, and support for sustainable
#' aviation fuel, of which the 2025 file has none.
#'
#' @inheritSection co2_euets_emissions Source and licence
#' @inheritParams co2_euets_emissions
#' @param year Years, from 2008. The default is all.
#'
#' @return A data frame with one row for each account and year:
#' * `country`, `installation_id`, `installation_name`, `activity`, `scheme` and `year`,
#'   as in [co2_euets_emissions()]
#' * `allocation_eua`, all free allowances. `NA` where none were given.
#' * `allocation_existing_eua`, those for existing installations (Article 10a(1)) and for
#'   airlines
#' * `allocation_new_entrants_eua`, those from the new entrants' reserve (Article 10a(7))
#' * `allocation_art10c_eua`, those for modernising power stations (Article 10c)
#'
#' The last two are `NA` before 2013, when the file has one figure.
#'
#' @family EU ETS
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' try({
#'   free <- co2_euets_allocations("DE", year = 2013:2025)
#'   tapply(free$allocation_eua, free$year, sum, na.rm = TRUE)
#' })
#' options(op)
#' }
co2_euets_allocations <- function(country = NULL, year = NULL, file_year = NULL,
                                  scheme = c("ets1", "maritime", "ets2", "all"), refresh = FALSE) {
  tab <- euets_file(country, year, file_year, scheme, refresh)
  euets_done(euets_filter(euets_free(tab), tab), "allocation_eua")
}

# Check the arguments, then find and read the file. Returns its cells as text in `cells`,
# what identifies each row in `id`, and what was asked for.
euets_file <- function(country, year, file_year, scheme, refresh) {
  if (!is.null(country)) {
    if (!is.character(country) || length(country) == 0L || !all(grepl("^[A-Za-z]{2}$", trimws(country)))) {
      cli_abort("{.arg country} must be two-letter country codes, such as {.val {c('DE', 'PL')}}.", call = NULL)
    }
    country <- toupper(trimws(country))
    country[country == "EL"] <- "GR"
    country[country == "UK"] <- "GB"
  }
  this_year <- as.integer(format(Sys.Date(), "%Y"))
  year <- check_years(year, 2008:this_year, "year")
  scheme <- check_choice(scheme, c("ets1", "maritime", "ets2", "all"), "scheme")
  found <- find_files("euets", check_flag(refresh, "refresh"))
  file_year <- pick_years(found, file_year, "file_year", one = TRUE)
  path <- get_files(found, file_year)

  what <- "the EU ETS emissions file"
  # Reading takes several seconds, so the table that was read last is kept.
  key <- paste(path, file.mtime(path))
  cells <- .session$table[[key]]
  if (is.null(cells)) {
    cells <- read_table(path, "REGISTRY_CODE", c("^data$", "^verified_emissions"), what, .sources$euets$page)
    .session$table <- stats::setNames(list(cells), key)
  }
  need <- c("REGISTRY_CODE", "INSTALLATION_IDENTIFIER", "INSTALLATION_NAME", "IDENTIFIER_IN_REG", "MAIN_ACTIVITY_TYPE_CODE")
  absent <- setdiff(need, names(cells))
  if (length(absent) > 0L) {
    changed(what, paste0("It has no column ", paste(absent, collapse = " or "), "."), .sources$euets$page)
  }
  cells <- cells[!is.na(cells$REGISTRY_CODE) & !is.na(cells$INSTALLATION_IDENTIFIER), , drop = FALSE]
  activity <- trimws(cells$MAIN_ACTIVITY_TYPE_CODE)
  # For an aircraft operator the name is a number, and this column has the name.
  name <- cells$INSTALLATION_NAME
  air <- activity %in% "10" & !is.na(cells$IDENTIFIER_IN_REG)
  name[air] <- cells$IDENTIFIER_IN_REG[air]
  id <- data.frame(row = seq_len(nrow(cells)), country = toupper(cells$REGISTRY_CODE),
                   installation_id = cells$INSTALLATION_IDENTIFIER, installation_name = name,
                   activity = activity, scheme = euets_scheme(activity))
  if (!all(country %in% id$country)) {
    cli_abort(c("{.arg country} must be among {.val {sort(unique(id$country))}}.",
                "x" = "There is nothing for {.val {setdiff(country, id$country)}}."), call = NULL)
  }
  list(cells = cells, id = id, file_year = file_year, country = country, year = year, scheme = scheme)
}

# The Commission's activity codes: 1 to 9 and 20 to 47 are power and industry, 10
# aviation, 50 shipping, 99 what countries added themselves. 60 marked the accounts of
# ETS2 in the first issue of the 2024 file. A code outside this list is a part of the
# system that the package has not seen, so it is kept out of every total.
euets_scheme <- function(activity) {
  out <- rep("unknown", length(activity))
  out[activity %in% c(1:10, 20:47, 99)] <- "ets1"
  out[activity %in% "50"] <- "maritime"
  out[activity %in% "60"] <- "ets2"
  n <- sum(out == "unknown")
  if (n > 0L) {
    codes <- unique(activity[out == "unknown"])
    cli_warn(c("{n} account{?s} in the file {?has/have} an activity code that this version of carbondata does not know: {.val {codes}}.",
               "i" = "They come only with {.code scheme = \"all\"}, marked {.val unknown}."))
  }
  out
}

# The columns of one measure, a year in each, as one long column called `name`.
euets_long <- function(tab, measure, name, need = TRUE) {
  # One column is spelled ALLOCATION2008.
  pattern <- paste0("^", measure, "_?(20[0-9]{2})$")
  cols <- grep(pattern, names(tab$cells), value = TRUE)
  if (length(cols) == 0L && need) {
    changed("the EU ETS emissions file", paste0("It has no columns ", measure, "."), .sources$euets$page)
  }
  year <- as.integer(sub(pattern, "\\1", cols))
  cols <- cols[order(year)]
  out <- tab$id[rep(seq_len(nrow(tab$id)), length(cols)), ]
  out$year <- rep(sort(year), each = nrow(tab$id))
  out[[name]] <- as_number(unlist(tab$cells[cols], use.names = FALSE))
  out
}

# One number for each row of the file and year.
euets_key <- function(d) d$row * 10000 + d$year

# Blank cells are "n/a", or -1 up to the 2024 file. "Excluded" is a year outside the
# system.
as_number <- function(x) {
  number <- suppressWarnings(as.numeric(x))
  odd <- setdiff(tolower(trimws(x[is.na(number)])), c(NA, "", "n/a", "excluded"))
  if (length(odd) > 0L) {
    changed("the EU ETS emissions file", paste0("It has \"", odd[1L], "\" where a figure should be."), .sources$euets$page)
  }
  number[number %in% -1] <- NA
  number
}

# Free allowances: the three parts and their sum. Files up to 2016 say ALLOCATED.
euets_free <- function(tab) {
  measure <- if (any(startsWith(names(tab$cells), "ALLOCATED_"))) "ALLOCATED" else "ALLOCATION"
  d <- euets_long(tab, measure, "allocation_existing_eua")
  for (part in c("new_entrants", "art10c")) {
    words <- c(new_entrants = "RESERVE", art10c = "TRANSITIONAL")[[part]]
    more <- euets_long(tab, paste0(measure, "_", words), "value", need = FALSE)
    d[[paste0("allocation_", part, "_eua")]] <- as.numeric(more$value)[match(euets_key(d), euets_key(more))]
  }
  parts <- d[c("allocation_existing_eua", "allocation_new_entrants_eua", "allocation_art10c_eua")]
  total <- rowSums(parts, na.rm = TRUE)
  total[rowSums(!is.na(parts)) == 0L] <- NA
  cbind(d[c("row", "country", "installation_id", "installation_name", "activity", "scheme", "year")],
        allocation_eua = total, parts)
}

# The rows that were asked for, in order.
euets_filter <- function(d, tab) {
  if (!is.null(tab$year) && !all(tab$year %in% d$year)) {
    cli_abort(c("The file for {tab$file_year} has the years {min(d$year)} to {max(d$year)}.",
                "x" = "{.arg year} asks for {setdiff(tab$year, d$year)}."), call = NULL)
  }
  if (tab$scheme != "all") d <- d[d$scheme == tab$scheme, ]
  if (!is.null(tab$country)) d <- d[d$country %in% tab$country, ]
  if (!is.null(tab$year)) d <- d[d$year %in% tab$year, ]
  d[order(d$country, d$installation_id, d$year), ]
}

euets_done <- function(d, figure) {
  if (nrow(d) == 0L) {
    cli_warn("The file has no accounts that match {.arg country} and {.arg scheme}, so the result has no rows.")
  } else if (all(is.na(d[[figure]]))) {
    cli_warn(c("Every figure in the result is missing: the file has none for this choice.",
               "i" = "The United Kingdom (GB) has none after 2020, and shipping has none before 2024."))
  }
  d$row <- NULL
  rownames(d) <- NULL
  d
}

# Say how many of the accounts in a result have emissions for the year before the
# file's last one but none for the last, and how much they emitted.
warn_incomplete <- function(all, out) {
  last <- max(all$year)
  out <- out[out$year == last, ]
  earlier <- all[all$year == last - 1L, ]
  was <- earlier$verified_emissions_tco2e[match(out$row, earlier$row)]
  gone <- is.na(out$verified_emissions_tco2e) & (was > 0) %in% TRUE
  n <- sum(gone)
  if (n == 0L) return(invisible())
  tonnes <- format(round(sum(was[gone]) / 1e6, 1), nsmall = 1)
  share <- format(round(100 * sum(was[gone]) / sum(was, na.rm = TRUE), 1), nsmall = 1)
  cli_warn(c("{last} is incomplete: {n} account{?s} with emissions in {last - 1L} {cli::qty(n)}{?has/have} no figure for {last}.",
             "i" = "In {last - 1L} they emitted {tonnes} million tonnes, {share}% of the total for the accounts returned.",
             "i" = "The Commission makes the file before every operator has reported, so do not compare {last} with {last - 1L}."),
           class = "carbondata_incomplete")
  invisible()
}
