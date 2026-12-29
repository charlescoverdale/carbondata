# The figures are those of the registry's own report for the same accounts.

test_that("the UK report comes as one row for each account and year", {
  local_site()
  u <- quiet(co2_ukets())
  expect_named(u, c("regulator", "account_holder", "account_type", "account_status", "operator_id", "permit_id",
                    "installation_name", "first_year", "last_year", "nace", "nace_description", "year",
                    "verified_emissions_tco2e", "excluded", "surrender_status", "cumulative_emissions_tco2e",
                    "cumulative_surrenders"))
  expect_equal(nrow(u), 7L * 5L)
  drax <- u[u$installation_name %in% "Drax Power Station", ]
  expect_equal(drax$year, 2021:2025)
  expect_equal(drax$verified_emissions_tco2e, c(504508, 122961, 51445, 65407, 62949))
  expect_equal(sum(drax$verified_emissions_tco2e), drax$cumulative_emissions_tco2e[1])
  expect_equal(drax$surrender_status, rep("A", 5))
})

test_that("EXCLUDED is a column of its own, and a blank is missing", {
  local_site()
  u <- quiet(co2_ukets())
  airline <- u[u$account_holder == "ABSOLUTE JET LTD", ]
  expect_equal(airline$excluded, c(FALSE, TRUE, TRUE, TRUE, TRUE))
  expect_equal(airline$verified_emissions_tco2e, c(71, NA, NA, NA, NA))
  expect_equal(airline$surrender_status, rep("B", 5))
  closed <- u[u$account_status == "CLOSED", ]
  expect_equal(closed$last_year[1], 2022L)
  expect_equal(closed$verified_emissions_tco2e, c(73364, 12792, NA, NA, NA))
  expect_false(any(closed$excluded))
})

test_that("the report is found on another page of the registry when it moves", {
  local_site(stats::setNames(list(page("/none"), page(UK_FILE)), c(UK, UK_4)))
  expect_equal(nrow(quiet(co2_ukets())), 35L)
})

test_that("a changed report stops, and so does a wrong argument", {
  local_site()
  expect_error(co2_ukets(refresh = NA), "refresh")
  for (change in list(
    function(d) stats::setNames(d, sub("Recorded emissions", "Emissions", names(d))),
    function(d) d[names(d) != "Regulator"],
    function(d) {
      d$`Recorded emissions 2023`[1] <- "PENDING"
      d
    }
  )) {
    alter_table(change)
    expect_error(quiet(co2_ukets()), class = "carbondata_changed")
  }
})
