# Read a table from a workbook, as text. Publishers put notes above the headings, so the
# headings are found by one that is known: `first` is a cell of that row. `sheets` are
# patterns for the name of the sheet, the likeliest first. `page` is where the file is
# from.
read_table <- function(path, first, sheets, what, page) {
  names <- tryCatch(readxl::excel_sheets(path), error = function(e) character())
  sheet <- unlist(lapply(sheets, grep, names, ignore.case = TRUE, value = TRUE))[1L]
  if (length(sheet) == 0L || is.na(sheet)) {
    changed(what, paste0("Its sheets have new names: ", paste(names, collapse = ", "), "."), page)
  }
  d <- suppressWarnings(suppressMessages(
    readxl::read_excel(path, sheet, col_names = FALSE, col_types = "text", .name_repair = "minimal")
  ))
  d <- as.data.frame(d, stringsAsFactors = FALSE)
  top <- as.matrix(d[seq_len(min(60L, nrow(d))), , drop = FALSE])
  at <- which(rowSums(trimws(top) == first, na.rm = TRUE) > 0)
  if (length(at) == 0L) changed(what, paste0("There is no heading \"", first, "\" in the sheet ", sheet, "."), page)
  headings <- gsub("[[:space:]]+", " ", trimws(top[at[1L], ]))
  d <- d[-seq_len(at[1L]), , drop = FALSE]
  names(d) <- headings
  d <- d[!is.na(headings) & nzchar(headings)]
  d[rowSums(!is.na(d)) > 0L, , drop = FALSE]
}
