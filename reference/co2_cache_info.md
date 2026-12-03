# Inspect the local carbondata cache

Returns information about the local cache: directory, file count, size,
and list of cached files. Useful for debugging stale results or deciding
whether to call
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
op <- options(carbondata.cache_dir = tempdir())
co2_cache_info()
#> $dir
#> [1] "/tmp/RtmpWm7gvt"
#> 
#> $n_files
#> [1] 2
#> 
#> $size_bytes
#> [1] 8192
#> 
#> $size_human
#> [1] "8.0 KB"
#> 
#> $files
#>                                     name size_bytes            modified
#> 1 bslib-212b6d9daf40e18d5f9f1b3279be9899       4096 2026-12-03 07:40:05
#> 2                                downlit       4096 2026-12-03 07:40:07
#> 
options(op)
# }
```
