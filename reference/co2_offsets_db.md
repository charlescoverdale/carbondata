# CarbonPlan OffsetsDB

Downloads a snapshot of CarbonPlan's OffsetsDB, a database of carbon
offset projects and credits, stored as Parquet files in a public S3
bucket. The last one, of 1 June 2026, covers seven registries: Verra,
Gold Standard, Climate Action Reserve, American Carbon Registry,
Cercarbono, Isometric, and ART TREES.

## Usage

``` r
co2_offsets_db(
  kind = c("projects", "credits"),
  date = NULL,
  max_lookback = 180L,
  refresh = FALSE
)
```

## Arguments

- kind:

  Character. `"projects"` (default) or `"credits"`.

- date:

  Optional character. ISO date of the snapshot to fetch. The function
  walks backwards from this date to find a published snapshot. Default
  today. A date whose snapshot is in the cache needs no connection. If
  the bucket cannot be reached, the newest cached snapshot up to this
  date is used, with a warning.

- max_lookback:

  Integer. How many days to walk back, checking every day, before
  falling back to the last snapshot CarbonPlan published (1 June 2026).
  Default 180.

- refresh:

  Re-download? Default `FALSE`.

## Value

The path of the downloaded Parquet file.

## Details

The function returns the location of the file. Read it with the `arrow`
or the `nanoparquet` package.

**Updates are paused.** CarbonPlan has published no snapshot since 1
June 2026, and says it has paused updating OffsetsDB while it deals with
changes in upstream data access. When the walk back from `date` finds
nothing within `max_lookback` days, the function returns that last
snapshot and warns how old it is. Newer snapshots are picked up
automatically if publication resumes.

## See also

Other voluntary markets:
[`co2_cad_trust()`](https://charlescoverdale.github.io/carbondata/reference/co2_cad_trust.md),
[`co2_vrod()`](https://charlescoverdale.github.io/carbondata/reference/co2_vrod.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
try({
  path <- co2_offsets_db("projects")
  if (requireNamespace("nanoparquet", quietly = TRUE)) {
    df <- nanoparquet::read_parquet(path)
  }
})
#> Warning: ! No OffsetsDB snapshot within 180 days of 2026-12-27, so returning the last
#>   one CarbonPlan published (2026-06-01, 209 days old).
#> ℹ CarbonPlan has paused updating OffsetsDB.
#> ℹ Downloading OffsetsDB projects snapshot from 2026-06-01...
options(op)
# }
```
