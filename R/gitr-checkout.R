#' Git Checkout
#'
#' Checks out as a branch if doesn't exist. Branch
#'   oriented workflow for switching between branches.
#'   If `file` is passed, checks out the file. A common
#'   shortcut to undoing local changes to a file(s).
#'   Can be a vector of multiple files.
#'
#' @name checkout
#'
#' @inheritParams params
#'
#' @return `NULL` ... invisibly.
#'
#' @examples
#' \dontrun{
#'   gitr_checkout("feature-br")
#'
#'   gitr_checkout(file = "DESCRIPTION")
#' }
#' @export
gitr_checkout <- function(branch = NULL, file = NULL) {
  if ( !is_git() ) {
    return(invisible())
  }

  if ( is.null(branch) && is.null(file) ) {
    stop("You must pass a either `branch` or a `file` to checkout.",
         call. = FALSE)
  } else if ( is.null(branch) ) {
    gitr_checkout_file(file)
  } else if ( is.null(file) ) {
    gitr_checkout_branch(branch)
  } else {
    stop("You cannot pass *both* a `branch` and a `file` to checkout.",
         call. = FALSE)
  }

  invisible()
}


# helpers ----
gitr_checkout_file <- function(file) {
  stopifnot(
    "`file` must be a character vector of paths." =
      is.character(file) && length(file) > 0L && !anyNA(file) && all(nzchar(file))
  )
  # core.quotePath=false: keep non-ASCII names as-is, otherwise git returns
  #   e.g. "\303\251.qmd" and a tracked file was "not tracked"
  tracked_files <- git("-c core.quotePath=false ls-files",
                       echo_cmd = FALSE)$stdout
  stopifnot(
    "the `file` must be tracked by git." = file %in% tracked_files
  )
  # The paths that differ from the index, to report. Git's own "Updated N
  #   paths from the index" is not given with `--`.
  n_upd <- sum(nzchar(
    git("-c core.quotePath=false diff --name-only --", .shq(file),
        echo_cmd = FALSE)$stdout
  ))
  # `--`: the paths are files; a file with the name of a branch (or a
  #   commit) switched branches in place of restoring the file
  out <- git("checkout --", .shq(file))
  if ( out$status == 0L && getOption("gitr_echo_cmd", TRUE) ) {
    cat(sprintf("Updated %i %s from the index\n", n_upd,
                ifelse(n_upd == 1L, "path", "paths")))
  }
}

gitr_checkout_branch <- function(branch) {
  stopifnot(
    "`branch` must be a single string." =
      is.character(branch) && length(branch) == 1L && !is.na(branch) &&
        nzchar(branch),
    "`branch` cannot start with '-'." = !startsWith(branch, "-")
  )
  br_exists <- branch %in% gitr_local_br()
  tracked_files <- git("-c core.quotePath=false ls-files",
                       echo_cmd = FALSE)$stdout

  if ( branch %in% tracked_files ) {
    stop("`branch` cannot have the same name as a tracked file.",
         call. = FALSE)
  }

  if ( br_exists ) {
    out <- git("checkout", .shq(branch))
  } else {
    out <- git("checkout -b", .shq(branch))
  }

  if ( getOption("gitr_echo_cmd", TRUE) ) {
    cat(out$stdout, sep = "\n")
    #cat(out$stderr, sep = "\n")
  }
}
