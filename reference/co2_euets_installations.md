# EU ETS list of operators

Returns the Union Registry's list of operators, with the account holder,
activity, permit, and address of each. The latest list DG CLIMA
publishes is dated April 2024 and holds 15,107 installations and
shipping companies and 1,287 aircraft operators, those whose permits
have been revoked included. Operators added since are missing: the
identifiers returned by
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md)
come from the latest annual file.

## Usage

``` r
co2_euets_installations(
  country = NULL,
  snapshot = c("2024", "2012"),
  refresh = FALSE
)
```

## Arguments

- country:

  Optional two-letter registry codes. `EL` and `UK` are accepted for
  `GR` and `GB`.

- snapshot:

  `"2024"` (default) for the list of April 2024, or `"2012"` for the one
  of 28 August 2012. The older list has stationary installations only,
  but includes the United Kingdom, which the 2024 list does not
  (Northern Ireland's power stations are there under `XI`).

- refresh:

  Re-download? Default `FALSE`.

## Value

A data frame with `country`, `installation_id`, `installation_name`,
`account_holder`, `activity`, `permit_id`, `permit_status` (`"ACTIVE"`
or `"REVOKED"`), `city`, `postcode`, `company_number`, `lei` (Legal
Entity Identifier), and `permit_revoked`, the date a permit was revoked.
The last two are `NA` in the 2012 list. The two lists word `activity`
differently.

## See also

Other EU ETS:
[`co2_euets_allocations()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_allocations.md),
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
[`co2_euets_files()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_files.md),
[`co2_euets_price()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_price.md),
[`co2_euets_surrendered()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_surrendered.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  inst <- co2_euets_installations(country = "PL")
})
#> ℹ Downloading the EU ETS list of operators...
options(op)
# }
```
