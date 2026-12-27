# Berkeley Voluntary Registry Offsets Database

Fetches the Berkeley GSPP Voluntary Registry Offsets Database, an
aggregator of project registrations and issuances from six registries:
Verra, Gold Standard, ACR, CAR, ART TREES, and Isometric. A new version
comes out about every two months, under CC BY 4.0.

## Usage

``` r
co2_vrod(sheet = "PROJECTS", refresh = FALSE)
```

## Arguments

- sheet:

  Character. Which workbook sheet to read. `"PROJECTS"` (default) is the
  project register and the only sheet that is a tidy table: it is parsed
  properly, with the header row located and tally rows dropped. The
  workbook's other sheets are charts, documentation, and drop-down
  lookups, except `"Archive"`, which lists projects removed from the
  registries. Naming one reads it as it is printed; the header of
  `"Archive"` is on its second row.

- refresh:

  Re-download? Default `FALSE`. Each call looks at the landing page for
  the latest release and downloads it if it is not in the cache. If the
  page cannot be read, the newest cached release is used, with a
  warning.

## Value

A data frame of project-level data, one row per project. Four blocks of
columns hold credits by year, named for what they count:
`issued_vintage_2024` (issued for reductions made in 2024),
`retired_2024` (retired or cancelled in 2024), `remaining_2024` (2024
vintage still unretired), and `issued_2024` (issued in 2024, whatever
the vintage).

## Details

It counts credits and holds no prices. About a tenth of the credits were
issued for the compliance programmes of California and Washington: the
`ARB / WA Project` column marks those projects.

## See also

Other voluntary markets:
[`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md),
[`co2_offsets_db()`](https://charlescoverdale.github.io/carbondata/reference/co2_offsets_db.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  vrod <- co2_vrod()
})
#> ℹ Resolving latest VROD release...
#> Error in value[[3L]](cond) : Failed to reach landing page
#> <https://gspp.berkeley.edu/berkeley-carbon-trading-project/offsets-database>.
#> ✖ Failed to perform HTTP request. Caused by error in
#>   `curl::curl_fetch_memory()`: ! Timeout was reached [gspp.berkeley.edu]:
#>   Connection timed out after 20002 milliseconds Timeout was reached
#>   [gspp.berkeley.edu]: Connection timed out after 20002 milliseconds
options(op)
# }
```
