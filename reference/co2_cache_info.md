# Inspect the local carbondata cache

Returns information about the local cache: directory, file count, size,
and list of the files this package has downloaded, the same ones
[`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)
would delete. Useful for debugging stale results or deciding whether to
call
[`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md).

## Usage

``` r
co2_cache_info()
```

## Value

A list with elements `dir`, `n_files`, `size_bytes`, `size_human`, and
`files` (a data frame with `name`, `size_bytes`, `modified`).

## See also

Other configuration:
[`co2_clear_cache()`](https://charlescoverdale.github.io/carbondata/reference/co2_clear_cache.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
co2_cache_info()
#> $dir
#> [1] "/tmp/RtmplGcGV0/carbondata"
#> 
#> $n_files
#> [1] 0
#> 
#> $size_bytes
#> [1] 0
#> 
#> $size_human
#> [1] "0 B"
#> 
#> $files
#> [1] name       size_bytes modified  
#> <0 rows> (or 0-length row.names)
#> 
options(op)
# }
```
