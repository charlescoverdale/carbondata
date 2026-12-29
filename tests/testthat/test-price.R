# Made-up auctions under EEX's real headings.

test_that("general allowances come without aviation and without cancelled auctions", {
  local_site()
  expect_message(p <- co2_euets_price(year = 2022), "1 auction that did not clear: 2022-03-02")
  expect_named(p, c("date", "auction_name", "contract", "status", "price_eur", "min_bid_eur", "max_bid_eur", "volume_t"))
  expect_equal(p$date, as.Date(c("2022-01-10", "2022-06-14", "2022-12-12")))
  expect_equal(p$price_eur, c(70, 80, 90))
  expect_equal(p$min_bid_eur, c(65, 75, 85))
  expect_equal(p$volume_t, c(3000, 2000, 1000))
  expect_equal(weighted.mean(p$price_eur, p$volume_t), (70 * 3000 + 80 * 2000 + 90 * 1000) / 6000)

  aviation <- quiet(co2_euets_price(year = 2022, allowance = "aviation"))
  expect_equal(aviation$price_eur, 81)
  expect_equal(aviation$contract, "EAA3")
  expect_warning(none <- co2_euets_price(year = 2026, allowance = "aviation"), "no rows")
  expect_equal(lapply(none, class), lapply(aviation, class))
})

test_that("the newest report is the default, and the ETS2 sheet is not read", {
  asked <- local_site()
  p <- quiet(co2_euets_price())
  expect_equal(p$price_eur, c(60, 61))
  expect_equal(asked(), c(EEX, sprintf(EEX_FILE, 2026)))
})

test_that("dates choose the reports and the days", {
  local_site()
  expect_equal(quiet(co2_euets_price(from = "2022-06-14", to = "2022-12-11"))$price_eur, 80)
  expect_equal(quiet(co2_euets_price(from = as.Date("2026-02-03")))$price_eur, 61)
  expect_error(co2_euets_price(from = "2021-12-01"), "start in 2022")
  expect_error(co2_euets_price(from = "2027-01-04"), "no report for 2027 yet")
  expect_error(co2_euets_price(from = "14/06/2022"), "from.*2024-06-30")
  expect_error(co2_euets_price(from = "2022-02-30"), "from")
  expect_error(co2_euets_price(to = NA), "to")
  expect_error(co2_euets_price(from = "2022-06-14", to = "2022-06-01"), "must not be after")
  expect_error(co2_euets_price(from = "2022-06-14", year = 2022), "not both")
  expect_error(co2_euets_price(year = 2016), "year.*2022 to 2026")
  expect_error(co2_euets_price(allowance = "both"), "allowance.*aviation")
})

test_that("a new product is left out with a warning, and unreadable dates stop", {
  local_site()
  alter_table(function(d) {
    d$Contract[1] <- "ETS2"
    d
  })
  expect_warning(p <- suppressMessages(co2_euets_price(year = 2022)), "Left out 1 auction.*ETS2")
  expect_equal(nrow(p), 2L)
  alter_table(function(d) {
    d$Date[2] <- "soon"
    d
  })
  expect_error(quiet(co2_euets_price(year = 2022)), class = "carbondata_changed")
})
