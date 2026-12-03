test_that("co2_offsets_db validates kind", {
  expect_error(co2_offsets_db(kind = "invalid"))
})

test_that("co2_offsets_db validates date", {
  expect_error(co2_offsets_db(date = "not-a-date"))
})

test_that("co2_offsets_db validates max_lookback", {
  expect_error(co2_offsets_db(max_lookback = -1), "non-negative")
  expect_error(co2_offsets_db(max_lookback = "30"), "non-negative")
})

# A fake bucket for offsetsdb_snapshot(): `have` lists the dates that
# carry a snapshot, and every probe is recorded.
fake_offsetsdb <- function(have, reachable = TRUE) {
  calls <- list()
  list(
    exists = function(dates, kind) {
      calls[[length(calls) + 1L]] <<- dates
      if (!reachable) return(rep(NA, length(dates)))
      dates %in% have
    },
    calls = function() calls
  )
}

test_that("offsetsdb_snapshot stops after one round when the bucket is current", {
  b <- fake_offsetsdb(c("2026-05-31", "2026-06-01"))
  s <- offsetsdb_snapshot("projects", "2026-06-01", 180L, exists = b$exists)
  expect_identical(s, list(date = "2026-06-01", fallback = FALSE))
  expect_length(b$calls(), 1L)
  expect_identical(b$calls()[[1]][1:2], c("2026-06-01", "2026-05-31"))
})

test_that("offsetsdb_snapshot finds an isolated snapshot in a later round", {
  b <- fake_offsetsdb("2026-04-20")
  s <- offsetsdb_snapshot("credits", "2026-06-01", 180L, exists = b$exists)
  expect_identical(s, list(date = "2026-04-20", fallback = FALSE))
  expect_length(b$calls(), 2L)
})

test_that("offsetsdb_snapshot falls back to the last snapshot once the walk misses it", {
  b <- fake_offsetsdb(.offsetsdb_last_snapshot)
  s <- offsetsdb_snapshot("projects", "2026-12-03", 180L, exists = b$exists)
  expect_identical(s, list(date = .offsetsdb_last_snapshot, fallback = TRUE))
  # 181 days in rounds of thirty, then one probe for the fallback
  expect_identical(lengths(b$calls()), c(rep(30L, 6L), 1L, 1L))
})

test_that("offsetsdb_snapshot returns NULL before the first snapshot", {
  b <- fake_offsetsdb(.offsetsdb_last_snapshot)
  expect_null(offsetsdb_snapshot("projects", "2019-01-01", 30L, exists = b$exists))
})

test_that("offsetsdb_snapshot says so when the bucket cannot be reached", {
  b <- fake_offsetsdb(character(0), reachable = FALSE)
  expect_error(
    offsetsdb_snapshot("projects", "2026-12-03", 30L, exists = b$exists),
    "Could not reach"
  )
})

test_that("co2_offsets_db warns when it returns the last snapshot", {
  cache <- file.path(tempdir(), "offsetsdb-fallback-test")
  dir.create(cache, showWarnings = FALSE)
  local_mocked_bindings(
    offsetsdb_exists = function(dates, kind) dates == .offsetsdb_last_snapshot,
    co2_cache_dir = function() cache,
    co2_download = function(url, dest, ...) writeLines("stub", dest)
  )
  w <- capture_warnings(
    path <- suppressMessages(co2_offsets_db("projects", date = "2026-12-03"))
  )
  expect_match(w, "returning the last one CarbonPlan published", all = FALSE)
  expect_match(w, "185 days old", all = FALSE)
  expect_identical(basename(path), "offsetsdb_2026-06-01_projects-augmented.parquet")
  unlink(cache, recursive = TRUE)
})

test_that("co2_offsets_db live fetch returns a snapshot", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("CARBONDATA_LIVE_TESTS")),
              "Set CARBONDATA_LIVE_TESTS=1 to run live OffsetsDB tests.")
  path <- suppressWarnings(co2_offsets_db("projects"))
  expect_true(file.exists(path))
  expect_gt(file.size(path), 100000)
  snapshot <- as.Date(sub("^offsetsdb_([0-9-]{10})_.*$", "\\1", basename(path)))
  expect_gte(snapshot, as.Date(.offsetsdb_last_snapshot))
})

test_that("co2_cad_trust always errors with guidance", {
  expect_error(co2_cad_trust(), "not supported")
})

test_that("co2_vrod live fetch returns the PROJECTS sheet", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("CARBONDATA_LIVE_TESTS")),
              "Set CARBONDATA_LIVE_TESTS=1 to run live VROD tests.")
  df <- co2_vrod()
  expect_s3_class(df, "data.frame")
  # Sheet 1 is a "READ FIRST" cover sheet; reading it yielded a
  # single-column frame of prose rather than project records.
  expect_gt(ncol(df), 50L)
  expect_true("Project ID" %in% names(df))
  expect_gt(nrow(df), 10000L)
  # Columns that stay blank past readxl's default type-guessing window
  # were typed as logical and silently emptied.
  expect_false(is.logical(df[["Project Registered"]]))
  expect_gt(sum(!is.na(df[["Project Registered"]])), 0L)
  # Wrapped headers arrive with an embedded CRLF from the spreadsheet.
  expect_true("Total Credits Issued" %in% names(df))
  expect_false(any(grepl("[\r\n]", names(df))))
})

test_that("co2_vrod rejects an unknown sheet", {
  skip_on_cran()
  skip_if_offline()
  skip_if_not(nzchar(Sys.getenv("CARBONDATA_LIVE_TESTS")),
              "Set CARBONDATA_LIVE_TESTS=1 to run live VROD tests.")
  expect_error(co2_vrod(sheet = "NOT_A_SHEET"), "not found")
})
