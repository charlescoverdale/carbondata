# Cut a few rows out of the publishers' own files for the offline tests, so
# that the tests see real layouts and real values.
#
#   Rscript data-raw/make_test_extracts.R <folder with the files>
#
# The folder is a carbondata cache holding the files named below, all
# downloaded on 27 December 2026. Cells are kept as the text in the file.
# Sources and terms: DG CLIMA (CC BY 4.0), DESNZ and the UK Emissions Trading
# Registry (Open Government Licence v3.0), Berkeley Carbon Trading Project
# (CC BY 4.0). ICAP, WCPD, and ECP data are not included, because their
# licences do not allow it.

from <- commandArgs(trailingOnly = TRUE)[1L]
to <- "tests/testthat/extracts"
dir.create(to, showWarnings = FALSE, recursive = TRUE)

cells <- function(file, ...) {
  as.data.frame(suppressMessages(readxl::read_excel(
    file.path(from, file), col_names = FALSE, col_types = "text", ...
  )))
}
# writexl drops blank leading rows on reading back, so blank banner rows get
# a space.
put <- function(sheets, file) {
  sheets <- lapply(sheets, function(d) {
    blank <- rowSums(!is.na(d)) == 0
    d[blank, 1L] <- " "
    d
  })
  writexl::write_xlsx(sheets, file.path(to, file), col_names = FALSE)
}

# --- EU ETS emissions: installations picked to cover each case ---
x <- cells("verified_emissions_2025_en.xlsx", sheet = "data")
head <- which(x[[1L]] == "REGISTRY_CODE")
names(x) <- make.unique(as.character(unlist(x[head, ])))
num <- function(v) suppressWarnings(as.numeric(v))
e24 <- num(x$VERIFIED_EMISSIONS_2024)
e25 <- num(x$VERIFIED_EMISSIONS_2025)
first <- function(cond, by = e24, n = 1L) {
  i <- which(cond)
  i[order(-by[i])][seq_len(min(n, length(i)))]
}
code <- x$REGISTRY_CODE
act <- x$MAIN_ACTIVITY_TYPE_CODE
rows <- unique(c(
  first(code == "PL" & !is.na(e25) & act == "20", n = 2L),  # reported both years
  first(code == "PL" & is.na(e25) & act == "20", n = 2L),   # 2025 still missing
  first(code == "DK" & is.na(e25)),
  first(code == "GR" & !is.na(e25)),
  first(code == "XI" & !is.na(e25)),
  first(code == "GB", by = num(x$VERIFIED_EMISSIONS_2020)), # left after 2020
  first(act == "10" & !is.na(e25)),                         # aircraft operator
  first(act == "50" & !is.na(e25))                          # shipping company
))
put(list(`Read Me` = data.frame("Extract for tests"),
         data = x[c(seq_len(head), rows), ]),
    "verified_emissions_2025_en.xlsx")

# --- EU ETS list of operators ---
x <- cells("policy_ets_registry_operators_ets_en.xlsx")
pick <- c(1L, 2L, 5L,
          which(x[[4L]] == "XI")[1:2],
          which(x[[4L]] == "HR")[1L],
          which(x[[7L]] == "Aircraft operator")[1L],
          which(x[[7L]] == "Maritime operator holding")[1L])
put(list(data = x[pick, ]), "policy_ets_registry_operators_ets_en.xlsx")

# --- UK ETS compliance report ---
x <- cells("UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx", sheet = "Data")
pick <- c(1:4, which(grepl("Drax Power", x[[7L]]) | grepl("Drax Power", x[[2L]]))[1L])
put(list(Information = data.frame("Extract for tests"), Data = x[pick, ]),
    "UK_ETS_Compliance_Report_Emissions_Surrenders_2026.xlsx")

# --- UK ETS allocation tables: two that cover different years ---
old <- cells("uk-ets-allocation-table-october-2026.xlsx")
new <- cells("UK_ETS_Allocation_Table_for_2027.xlsx")
both <- intersect(old[[2L]][-1L], new[[2L]][-1L])
starred <- new[[2L]][grepl("*", new[[3L]], fixed = TRUE)][1L]
unsplit <- old[[2L]][is.na(old[[20L]])][1L]
ids <- unique(c(both[1:2], starred, unsplit,
                setdiff(old[[2L]][-1L], new[[2L]])[1L],
                setdiff(new[[2L]][-1L], old[[2L]])[1L]))
number <- function(d) {
  # The files hold numbers, so write numbers.
  out <- d[-1L, ]
  out[-c(1L, 3L, 4L)] <- lapply(out[-c(1L, 3L, 4L)], num)
  stats::setNames(out, unlist(d[1L, ]))
}
for (f in list(list(old, "uk-ets-allocation-table-october-2026.xlsx"),
               list(new, "UK_ETS_Allocation_Table_for_2027.xlsx"))) {
  d <- f[[1L]]
  d <- d[c(1L, which(d[[2L]] %in% ids)), ]
  writexl::write_xlsx(list(Sheet1 = number(d)), file.path(to, f[[2L]]))
}

# --- VROD: the projects with the most credits, one from each registry ---
vrod <- list.files(from, "^vrod_.*xlsx$")
x <- cells(vrod, sheet = "PROJECTS")
head <- which(x[[1L]] == "Project ID")
total <- num(x[[16L]])
total[seq_len(head)] <- NA
rows <- vapply(c("ACR", "ART", "CAR", "GOLD", "ISO", "VCS"), function(r) {
  i <- which(x[[3L]] == r)
  i[which.max(total[i])]
}, 0L)
put(list(`READ FIRST` = data.frame("Extract for tests"),
         PROJECTS = x[c(seq_len(head), rows), ],
         Archive = cells(vrod, sheet = "Archive", n_max = 4L)),
    vrod)
