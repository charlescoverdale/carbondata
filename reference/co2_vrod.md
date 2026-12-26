# Berkeley Voluntary Registry Offsets Database

Fetches the Berkeley GSPP Voluntary Registry Offsets Database, an
aggregator of Verra, Gold Standard, ACR, CAR, and ART TREES project
registrations and issuances. Released bimonthly under CC BY 4.0.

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
  lookups rather than datasets; naming one reads it verbatim and you get
  whatever layout it happens to have.

- refresh:

  Re-download? Default `FALSE`. Each release has a date-stamped
  filename; the package scrapes the landing page to find the latest
  release on each call unless a cached copy exists.

## Value

A data frame of project-level data, one row per project. Four blocks of
columns hold credits by year, named for what they count:
`issued_vintage_2024` (issued for reductions made in 2024),
`retired_2024` (retired or cancelled in 2024), `remaining_2024` (2024
vintage still unretired), and `issued_2024` (issued in 2024, whatever
the vintage).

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
#> ℹ Downloading Voluntary-Registry-Offsets-Database--v2026-10.xlsx (~16 MB)...
options(op)
# }
```
