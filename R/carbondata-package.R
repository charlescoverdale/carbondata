#' @keywords internal
"_PACKAGE"

#' @importFrom cli cli_abort cli_inform cli_warn
# cli's cli_abort(), cli_warn() and cli_inform() call rlang, which cli only suggests
#' @importFrom rlang abort
NULL

# What is remembered until the end of the session: the lists of files on the
# publishers' pages, and which sites are down.
.session <- new.env(parent = emptyenv())
