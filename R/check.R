# Checks of arguments. Each stops with the name of the argument and what is allowed.

check_choice <- function(x, choices, arg) {
  # A function's default is all the choices, which means the first.
  if (identical(x, choices)) return(choices[1L])
  if (!is.character(x) || length(x) != 1L || !x %in% choices) {
    cli_abort(c("{.arg {arg}} must be one of {.val {choices}}.", "x" = "You gave {.val {x}}."), call = NULL)
  }
  x
}

check_flag <- function(x, arg) {
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = NULL)
  }
  x
}

# Whole years, as they are wanted in a file: `years` are the ones that there are.
check_years <- function(x, years, arg, one = FALSE) {
  if (is.null(x)) return(NULL)
  range <- sprintf("%d to %d", min(years), max(years))
  if (!is.numeric(x) || length(x) == 0L || anyNA(x) || any(x != trunc(x)) || (one && length(x) != 1L)) {
    cli_abort("{.arg {arg}} must be {if (one) 'one year' else 'one or more years'} from {range}, such as {.val {min(years)}}.", call = NULL)
  }
  if (!all(x %in% years)) {
    cli_abort(c("{.arg {arg}} must be from {range}.", "x" = "There is nothing for {setdiff(x, years)}."), call = NULL)
  }
  unique(as.integer(x))
}

check_date <- function(x, arg) {
  if (is.null(x)) return(NULL)
  day <- if (length(x) == 1L && (inherits(x, "Date") || (is.character(x) && grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", x)))) {
    tryCatch(as.Date(x), error = function(e) NA)
  } else {
    NA
  }
  if (is.na(day)) cli_abort("{.arg {arg}} must be one date, such as {.val 2024-06-30}.", call = NULL)
  day
}
