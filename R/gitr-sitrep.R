#' Git Situation Report
#'
#' Get a situation report of the current git repository.
#'
#' @name sitrep
#'
#' @return `NULL` ... invisibly.
#'
#' @export
gitr_sitrep <- function() {
  if ( !is_git() ) {
    return(invisible(NULL))
  }
  br      <- gitr_current_br()       # `NULL` for a detached HEAD
  # an error for a repository whose default is e.g. `develop`
  default <- tryCatch(gitr_default_br(), error = function(e) NULL)
  cat("Using Git version: ", slug_color(git_version(), "\033[34m"), "\n\n", sep = "")
  cat("Current branch: ",
      if ( is.null(br) ) "(detached HEAD)" else slug_color(br, "\033[32m"),
      "\n", sep = "")
  cat("Default branch: ",
      if ( is.null(default) ) "unknown" else slug_color(default, "\033[36m"),
      "\n", sep = "")

  cat("\nRepo status:\n")
  gss()

  cat("\nBranches:\n")
  gba()

  cat("\nLocal status:\n")
  # the upstream of the branch, e.g. "origin/main": was assumed to be
  #   `<remote>/<branch>` and its absence was 2 echoed git errors
  up <- if ( is.null(br) ) NULL else .git_out("rev-parse --abbrev-ref", "@{upstream}")
  if ( is.null(br) ) {
    info("Not on a branch.")
  } else if ( is.null(up) ) {
    info("No upstream is set for", slug_color(br), "...")
  } else {
    # behind <TAB> ahead
    cnt <- as.integer(strsplit(
      git("rev-list --left-right --count", .shq(paste0(up, "...HEAD")),
          echo_cmd = FALSE)$stdout, "\t")[[1L]]
    )
    be <- cnt[1L]
    ah <- cnt[2L]
    if ( ah == 0L && be == 0L ) {
      done("OK")
    }
    if ( ah > 0L ) {
      plur <- ifelse(ah == 1L, "commit.\n", "commits.\n")
      cat("Your local branch", slug_color(br),
          "is ahead of", slug_color(up, "\033[34m"),
          "by", ah, plur)
    }
    if ( be > 0L ) {
      plur <- ifelse(be == 1L, "commit.\n", "commits.\n")
      cat("Your local branch", slug_color(br),
          "is behind", slug_color(up, "\033[34m"),
          "by", be, plur)
    }
  }

  remote <- git("remote show", echo_cmd = FALSE)$stdout
  cat("\nUpstream remotes: ", slug_color(paste(remote, collapse = ", "),
                                          "\033[33m"), "\n", sep = "")
  br_verb <- git("branch -vv", echo_cmd = FALSE)$stdout
  if ( not_interactive() ) {
    cat(br_verb, sep = "\n")
  } else {
    br_verb |>
      gsub(pattern = "(^\\* [[:alnum:]|_-]+ )", replacement = "\033[32m\\1\033[0m") |>
      gsub(pattern = "(origin/[[:alnum:]|_-]+)", replacement = "\033[34m\\1\033[0m") |>
      cat(sep = "\n")
  }

  cat("\nCommit log: ",
      if ( is.null(br) ) "(detached HEAD)" else slug_color(br, "\033[32m"),
      "\n", sep = "")
  glog(5L)
  invisible(NULL)
}
