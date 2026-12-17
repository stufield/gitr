
`%||%` <- function(x, y) {
  if ( is.null(x) || length(x) <= 0L ) {
    y
  } else {
    x
  }
}

todo <- function(...) {
  .inform(slug_color("\u2022"), ...)
}

oops <- function(...) {
  .inform(slug_color("\u2716"), ...)
}

done <- function(...) {
  .inform(slug_color("\u2713", "\033[32m"), ...)
}

info <- function(...) {
  .inform(slug_color("\u2139", "\033[36m"), ...)
}

# Quote the arguments that are *values* (a branch, a file, ...) for the
# shell. `git()` pastes its arguments into 1 command line (`system2()`), so
# an unquoted value with a space was split in 2 arguments, and one with a
# `;` ran another command. A value that needs no quoting is returned as is,
# so the command that is echoed is unchanged for the usual names.
.shq <- function(x) {
  x <- as.character(x)
  safe <- grepl("^[[:alnum:]_./:@%+=,-]+$", x)
  x[!safe] <- shQuote(x[!safe])
  x
}

not_interactive <- function() {
  is_testing  <- identical(Sys.getenv("TESTTHAT"), "true")
  is_knitting <- isTRUE(getOption("knitr.in.progress"))
  is_testing || is_knitting || !interactive()
}

slug_color <- function(x, color = "\033[31m") { # default red
  if ( not_interactive() ) {
    x
  } else {
    paste0(color, x, "\033[39m")
  }
}

.inform <- function(..., class = c("message", "condition"),
                   quiet = getOption("gitr_quiet", default = FALSE)) {
  if ( !quiet ) {
    msg <- paste0(paste(...), "\n")
    cnd <- structure(list(message = msg), class = class)
    withRestarts(muffleMessage = function() NULL, {
      signalCondition(cnd)
      cat(msg, sep = "", file = stdout())
    })
  }
  invisible(NULL)
}
