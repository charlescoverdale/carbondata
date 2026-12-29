# Make the small files in tests/testthat/fixtures.
#
#   Rscript data-raw/test_fixtures.R <folder>
#
# The folder is a carbondata cache with the newest files of every source, the EU file for
# 2015, EEX's reports for 2022 and 2026, and RGGI's tables for 2009 and 2024. Those used
# last were saved on 28 and 29 December 2026.
#
# The EU and UK files are rows of the real ones (European Commission, CC BY 4.0; UK
# Emissions Trading Registry, Open Government Licence v3.0). The files of EEX, RGGI and
# California have the real headings and made-up figures, because their terms do not say
# that their data may be passed on.

from <- commandArgs(trailingOnly = TRUE)[1L]
to <- "tests/testthat/fixtures"
dir.create(to, showWarnings = FALSE)

cells <- function(start, sheet, n = Inf) {
  file <- list.files(from, paste0("^", start), full.names = TRUE)[1L]
  as.data.frame(suppressMessages(
    readxl::read_excel(file, sheet, col_names = FALSE, col_types = "text", n_max = n)
  ))
}
# writexl leaves out blank rows at the top, so they get a space.
put <- function(file, ...) {
  sheets <- lapply(list(...), function(d) {
    d[rowSums(!is.na(d)) == 0L, 1L] <- " "
    d
  })
  writexl::write_xlsx(sheets, file.path(to, file), col_names = FALSE)
}
heading <- function(d, cell) which(rowSums(d == cell, na.rm = TRUE) > 0L)[1L]
number <- function(x) suppressWarnings(as.numeric(x))

# --- EU: rows picked to cover each case -------------------------------------------
eu <- function(start, sheet, file, pick) {
  d <- cells(start, sheet)
  top <- heading(d, "REGISTRY_CODE")
  x <- stats::setNames(d, unlist(d[top, ]))
  put(file, `Read Me` = data.frame(a = "Rows for tests"), data = d[c(seq_len(top), unique(pick(x))), ])
}
biggest <- function(yes, by, n = 1L) {
  i <- which(yes)
  i[order(-by[i])][seq_len(min(n, length(i)))]
}
eu("euets_2025", "data", "euets_2025.xlsx", function(x) {
  at <- x$REGISTRY_CODE
  activity <- x$MAIN_ACTIVITY_TYPE_CODE
  e24 <- number(x$VERIFIED_EMISSIONS_2024)
  there <- !is.na(number(x$VERIFIED_EMISSIONS_2025))
  c(biggest(at == "PL" & there & activity == "20", e24, 2L),
    biggest(at == "PL" & !there & activity == "20", e24, 2L),
    biggest(at == "PL" & number(x$ALLOCATION_RESERVE_2024) > 0, e24),
    biggest(at == "GR" & there, e24), biggest(at == "XI" & there, e24),
    biggest(at == "GB", number(x$VERIFIED_EMISSIONS_2020)),
    biggest(activity == "10" & there, e24), biggest(activity == "50" & there, e24))
})
eu("euets_2015", 1L, "euets_2015.xlsx", function(x) {
  biggest(x$REGISTRY_CODE == "DE", number(x$VERIFIED_EMISSIONS_2015), 3L)
})

# --- UK ---------------------------------------------------------------------------
d <- cells("ukets", "Data")
x <- stats::setNames(d, unlist(d[1L, ]))
first <- function(yes) which(yes)[1L]
put("ukets.xlsx", Information = data.frame(a = "Rows for tests"), Data = d[unique(c(
  1:3,
  first(grepl("Drax Power", x$`Installation name`)),
  first(x$Regulator == "OPRED" & x$`Account status` == "CLOSED"),
  first(x$`Static surrender status 2024` == "B"),
  first(x$`Static surrender status 2024` == "C"),
  first(x$`Static surrender status 2024` == "NOT_APPLICABLE")
)), ])

# --- EEX: made-up auctions --------------------------------------------------------
eex <- function(start, sheet, days, name, contract, status, price, volume) {
  d <- cells(start, sheet, 8L)
  top <- heading(d, "Auction Name")
  d <- d[seq_len(top), 1:11]
  rows <- as.data.frame(matrix(NA_character_, length(days), 11L))
  serial <- as.numeric(as.Date(days)) - as.numeric(as.Date("1899-12-30"))
  rows[c(1:6, 11)] <- list(serial, serial + 0.4586, name, contract, status, price, volume)
  rows[7:8] <- list(ifelse(is.na(price), NA, price - 5), ifelse(is.na(price), NA, price + 5))
  names(rows) <- names(d)
  rbind(d, rows)
}
put("eex_2022.xlsx", `Primary Market Auction` = eex(
  "eex_2022", 1L, c("2022-12-12", "2022-06-15", "2022-06-14", "2022-03-02", "2022-01-10"),
  c("Auction 4. Period CAP3 EU", "EUAA Auction CAP3 EU", "Auction 4. Period DE", "Auction 4. Period CAP3 PL", "Auction 4. Period CAP3 EU"),
  c("T3PA", "EAA3", "T3PA", "T3PA", "T3PA"), c("successful", "successful", "successful", "cancelled", "successful"),
  c(90, 81, 80, NA, 70), c(1000, 400, 2000, 500, 3000)
))
put("eex_2026.xlsx",
    `EU ETS2` = data.frame(a = "Another product"),
    `EU ETS1` = eex("eex_2026", 1L, c("2026-02-03", "2026-02-02"), "Auction 4. Period CAP3 EU", "T3PA",
                    "successful", c(61, 60), c(1500, 2500)))

# --- RGGI: three made-up states, with the real headings ---------------------------
rggi <- function(start, figures) {
  d <- cells(start, 1L)
  top <- heading(d, "State")
  states <- rbind(c("Connecticut1,2", figures[[1L]]), c("New York5", figures[[2L]]), c("Vermont", figures[[3L]]))
  total <- colSums(matrix(number(states[, -1L]), 3L), na.rm = TRUE)
  rows <- as.data.frame(rbind(states, c("Total", total), NA, c("1 A note.", rep(NA, length(total)))))
  names(rows) <- names(d)
  rbind(d[seq_len(top), ], rows)
}
put("rggi_2009.xlsx", Numbers = rggi("rggi_2009", list(
  c(1000, 900, 850, 20, 30, 7, 10, 0, 50, 40, 5), c(6000, 5000, 5000, "N/A", 800, 3, 0, 0, 200, 0, 0),
  c(100, 90, 90, "N/A", 10, 0, 0, 0, 0, 0, 0)
)), Percentages = data.frame(a = "x"))
put("rggi_2024.xlsx", Number = rggi("rggi_2024", list(
  c(1000, 200, 800, 700, 90, "N/A", 60, 0, 40, 0), c(6000, 1000, 5000, 4500, 500, "N/A", "N/A", 400, 100, "N/A"),
  c(100, 20, 80, 80, 10, 0, 0, 0, 0, 0)
)), Percentage = data.frame(a = "x"))

# --- California: made-up prices ---------------------------------------------------
top <- readLines(list.files(from, "^california", full.names = TRUE)[1L], 1L)
writeLines(c(top, "Joint Auction 2,Q1 2015,$11.00 ,$10.50 ", "Joint Auction 1,Q4 2014,$10.75 ,$10.00 ", ",,,"),
           file.path(to, "california.csv"))
