# What happens when a file is not there yet, or nothing can be reached.

not_found <- function(url) {
  cli::cli_abort("HTTP 404 Not Found: {url}", class = "co2_http_404")
}

eex_file <- function(dir, year, dates) {
  row <- function(d) {
    data.frame(Date = as.POSIXct(d, tz = "UTC"), `Auction Name` = "Auction",
               Contract = "T3PA", Status = "successful",
               `Auction Price EUR/tCO2` = 80, `Minimum Bid EUR/tCO2` = 50,
               `Maximum Bid EUR/tCO2` = 90, `Auction Volume tCO2` = 1000,
               check.names = FALSE)
  }
  body <- do.call(rbind, lapply(dates, row))
  text <- rbind(names(body), vapply(body, as.character, character(nrow(body))))
  banner <- matrix(" ", nrow = 5L, ncol = ncol(text))
  colnames(banner) <- colnames(text)
  writexl::write_xlsx(
    as.data.frame(rbind(banner, text)),
    file.path(dir, sprintf("emission-spot-primary-market-auction-report-%d-data.xlsx", year)),
    col_names = FALSE
  )
}

january <- function(env = parent.frame()) {
  local_mocked_bindings(
    co2_today = function() as.Date("2027-01-04"),
    co2_fetch = function(url, dest) not_found(url),
    .package = "carbondata", .env = env
  )
}

test_that("prices before the first auction of a year are last year's", {
  d <- local_cache()
  eex_file(d, 2026L, c("2026-12-14", "2026-12-11"))
  january()
  expect_message(p <- co2_euets_price(), "no auctions for 2027 yet")
  # Oldest first, although the file runs the other way.
  expect_equal(p$date, as.Date(c("2026-12-11", "2026-12-14")))
  expect_equal(p$price_eur, c(80, 80))
  # A longer range keeps the years there are.
  p <- quietly(co2_euets_price(from = "2026-12-12"))
  expect_equal(p$date, as.Date("2026-12-14"))
  # The new year alone has nothing in it.
  expect_message(p <- co2_euets_price(year = 2027), "no auctions for 2027 yet")
  expect_equal(nrow(p), 0L)
})

test_that("a price file missing for any other reason is an error", {
  local_cache()
  january()
  expect_error(quietly(co2_euets_price(year = 2026)), "404")
  # By March the first auction has been held, so the file has moved.
  local_mocked_bindings(co2_today = function() as.Date("2027-03-01"),
                        .package = "carbondata")
  expect_error(quietly(co2_euets_price()), "404")
})

test_that("RGGI gives last year's table until this year's is out", {
  d <- local_cache()
  writexl::write_xlsx(data.frame(State = "New York", Total = 1),
                      file.path(d, "rggi_2026_Allowance-Distribution.xlsx"))
  january()
  expect_message(try(co2_rggi_allowances(), silent = TRUE),
                 "not published its table for 2027, so returning 2026")
  expect_error(quietly(co2_rggi_allowances(year = 2027)), "not published")
  expect_error(quietly(co2_rggi_allowances(year = 2025)), "404")
})

test_that("files in the cache can be used without a connection", {
  d <- extract_cache()
  no_connection()
  said <- "Could not check for a newer file"
  expect_warning(suppressMessages(co2_ukets()), said)
  expect_warning(suppressMessages(co2_ukets_allocations()), said)
  expect_warning(suppressMessages(co2_vrod()), said)
  file.create(file.path(d, "offsetsdb_2026-05-01_projects-augmented.parquet"))
  file.create(file.path(d, "offsetsdb_2026-06-01_projects-augmented.parquet"))
  path <- function(...) basename(quietly(co2_offsets_db(...)))
  expect_equal(path(), "offsetsdb_2026-06-01_projects-augmented.parquet")
  expect_equal(path(date = "2026-05-15"), "offsetsdb_2026-05-01_projects-augmented.parquet")
  expect_no_warning(suppressMessages(co2_offsets_db(date = "2026-06-01")))
  # Not one dated after the day asked for, and not the other table.
  expect_error(path(date = "2026-04-01"), "Could not reach")
  expect_error(path("credits"), "Could not reach")
})

test_that("with an empty cache, or a fresh copy asked for, the error stands", {
  extract_cache()
  no_connection()
  expect_error(quietly(co2_ukets(refresh = TRUE)), "Failed to reach")
  local_cache()
  expect_error(quietly(co2_ukets()), "Failed to reach")
  expect_error(quietly(co2_ukets_allocations()), "Failed to reach")
  expect_error(quietly(co2_vrod()), "Failed to reach")
  expect_error(quietly(co2_california_prices()), "check the connection")
})

test_that("a server that asks for a long wait is not waited for", {
  wait <- function(s) httr2::response(429L, headers = list(`Retry-After` = s))
  expect_true(co2_long_wait(wait("3600")))
  expect_false(co2_long_wait(wait("5")))
  expect_false(co2_long_wait(httr2::response(503L)))
  transient <- co2_request("https://example.com")$policies$retry_is_transient
  expect_false(transient(wait("3600")))
  expect_true(transient(wait("5")))
})

test_that("a blocked World Bank page points to the page, not to an old file", {
  local_cache()
  refuse <- function(url, ...) {
    cli::cli_abort("HTTP 403 Forbidden", class = "co2_http_403")
  }
  local_mocked_bindings(co2_scrape_links = refuse, co2_fetch = refuse,
                        .package = "carbondata")
  e <- tryCatch(quietly(co2_world_bank()), error = conditionMessage)
  expect_match(e, "about-us")
  expect_no_match(e, "data_08_2025")
})

test_that("a World Bank file reads the same by path as by download", {
  d <- local_cache()
  x <- data.frame(a = "UK", b = c(rep(NA, 1400), 1:100))
  names(x) <- c("Instrument \r\nname", "Price")
  f <- file.path(d, "wb_test_2026-05.xlsx")
  writexl::write_xlsx(x, f)
  by_path <- co2_world_bank(path = f)
  expect_equal(names(by_path), c("Instrument name", "Price"))
  # Guessed from the first 1,000 rows alone, the column was read as TRUE.
  expect_equal(by_path$Price[1401:1500], 1:100)
  no_connection()
  expect_equal(quietly(co2_world_bank()), by_path)
})
