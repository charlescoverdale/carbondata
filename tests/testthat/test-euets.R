# The figures are those of the Commission's own file for the same accounts.

test_that("emissions come as one row for each account and year", {
  local_site()
  e <- quiet(co2_euets_emissions())
  expect_named(e, c("country", "installation_id", "installation_name", "activity", "scheme", "year",
                    "verified_emissions_tco2e", "allocation_eua"))
  expect_equal(range(e$year), c(2008L, 2025L))
  expect_false(anyDuplicated(e[c("country", "installation_id", "year")]) > 0)
  plant <- e[e$country == "PL" & e$installation_id == "1", ]
  expect_equal(plant$verified_emissions_tco2e[plant$year %in% c(2020, 2024, 2025)], c(30088805, 27173418, 25103854))
  expect_equal(plant$allocation_eua[plant$year == 2024], 17340)
  # An airline's own name, not its number
  expect_false(any(grepl("^[0-9]+$", e$installation_name)))
})

test_that("shipping is apart from power and industry", {
  local_site()
  expect_false("50" %in% quiet(co2_euets_emissions())$activity)
  ships <- quiet(co2_euets_emissions(scheme = "maritime"))
  expect_equal(ships$verified_emissions_tco2e[ships$year %in% 2023:2025], c(NA, 1835345, 1671050))
  expect_setequal(quiet(co2_euets_emissions(scheme = "all"))$scheme, c("ets1", "maritime"))
})

test_that("Great Britain stops after 2020 and Northern Ireland goes on", {
  local_site()
  gb <- quiet(co2_euets_emissions("UK"))
  expect_equal(gb$verified_emissions_tco2e[gb$year == 2020], 6069842)
  expect_true(all(is.na(gb$verified_emissions_tco2e[gb$year > 2020])))
  xi <- quiet(co2_euets_emissions("xi", year = 2025))
  expect_equal(xi$verified_emissions_tco2e, 524083)
  expect_warning(co2_euets_emissions("GB", year = 2023), "Every figure in the result is missing")
})

test_that("a warning says how much of the last year is missing", {
  local_site()
  # Two of the five Polish plants have not reported for 2025.
  e <- NULL
  w <- expect_warning(e <- co2_euets_emissions("PL"), class = "carbondata_incomplete")
  gone <- is.na(e$verified_emissions_tco2e[e$year == 2025])
  was <- e$verified_emissions_tco2e[e$year == 2024]
  expect_match(conditionMessage(w), sprintf("%d accounts", sum(gone & was > 0)))
  expect_match(conditionMessage(w), sprintf("%.1f million tonnes, %.1f%%", sum(was[gone]) / 1e6, 100 * sum(was[gone]) / sum(was)))
  expect_no_warning(co2_euets_emissions("PL", year = 2024))
})

test_that("free allowances add up from their parts", {
  local_site()
  a <- quiet(co2_euets_allocations(c("GB", "PL")))
  expect_named(a, c("country", "installation_id", "installation_name", "activity", "scheme", "year", "allocation_eua",
                    "allocation_existing_eua", "allocation_new_entrants_eua", "allocation_art10c_eua"))
  steel <- a[a$country == "GB" & a$year == 2020, ]
  expect_equal(steel$allocation_existing_eua, 5416917)
  expect_equal(steel$allocation_new_entrants_eua, 661235)
  expect_equal(steel$allocation_eua, 5416917 + 661235)
  # One figure before 2013, and nothing at all once the country has left
  expect_true(all(is.na(a$allocation_new_entrants_eua[a$year < 2013])))
  expect_true(all(is.na(a$allocation_eua[a$country == "GB" & a$year > 2020])))
})

test_that("an older file reads the same way, with its own headings", {
  local_site()
  e <- quiet(co2_euets_emissions(file_year = 2015, year = 2015))
  expect_equal(e$verified_emissions_tco2e[e$installation_id == "1606"], 32069617)
  expect_equal(e$allocation_eua[e$installation_id == "1649"], 18910 + 90966)
  a <- quiet(co2_euets_allocations(file_year = 2015, year = 2015))
  expect_equal(a$allocation_new_entrants_eua[a$installation_id == "1649"], 90966)
})

test_that("wrong arguments stop with what is allowed", {
  asked <- local_site()
  for (f in list(co2_euets_emissions, co2_euets_allocations)) {
    expect_error(f("Germany"), "country.*two-letter")
    expect_error(f(NA), "country")
    expect_error(f(character()), "country")
    expect_error(f(year = 2007), "year.*2008")
    expect_error(f(year = "2020"), "year.*2008")
    expect_error(f(year = NA_real_), "year")
    expect_error(f(year = 2020.5), "year")
    expect_error(f(scheme = "ets3"), "scheme.*maritime")
    expect_error(f(scheme = NA), "scheme")
    expect_error(f(refresh = "yes"), "refresh")
  }
  # None of them needed the internet
  expect_length(asked(), 0L)
  expect_error(co2_euets_emissions(file_year = 2010), "file_year.*2015 to 2025")
  expect_error(co2_euets_emissions(file_year = c(2015, 2025)), "file_year.*one year")
  expect_error(quiet(co2_euets_emissions("CH")), "CH")
  expect_error(quiet(co2_euets_emissions(year = 2020, file_year = 2015)), "2008 to 2015.*2020")
})

test_that("a changed file stops, and a new kind of account stays out of the totals", {
  local_site()
  alter_table(function(d) {
    d$MAIN_ACTIVITY_TYPE_CODE[1] <- "77"
    d
  })
  expect_warning(expect_warning(e <- co2_euets_emissions("PL"), "77"), class = "carbondata_incomplete")
  expect_false("1" %in% e$installation_id)
  expect_true("unknown" %in% quiet(co2_euets_emissions("PL", scheme = "all"))$scheme)

  for (change in list(
    function(d) stats::setNames(d, sub("VERIFIED", "REPORTED", names(d))),
    function(d) d[names(d) != "REGISTRY_CODE"],
    function(d) {
      d$VERIFIED_EMISSIONS_2020[2] <- "about 5000"
      d
    }
  )) {
    forget()
    alter_table(change)
    expect_error(quiet(co2_euets_emissions()), class = "carbondata_changed")
  }
})
