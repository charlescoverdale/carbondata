# Delete the saved files

Deletes the files that carbondata has downloaded and saved. The next
call to a function downloads its data again.

## Usage

``` r
co2_clear_cache()
```

## Value

Nothing. A message says how many files were deleted.

## Details

Files are saved in `tools::R_user_dir("carbondata", "cache")`, or in the
folder given by `options(carbondata.cache_dir = )`. Only files with the
names that carbondata gives them are deleted. Anything else in the
folder stays.

There is no need to delete files to get newer data. The functions look
for a newer file themselves, and `refresh = TRUE` downloads one now.

## Examples

``` r
op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
co2_clear_cache()
#> Deleted 1 saved file from /tmp/Rtmprr2p0w/carbondata.
options(op)
```
