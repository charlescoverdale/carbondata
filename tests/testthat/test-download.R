test_that("a saved file is used until it is old, and then only fetched once more", {
  asked <- local_site()
  quiet(co2_california_prices())
  quiet(co2_california_prices())
  expect_equal(asked(), c(CARB, CARB_FILE))
  make_old()
  asked <- serve()
  quiet(co2_california_prices())
  expect_equal(asked(), c(CARB, CARB_FILE))
  asked <- serve()
  quiet(co2_california_prices(refresh = TRUE))
  expect_equal(asked(), c(CARB, CARB_FILE))
})

test_that("a new file on the page is found the same day", {
  local_site()
  quiet(co2_rggi_allowances())
  newer <- sprintf(RGGI_FILE, 2025)
  asked <- serve(stats::setNames(list(page(sprintf(RGGI_FILE, c(2009, 2025, 2024))), fixture("rggi_2024.xlsx")), c(RGGI, newer)))
  expect_equal(unique(quiet(co2_rggi_allowances())$year), 2025L)
  expect_equal(asked(), c(RGGI, newer))
})

test_that("EEX's report for a year that is over is kept for good", {
  local_site()
  quiet(co2_euets_price(year = 2022))
  make_old(400)
  # Saved after the end of 2022, so it is final
  asked <- serve()
  quiet(co2_euets_price(year = 2022))
  expect_equal(asked(), EEX)
})

test_that("without a connection the saved copy is used, with a warning that gives its date", {
  local_site()
  before <- quiet(co2_euets_emissions("PL"))
  make_old(3)
  unplug()
  day <- format(Sys.Date() - 3, "%Y-%m-%d")
  expect_warning(expect_warning(now <- co2_euets_emissions("PL"), day, class = "carbondata_old_copy"),
                 class = "carbondata_incomplete")
  expect_equal(now, before)
  # The saved copy is not what was asked for here, so these stop
  expect_error(co2_euets_emissions(refresh = TRUE), "no new copy")
  expect_error(co2_euets_emissions(file_year = 2015), class = "carbondata_down")
})

test_that("without a connection or a saved copy every function stops and says why", {
  withr::local_options(carbondata.cache_dir = withr::local_tempdir())
  unplug()
  for (f in list(co2_euets_emissions, co2_euets_allocations, co2_euets_price, co2_ukets, co2_rggi_allowances, co2_california_prices)) {
    expect_error(f(), "Could not get.*Could not resolve host", class = "carbondata_down")
  }
  expect_length(saved(), 0L)
})

test_that("an error page, a cut file, a missing file or a page without links is not data", {
  half <- fixture("euets_2025.xlsx")[1:4000]
  cases <- list(
    list(EU, 503, "carbondata_down"), list(EU, 429, "carbondata_down"), list(EU, page("/nothing"), "carbondata_changed"), list(EU, NULL, "carbondata_changed"),
    list(EU, raw(0), "carbondata_changed"),
    list(EU_FILE, 403, "carbondata_down"), list(EU_FILE, NULL, "carbondata_missing"),
    list(EU_FILE, "<html>We are busy</html>", "carbondata_changed"), list(EU_FILE, half, "carbondata_changed")
  )
  for (case in cases) {
    local_site(stats::setNames(case[2], case[[1]]))
    expect_error(quiet(co2_euets_emissions()), class = case[[3]])
    expect_length(saved(), 0L)
  }
})

test_that("when one of several files fails the saved copy stands in for it alone", {
  local_site()
  quiet(co2_rggi_allowances(c(2009, 2024)))
  make_old()
  asked <- serve(stats::setNames(list(NULL), sprintf(RGGI_FILE, 2009)))
  expect_warning(r <- suppressMessages(co2_rggi_allowances(c(2009, 2024))), "no such file", class = "carbondata_old_copy")
  expect_equal(nrow(r), 6L)
  expect_true(sprintf(RGGI_FILE, 2024) %in% asked())
})

test_that("only carbondata's own files are deleted", {
  local_site()
  quiet(co2_california_prices())
  old <- file.path(getOption("carbondata.cache_dir"), c("verified_emissions_2024_en.xlsx", "icap_prices.json", "my_prices.csv"))
  file.create(old)
  expect_message(expect_message(co2_clear_cache(), "Deleted 3 saved files"), "Left 1 other file")
  expect_equal(basename(saved()), "my_prices.csv")
  withr::local_options(carbondata.cache_dir = NA)
  expect_error(co2_clear_cache(), "carbondata.cache_dir")
})
