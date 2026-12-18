#' Git Branch Utilities
#'
#' @name branch
#'
#' @return `character(1)`. The name of the respective branch.
#'   For [gitr_current_br()] `NULL` if there is no current branch,
#'   i.e. a detached `HEAD`. [gitr_default_br()] is an error if
#'   it cannot determine the default branch.
NULL

#' @describeIn branch
#'   gets the default "main" branch, typically either
#'   `master`, `main`, or `trunk`. The default of the remote,
#'   `origin/HEAD`, is used if it is set. Otherwise the first of
#'   those that exists locally, or in `origin` or `upstream`.
#'
#' @export
gitr_default_br <- function() {
  if ( is_git() ) {
    # these commands are internal: no echo, whatever the global option
    #   (this was `sink()` to a temp file, which was never removed)
    old <- options(gitr_echo_cmd = FALSE)    # nolint: undesirable_linter.
    on.exit(options(old))                    # nolint: undesirable_linter.
    # the default branch of the remote is the one it says it is; for
    #   example `develop`, which no guess from the names below finds
    head <- git("symbolic-ref --quiet --short refs/remotes/origin/HEAD")
    if ( head$status == 0L && nzchar(head$stdout) ) {
      return(sub("^origin/", "", head$stdout))
    }
    root <- c("refs/heads/", "refs/remotes/origin/", "refs/remotes/upstream/")
    refs <- paste0(rep(root, each = 3L), c("main", "trunk", "master"))
    for ( ref in refs ) {
      st <- git("show-ref -q --verify", ref)$status
      if ( st == 0L ) {
        return(basename(ref))
      } else {
        next
      }
    }
    stop("Unable to determine default branch.", call. = FALSE)
  }
  invisible()
}

#' @describeIn branch
#'   gets the *current* branch; `NULL` if `HEAD` is detached.
#'
#' @export
gitr_current_br <- function() {
  if ( is_git() ) {
    ref <- git("symbolic-ref --quiet HEAD", echo_cmd = FALSE)$stdout
    if ( !any(nzchar(ref)) ) {
      return(NULL)       # detached HEAD: was "", then "origin/" etc.
    }
    sub("^refs/heads/", "", ref)
  } else {
    invisible()
  }
}

#' @describeIn branch
#'   gets all the *local* branches.
#'
#' @export
gitr_local_br <- function() {
  if ( is_git() ) {
    # not the parsed `git branch --list`: it lists a detached HEAD as
    #   "(HEAD detached at 62382ff)", and marks the current and linked
    #   worktree branches with `*` and `+`
    ref <- git("for-each-ref", .shq("--format=%(refname:short)"), "refs/heads",
               echo_cmd = FALSE)$stdout
    ref[nzchar(ref)]
  } else {
    invisible()
  }
}
