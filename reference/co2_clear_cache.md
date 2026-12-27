# Clear the carbondata cache

Deletes the data files this package has downloaded. The next call to any
data function will re-download. Anything else in the cache folder is
left alone.

## Usage

``` r
co2_clear_cache()
```

## Value

Invisibly returns `NULL`.

## See also

Other configuration:
[`co2_cache_info()`](https://charlescoverdale.github.io/carbondata/reference/co2_cache_info.md)

## Examples

``` r
# \donttest{
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
co2_clear_cache()
#> Removed 2 cached files from /tmp/RtmplGcGV0/carbondata.
options(op)
# }
```
