# Shared by several test files.

quietly <- function(expr) suppressWarnings(suppressMessages(expr))

# Point the cache at an empty folder of its own for one test.
local_cache <- function(env = parent.frame()) {
  d <- tempfile("co2_audit_")
  dir.create(d)
  op <- options(carbondata.cache_dir = d)
  # Undo the latest change first, or a test that calls this twice leaves the
  # first folder set.
  do.call(on.exit, list(bquote(options(.(op))), add = TRUE, after = FALSE),
          envir = env)
  d
}

# Write rows of text as sheets of a workbook, without a header of its own.
write_sheets <- function(path, ...) {
  sheets <- lapply(list(...), function(rows) {
    n <- max(lengths(rows))
    as.data.frame(do.call(rbind, lapply(rows, function(r) c(r, rep(NA, n - length(r))))))
  })
  writexl::write_xlsx(sheets, path, col_names = FALSE)
}

offline <- function(req) stop("Could not resolve host")

# A cache holding the extracts cut from the publishers' files by
# data-raw/make_test_extracts.R, for one test.
extract_cache <- function(env = parent.frame()) {
  d <- local_cache(env)
  file.copy(list.files(test_path("extracts"), full.names = TRUE), d,
            copy.date = FALSE)
  d
}

# Make every request fail as if there were no connection.
no_connection <- function(env = parent.frame()) {
  local_mocked_bindings(
    req_perform = function(req, ...) stop("Could not resolve host"),
    req_perform_parallel = function(reqs, ...) lapply(reqs, function(r) {
      simpleError("Could not resolve host")
    }),
    .package = "httr2", .env = env
  )
}
