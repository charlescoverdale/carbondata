# Names of the files the package writes to its cache folder, those of
# earlier versions included. Anything else in there is not ours to delete:
# the folder is the user's choice and may hold their own work.
.co2_cache_patterns <- c(
  "verified_emissions_[0-9]{4}_en\\.xlsx",
  "compliance_[0-9]{4}_code_en\\.xlsx",
  "stationary_installations_union_registry\\.xls",
  "policy_ets_registry_operators_ets_en\\.xlsx",
  "emission-spot-primary-market-auction-report-[0-9]{4}-data\\.xlsx?",
  ".*Compliance_Report_Emissions_.*Surrenders.*\\.xlsx",
  "(uk|UK)[-_](ets|ETS)[-_]([Aa]viation[-_])?[Aa]llocation[-_][Tt]able.*\\.(xlsx|csv|ods)",
  "rggi_[0-9]{4}_Allowance-Distribution\\.xlsx",
  "rggi_[A-Z]{2}_Proceeds_by_Auction\\.xlsx",
  "california_(allowance_prices|overall_caps)\\.csv",
  "icap_prices\\.(json|csv)",
  "wb_.*\\.xlsx",
  "rff_(.*_)?wcpd_co2_.*\\.csv",
  "ecp_(prices|coverage)-(jurisdiction|sector|region)_.*\\.csv",
  "vrod_.*\\.xlsx",
  "offsetsdb_[0-9]{4}-[0-9]{2}-[0-9]{2}_(projects|credits)-augmented\\.parquet",
  # version 0.1.0
  "euets_(verified_emissions|allocations|surrendered|installations|prices)\\.csv",
  "ukets_(price|emissions|allocations)\\.csv",
  "rggi_(price|emissions|allowances)\\.csv",
  "california_(price|emissions|auction)\\.csv",
  "world_bank_carbon_pricing\\.csv",
  "rff_carbon_pricing\\.csv",
  "vrod\\.xlsx"
)

# Full paths of the cached files, half-finished downloads (.part) included.
co2_cache_files <- function(d = co2_cache_dir()) {
  pattern <- paste0("^(", paste(.co2_cache_patterns, collapse = "|"), ")(\\.part)?$")
  files <- list.files(d, pattern = pattern, full.names = TRUE)
  files[!dir.exists(files)]
}

#' Clear the carbondata cache
#'
#' Deletes the data files this package has downloaded. The next call to
#' any data function will re-download. Anything else in the cache folder
#' is left alone.
#'
#' @return Invisibly returns `NULL`.
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' co2_clear_cache()
#' options(op)
#' }
co2_clear_cache <- function() {
  d <- co2_cache_dir()
  files <- co2_cache_files(d)
  n <- length(files)
  if (n > 0L) unlink(files)
  cli_inform("Removed {n} cached file{?s} from {.path {d}}.")
  left <- length(list.files(d))
  if (left > 0L) {
    cli_inform("Left {left} other item{?s} there that {.pkg carbondata} did not write.")
  }
  invisible(NULL)
}

#' Inspect the local carbondata cache
#'
#' Returns information about the local cache: directory, file count,
#' size, and list of the files this package has downloaded, the same ones
#' [co2_clear_cache()] would delete. Useful for debugging stale
#' results or deciding whether to call [co2_clear_cache()].
#'
#' @return A list with elements `dir`, `n_files`, `size_bytes`,
#'   `size_human`, and `files` (a data frame with `name`,
#'   `size_bytes`, `modified`).
#'
#' @family configuration
#' @export
#' @examples
#' \donttest{
#' op <- options(carbondata.cache_dir = file.path(tempdir(), "carbondata"))
#' co2_cache_info()
#' options(op)
#' }
co2_cache_info <- function() {
  d <- co2_cache_dir()
  empty <- data.frame(
    name = character(0L),
    size_bytes = numeric(0L),
    modified = as.POSIXct(character(0L)),
    stringsAsFactors = FALSE
  )
  paths <- co2_cache_files(d)
  if (length(paths) == 0L) {
    return(list(dir = d, n_files = 0L, size_bytes = 0,
                size_human = "0 B", files = empty))
  }
  info <- file.info(paths)
  files <- data.frame(
    name = basename(paths),
    size_bytes = info$size,
    modified = info$mtime,
    stringsAsFactors = FALSE
  )
  files <- files[order(-files$size_bytes), , drop = FALSE]
  rownames(files) <- NULL
  total <- sum(files$size_bytes)
  list(dir = d, n_files = nrow(files), size_bytes = total,
       size_human = co2_format_bytes(total), files = files)
}
