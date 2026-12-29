# Against the real websites: one figure that will not change for each function that
# downloads, and a check that its newest data are not old. Run once a week by
# .github/workflows/live-data.yaml. By hand, about 20 requests and 10 MB:
#   LIVE_CHECKS=true Rscript -e 'testthat::test_local(".", filter = "live")'

live <- function() Sys.getenv("LIVE_CHECKS") == "true"
# Forget the made-up addresses that the other tests leave behind
rm(list = ls(.session), envir = .session)

test_that("EU emissions and free allowances give the known totals, and the newest file is there", {
  skip_if(!live())
  e <- quiet(co2_euets_emissions())
  # The Commission's file: 1,150.2 million tonnes in 2023, and 1,046.0 million free
  # allowances in 2013
  expect_equal(sum(e$verified_emissions_tco2e[e$year == 2023], na.rm = TRUE) / 1e6, 1150.2, tolerance = 0.005)
  a <- quiet(co2_euets_allocations(year = 2013))
  expect_equal(sum(a$allocation_eua, na.rm = TRUE) / 1e6, 1046.0, tolerance = 0.005)
  # The file for a year comes out in April of the next
  expect_gte(max(e$year), as.integer(format(Sys.Date() - 150, "%Y")) - 1L)
})

test_that("the first and the newest of EEX's reports can be read", {
  skip_if(!live())
  p <- quiet(co2_euets_price(year = 2017))
  expect_equal(nrow(p), 201L)
  # EEX does not allow its prices to be passed on, so none is written down here
  expect_true(all(p$price_eur >= p$min_bid_eur & p$price_eur <= p$max_bid_eur))
  # No auctions from mid-December to early January
  expect_gt(max(quiet(co2_euets_price())$date), Sys.Date() - 45)
  # The last aviation auctions
  expect_equal(nrow(quiet(co2_euets_price(year = 2024, allowance = "aviation"))), 8L)
})

test_that("UK emissions give the known total, and the newest year is there", {
  skip_if(!live())
  u <- quiet(co2_ukets())
  expect_equal(sum(u$verified_emissions_tco2e[u$year == 2021], na.rm = TRUE) / 1e6, 107.87, tolerance = 0.005)
  # Reports are due by the end of April
  expect_gte(max(u$year), as.integer(format(Sys.Date() - 200, "%Y")) - 1L)
})

test_that("RGGI's states add up to the caps on its website, and this year's table is there", {
  skip_if(!live())
  r <- quiet(co2_rggi_allowances(c(2009, 2014)))
  expect_equal(sum(r$budget[r$year == 2014]), 91000000)
  expect_equal(sum(r$adjusted_budget[r$year == 2014]), 82792336)
  expect_gte(quiet(co2_rggi_allowances())$year[1], as.integer(format(Sys.Date() - 150, "%Y")))
})

test_that("California's prices start in 2014 and are never below the lowest allowed, and the newest auction is there", {
  skip_if(!live())
  p <- quiet(co2_california_prices())
  # CARB asks people not to copy its data to another website, so no price is written here
  expect_equal(p$quarter_year[1], "Q4 2014")
  expect_true(all(p$settlement_price_usd >= p$reserve_price_usd & p$reserve_price_usd > 5))
  last <- p$quarter_year[nrow(p)]
  last_quarter <- as.Date(sprintf("%s-%02d-01", substr(last, 4, 7), 3 * as.integer(substr(last, 2, 2)) - 2))
  expect_gt(last_quarter, Sys.Date() - 240)
})
