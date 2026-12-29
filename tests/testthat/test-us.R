# Made-up states and prices under the real headings of RGGI and California.

columns <- c("state", "year", "budget", "adjusted_budget", "sold_at_auction", "sold_from_reserve", "sold_at_fixed_price",
             "from_set_aside", "left_in_set_aside", "retired_set_aside", "retired_unsold", "retired_sold", "unsold",
             "early_reduction", "offsets")

test_that("RGGI's tables have the same columns every year, and no row of totals", {
  local_site()
  r <- quiet(co2_rggi_allowances(2024))
  expect_named(r, columns)
  expect_equal(r$state, c("Connecticut", "New York", "Vermont"))
  expect_equal(r$budget, c(1000, 6000, 100))
  expect_equal(r$adjusted_budget, c(800, 5000, 80))
  expect_equal(r$sold_from_reserve, c(90, 500, 10))
  expect_equal(r$from_set_aside, c(60, NA, 0))
  expect_true(all(is.na(r$early_reduction)))

  both <- quiet(co2_rggi_allowances(c(2024, 2009)))
  expect_named(both, columns)
  expect_equal(both$year, rep(c(2009L, 2024L), each = 3))
  old <- both[both$year == 2009, ]
  # No adjustment then, so the two budgets are the same
  expect_equal(old$adjusted_budget, old$budget)
  expect_equal(old$early_reduction, c(7, 3, 0))
  expect_equal(old$unsold, c(10, 0, 0))
  expect_equal(old$sold_at_fixed_price, c(20, NA, NA))
  expect_equal(quiet(co2_rggi_allowances()), r)
})

test_that("RGGI: wrong years and changed tables stop", {
  local_site()
  expect_error(co2_rggi_allowances(2008), "year.*2009")
  expect_error(co2_rggi_allowances("2024"), "year.*such as 2009")
  expect_error(co2_rggi_allowances(NA), "year")
  expect_error(co2_rggi_allowances(2010), "year.*2010")
  for (change in list(
    function(d) d[d$State != "Vermont", ],
    function(d) d[d$State != "Total", ],
    function(d) stats::setNames(d, sub("Sold at Auction", "Auctioned", names(d))),
    function(d) {
      d$`Sold at Auction`[1] <- "pending"
      d
    }
  )) {
    alter_table(change)
    expect_error(quiet(co2_rggi_allowances(2024)), class = "carbondata_changed")
  }
})

test_that("a new column of RGGI's is left out with a warning", {
  local_site()
  alter_table(function(d) cbind(d, "Given Away" = "1"))
  expect_warning(r <- suppressMessages(co2_rggi_allowances(2024)), "Given Away")
  expect_named(r, columns)
})

test_that("California's prices are numbers, in order of time", {
  local_site()
  p <- quiet(co2_california_prices())
  expect_equal(p, data.frame(joint_auction = c("Joint Auction 1", "Joint Auction 2"), quarter_year = c("Q4 2014", "Q1 2015"),
                             settlement_price_usd = c(10.75, 11), reserve_price_usd = c(10, 10.5)))
  expect_error(co2_california_prices(refresh = 1), "refresh")
})

test_that("California: a changed file stops", {
  top <- "Joint Auction,Quarter Year,Current Auction Settlement Price,Auction Reserve Price"
  for (text in list(sub("Current", "Average", top), top, c(top, "Joint Auction 1,Q4 2014,TBC,$10.00"),
                    c(top, "Joint Auction 1,Winter 2014,$11.00,$10.00"))) {
    local_site(stats::setNames(list(paste0(text, "\n", collapse = "")), CARB_FILE))
    expect_error(quiet(co2_california_prices()), class = "carbondata_changed")
  }
})
