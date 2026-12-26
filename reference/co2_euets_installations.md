# EU ETS installation registry (historical 2012 snapshot)

Returns the registry of stationary EU ETS installations with operator
name, activity type, country, and permit details.

## Usage

``` r
co2_euets_installations(country = NULL, refresh = FALSE)
```

## Arguments

- country:

  Optional two-letter registry codes.

- refresh:

  Re-download? Default `FALSE`.

## Value

A data frame.

## Details

**Vintage warning**: the only bulk installation registry DG CLIMA
publishes is a Union Registry snapshot dated 28 August 2012 (Phase 2).
It predates every installation added since, and permit statuses have not
been updated. For current installation-level detail, use the identifier
columns returned by
[`co2_euets_emissions()`](https://charlescoverdale.github.io/carbondata/reference/co2_euets_emissions.md),
which come from the latest annual verified-emissions file.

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
#> ℹ Downloading EU ETS installation registry...
#> Warning: ! This registry file is a Union Registry snapshot dated 2012-08-28.
#> ℹ DG CLIMA publishes no newer bulk snapshot; treat as historical.
#> New names:
#> • `` -> `...15`
options(op)
# }
```
