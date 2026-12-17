#' Git Tag Utilities
#'
#' @name tag
#'
#' @examples
#' \dontrun{
#'   gitr_recent_tag()
#'
#'   gitr_tag_info()
#' }
NULL

#' @describeIn tag
#'   gets the *most* recent `git` tag.
#'
#' @return [gitr_recent_tag()]: `character(1)`. The most recent tag.
#'
#' @export
gitr_recent_tag <- function() {
  # `creatordate`, not `taggerdate`: a lightweight tag has no tagger, so
  #   it was not sorted by date. Ties (tags on the same commit) by version
  #   (the last `--sort` is the primary key)
  utils::head(
    git("tag --sort=-v:refname --sort=-creatordate", echo_cmd = FALSE)$stdout,
    1L
  )
}

#' @describeIn tag
#'   gets a data frame summary of
#'   the current git repository tags.
#'
#' @return [gitr_tag_info()]: A data frame summarizing the repository tags.
#'
#' @export
gitr_tag_info <- function() {
  if ( !is_git() ) {
    return(invisible(NULL))
  }
  no_tags <- identical(git("tag -l", echo_cmd = FALSE)$stdout, "")
  if ( no_tags ) {
    info("No tags in repository ...")
    return(invisible(NULL))
  }
  # `refname:short`: the name of a lightweight tag; `%(tag)` is empty for
  #   it, so the row names were not unique ("duplicate 'row.names'").
  #   `%(object)` is empty too (no tag object): use the object name
  fmt <- paste(
    "%(refname:short)", "%(objectname:short)",
    "%(if)%(object)%(then)%(object)%(else)%(objectname)%(end)",
    "%(subject)", "%(taggername)", "%(taggeremail)",
    "%(taggeremail:localpart)", "%(taggerdate)", "%(objectsize)",
    sep = "\t"
  )
  tags <- git("tag --sort=-v:refname", paste0("--format=", .shq(fmt)),
              echo_cmd = FALSE)$stdout
  tags <- strsplit(tags, "\t", fixed = TRUE)
  ret  <- data.frame(do.call(rbind, tags))
  names(ret) <- c("tag", "tag_sha", "target_sha", "message",
                  "author", "email", "user", "tagdate", "size")
  rownames(ret)  <- ret$tag
  ret$target_sha <- gitr_trim_sha(ret$target_sha)
  # the git directory of the repository, not "./.git" of the working
  #   directory (a sub-directory, or a worktree)
  ret$path <- normalizePath(
    git("rev-parse --git-dir", echo_cmd = FALSE)$stdout, mustWork = FALSE
  )
  ret
}
