# EU ETS compliance status and cumulative surrendered units

Returns cumulative total surrendered allowances per installation,
compliance code, and account closure date. Per-year surrender events are
only in the registry's list of transactions, which this package does not
read.

## Usage

``` r
co2_euets_surrendered(country = NULL, file_year = NULL, refresh = FALSE)
```

## Arguments

- country:

  Optional two-letter registry codes. `EL` and `UK` are accepted for
  `GR` and `GB`.

- file_year:

  Compliance year of the file. Default is the latest available.

- refresh:

  Re-download? Default `FALSE`. The cached copy is refreshed
  automatically when it is more than 30 days old.

## Value

A data frame with `country`, `installation_id`, `installation_name`,
`compliance_code`, `compliance_status`, `total_verified_emissions`,
`total_surrendered_allowances`, `year_of_first_emissions`,
`year_of_last_emissions`, `account_closure`, `compliance_year`,
`activity`, and `scheme`. `compliance_status` puts the code in words:
`"compliant"` (A, surrendered allowances cover verified emissions),
`"not compliant"` (B, they do not), `"emissions not reported"` (C),
`"excluded"`, or `"not calculated"`. `compliance_year` is the latest
year the code was calculated for. For aircraft operators this file gives
only a number in `installation_name`;
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
has the name.

## Details

The totals run over one trading period, from its first year to the file
year: from 2021 in files for 2021 onwards, from 2013 in files for 2015
to 2020, and 2008 to 2012 in the 2012 file, whose surrendered total also
counts international credits.

Shipping companies are included from 2024 (`scheme` is `"maritime"`).
Their emissions are given in full although only part had to be covered
by allowances, so the two totals should not be compared for them. For
aircraft operators the surrendered total also covers flights under the
linked Swiss ETS, whose emissions are not in `total_verified_emissions`,
so it can be higher without any over-surrender.

## See also

Other EU ETS:
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
[`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md),
[`co2_euets_installations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_installations.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  comp <- co2_euets_surrendered(country = "FR")
})
#> ℹ Downloading DG CLIMA compliance file for 2025...
options(op)
# }
```
