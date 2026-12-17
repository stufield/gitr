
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

# A branch name to paste into a command: strings, not starting with `-`
# (an option), `many`: more than 1 is fine (e.g. `git branch -d a b`).
.check_branch <- function(x, many = FALSE) {
  ok <- is.character(x) && length(x) >= 1L && (many || length(x) == 1L) &&
    !anyNA(x) && all(nzchar(x))
  if ( !ok ) {
    stop("`branch` must be ", if ( many ) "strings" else "a single string",
         ".", call. = FALSE)
  }
  if ( any(startsWith(x, "-")) ) {
    stop("`branch` cannot start with '-'.", call. = FALSE)
  }
  invisible(x)
}

# Color the added (green) and removed (red) lines of a diff, in an
# interactive session only: the escape codes are text in a file or a report.
.color_diff <- function(x) {
  if ( not_interactive() ) {
    return(x)
  }
  x <- gsub("(^\\+.*$)", "\033[32m\\1\033[0m", x)
  gsub("(^\\-.*$)", "\033[31m\\1\033[0m", x)
}

# The output of a `git` command that has no output on a failure, not even
# git's own error: `NULL` if it failed. For a question, e.g. "is there an
# upstream?", whose answer *is* the failure.
.git_out <- function(...) {
  out <- suppressWarnings(
    base::system2("git", c(...), stdout = TRUE, stderr = FALSE)
  )
  if ( is.null(attr(out, "status")) ) out else NULL
}

# Does a `git` command exit 0? For a yes/no question, with no output, not
# even git's error, e.g. when the object exists but is not a commit.
.git_ok <- function(...) {
  suppressWarnings(
    base::system2("git", c(...), stdout = FALSE, stderr = FALSE) == 0L
  )
}

# `x` is a single whole number >= `min`. These values are pasted into a
# command, e.g. `HEAD~<n>`, so anything else is a failed command at best.
.check_whole <- function(x, arg = "n", min = 0L) {
  ok <- is.numeric(x) && length(x) == 1L && !is.na(x) && is.finite(x) &&
    x >= min && x == round(x)
  if ( !ok ) {
    stop("`", arg, "` must be a single whole number >= ", min, ".",
         call. = FALSE)
  }
  invisible(x)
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
