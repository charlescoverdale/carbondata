# Rows cut from the publishers' own files (see data-raw/make_test_extracts.R),
# read as a user would read them. The values were read off the files
# separately, not with the package.

test_that("the last year of the EU ETS file comes with a warning", {
  extract_cache()
  no_connection()
  expect_warning(
    e <- suppressMessages(co2_euets_emissions(country = "PL")),
    "2025 is incomplete: 2 accounts with emissions in 2024 have no figure"
  )
  # Nowa and Polaniec: 3,365,977 and 4,765,002 tonnes of 44,450,792.
  w <- tryCatch(suppressMessages(co2_euets_emissions(country = "PL")),
                warning = conditionMessage)
  expect_match(w, "8.1 million tonnes, 18.3% of the total")
  bel <- e[e$installation_id == "1", ]
  expect_equal(bel$verified_emissions_tco2e[bel$year %in% 2024:2025],
               c(27173418, 25103854))
  # One account is one account.
  expect_warning(
    suppressMessages(co2_euets_emissions(country = "DK", scheme = "maritime")),
    "1 account with emissions in 2024 has no figure"
  )
})

test_that("years before the last, and complete accounts, do not warn", {
  extract_cache()
  no_connection()
  expect_no_warning(suppressMessages(co2_euets_emissions(year = 2008:2024)))
  expect_no_warning(suppressMessages(co2_euets_emissions(country = "GR")))
  # Port Talbot left with the United Kingdom, so nothing is missing.
  expect_no_warning(suppressMessages(co2_euets_emissions(country = "GB")))
})

test_that("the list of operators is the one of April 2024", {
  extract_cache()
  no_connection()
  i <- suppressMessages(co2_euets_installations())
  expect_equal(nrow(i), 7L)
  expect_true(all(c("XI", "HR", "CY") %in% i$country))
  # The headings of the two permit columns are the wrong way round.
  wien <- i[i$installation_id == "4", ]
  expect_equal(wien$permit_status, "REVOKED")
  expect_equal(wien$permit_revoked, as.Date("2008-03-13"))
  expect_equal(i$permit_status[i$installation_id == "1"], "ACTIVE")
  expect_true(is.na(i$permit_revoked[i$installation_id == "1"]))
  # An aircraft operator is named, not numbered.
  expect_equal(i$installation_name[i$installation_id == "200103"],
               "Jetalliance Flugbetriebs GmbH")
  expect_warning(
    suppressMessages(co2_euets_installations(country = "Germany")), "Germany"
  )
  expect_error(co2_euets_installations(snapshot = "2013"))
})

test_that("a UK compliance year with no emissions yet is left out", {
  extract_cache()
  no_connection()
  u <- quietly(co2_ukets())
  # The file has columns for 2026, all empty.
  expect_equal(sort(unique(u$year)), 2021:2025)
  steel <- u[u[["Operator ID"]] == "1000627", ]
  expect_equal(as.numeric(steel[["Recorded emissions"]]),
               c(21855, 20556, 18253, 18475, 18846))
})

test_that("the two UK allocation tables are joined by installation", {
  extract_cache()
  no_connection()
  a <- quietly(co2_ukets_allocations())
  expect_false(anyDuplicated(a[["Installation ID"]]) > 0L)
  total <- function(id, year) {
    a[[paste("(C) Allocation (Total)", year)]][a[["Installation ID"]] == id]
  }
  # In both tables.
  expect_equal(total(1000172, 2026), 38725)
  expect_equal(total(1000172, 2027), 40177)
  # Only in the one for 2021 to 2026, and only in the one for 2027.
  expect_equal(total(1000155, 2021), 4441)
  expect_equal(total(1000155, 2027), NA_real_)
  expect_equal(total(1000595, 2026), NA_real_)
  expect_equal(total(1000595, 2027), 295317)
  # A total without its parts.
  x <- a[a[["Installation ID"]] == 1000476, ]
  expect_equal(x[["(C) Allocation (Total) 2026"]], 64403)
  expect_true(is.na(x[["(A) Allocation (Standard) 2026"]]))
  # Details first, then the years in order.
  years <- as.integer(sub(".* ", "", names(a)[-(1:4)]))
  expect_equal(years, rep(2021:2027, each = 3L))
})

test_that("a year in two allocation tables comes from the newer one", {
  new <- data.frame(`Installation ID` = 1:2, `Installation Name` = c("a", "b"),
                    `(C) Allocation (Total) 2027` = c(5, 6), check.names = FALSE)
  old <- data.frame(`Installation ID` = 1:2, `Installation Name` = c("x", "y"),
                    `(C) Allocation (Total) 2026` = c(3, 4),
                    `(C) Allocation (Total) 2027` = c(1, 1), check.names = FALSE)
  j <- co2_join_allocations(list(new, old))
  expect_equal(j[["(C) Allocation (Total) 2027"]], c(5, 6))
  expect_equal(j[["(C) Allocation (Total) 2026"]], c(3, 4))
  expect_equal(j[["Installation Name"]], c("a", "b"))
  old$`Installation ID` <- 1L
  expect_error(co2_join_allocations(list(new, old)), "could not be joined")
})

test_that("both names of the UK allocation file are found on the page", {
  page <- paste0(
    '<a href="https://assets.publishing.service.gov.uk/media/1/uk-ets-allocation-table-october-2026.xlsx">',
    '<a href="https://assets.publishing.service.gov.uk/media/2/UK_ETS_Allocation_Table_for_2027.xlsx">',
    '<a href="https://assets.publishing.service.gov.uk/media/3/uk-ets-aviation-allocation-table-april-2026.csv">'
  )
  d <- extract_cache()
  local_mocked_bindings(
    req_perform = function(req, ...) httr2::response(body = charToRaw(page)),
    .package = "httr2"
  )
  a <- quietly(co2_ukets_allocations())
  expect_equal(sum(grepl("Total", names(a))), 7L)
})

test_that("VROD has every registry, its totals, and no working columns", {
  extract_cache()
  no_connection()
  v <- quietly(co2_vrod())
  expect_setequal(v[["Voluntary Registry"]], c("ACR", "ART", "CAR", "GOLD", "ISO", "VCS"))
  total <- v[["Total Credits Issued"]][v[["Project ID"]] == "VCS1477"]
  expect_equal(as.numeric(total), 51010916)
  expect_false(any(grepl("hide|^\\.\\.\\.", names(v))))
  expect_error(quietly(co2_vrod(c("PROJECTS", "Archive"))), "single")
  expect_s3_class(quietly(co2_vrod("Archive")), "data.frame")
})
