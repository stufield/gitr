#' Z-shell Aliases
#'
#' Provides functions to common Z-shell git plugin aliases.
#'
#' @name zsh
#'
#' @inheritParams params
#' @inheritParams git
#'
#' @return Most aliases invisibly return `NULL` ... with some exceptions.
#'
#' @examples
#' \dontrun{
#'   glog()
#' }
NULL

#' @describeIn zsh
#'   Get the `git` log in a pretty format for the
#'   `n` most recent commits.
#'
#' @export
glog <- function(n = 10L) {
  .check_whole(n, "n", 1L)
  if ( is_git() ) {
    out <- git("log --oneline --graph --decorate -n", n)$stdout
    if ( not_interactive() ) {
      cat(out, sep = "\n")
    } else {
      out <- gsub("^\\*", "\033[33m*\033[0m", out)               # *s
      out <- gsub("( [a-f0-9]{7} )", "\033[32m\\1\033[0m", out)  # sha1
      out <- gsub("(tag: v[^\\)]+)", "\033[34m\\1\033[0m", out)  # tags
      out <- gsub("(origin/[^\\)]+)", "\033[31m\\1\033[0m", out) # remote branches
      out <- gsub("HEAD -> ([^,\\)]+)", "\033[36mHEAD -> \033[32m\\1\033[0m", out)
      cat(out, sep = "\n")
    }
  }
  invisible()
}

#' @describeIn zsh
#'   `git commit ...`. To avoid masking the [base::gc()] function,
#'   this alias has been re-mapped to [gcc()].
#'
#' @export
gcc <- function(...) {
  git("commit", c(...))
}

#' @describeIn zsh `git commit -m <msg>`.
#'
#' @param msg `character(1)`. The message for the commit subject line.
#'
#' @export
gcmsg <- function(msg = "wip") {
  stopifnot(
    "`msg` must be a single string." =
      is.character(msg) && length(msg) == 1L && !is.na(msg) && nzchar(msg)
  )
  # `shQuote()`, not `encodeString()`: this escaped an apostrophe as `\'`
  #   which ends a single-quoted shell string ("Don't" is a syntax error), and
  #   turned a newline into the 2 characters `\n` in the message
  git("commit --no-verify -m", .shq(msg))
}

#' @describeIn zsh `git checkout`.
#'
#' @export
gco <- function(branch = NULL) {
  gitr_checkout(branch)
}

#' @describeIn zsh `git checkout -b <branch>`.
#'
#' @export
gcb <- function(branch = NULL) {
  .check_branch(branch)
  git("checkout -b", .shq(branch))
}

#' @describeIn zsh `git pull --rebase`.
#'
#' @export
gpr <- function() {
  if ( is_git() ) {
    git("pull --rebase --autostash -v")
  }
  invisible()
}

#' @describeIn zsh `git push`.
#'
#' @export
gp <- function(...) {
  if ( is_git() ) {
    git("push", c(...))
  }
  invisible()
}

#' @describeIn zsh `git push -u origin <current branch>`.
#'
#' @export
gpu <- function() {
  if ( is_git() ) {
    # with no branch, `git push -u origin` is "The current branch has no
    #   upstream branch" unless `push.autoSetupRemote` (or
    #   `push.default = current`) is in the user's git configuration
    br <- gitr_current_br()
    if ( is.null(br) ) {
      stop("There is no current branch (a detached HEAD) to push.",
           call. = FALSE)
    }
    git("push -u origin", .shq(br))
  }
  invisible()
}

#' @describeIn zsh `git push --dry-run`.
#'
#' @export
gpd <- function() {
  if ( is_git() ) {
    out <- git("push --dry-run")$stdout
    cat(out, sep = "\n")
  }
  invisible()
}

#' @describeIn zsh `git status`.
#'
#' @export
gst <- function() {
  out <- NULL   # not a repository: `out` was not found by `invisible(out)`
  if ( is_git() ) {
    out <- git("status")$stdout
    cat(out, sep = "\n")
  }
  invisible(out)
}

#' @describeIn zsh `git status -s`.
#'
#' @export
gss <- function() {
  out <- NULL
  if ( is_git() ) {
    out <- git("status -s")$stdout
    if ( not_interactive() ) {
      cat(out, sep = "\n")
    } else {
      gsub("^(.)(.)", "\033[32m\\1\033[31m\\2\033[0m", out) |> cat(sep = "\n")
    }
  }
  invisible(out)
}

#' @describeIn zsh `git branch -a`.
#'
#' @export
gba <- function() {
  if ( is_git() ) {
    out <- git("branch -a")$stdout
    if ( not_interactive() ) {
      cat(out, sep = "\n")
    } else {
      out <- gsub("(^\\* .+)", "\033[32m\\1\033[0m", out)
      out <- gsub("(remotes/.+)", "\033[31m\\1\033[0m", out)
      cat(out, sep = "\n")
    }
  }
  invisible()
}

#' @describeIn zsh `git branch -dD`.
#'
#' @param force `logical(1)`. Should the branch
#'   delete be forced with the `-D` flag?
#'
#' @export
gbd <- function(branch = NULL, force = FALSE) {
  if ( is_git() ) {
    .check_branch(branch, many = TRUE)
    git("branch", ifelse(force, "-D", "-d"), .shq(branch))
  }
  invisible()
}

#' @describeIn zsh `git branch --merged <branch>`.
#'
#' @export
gbmm <- function(branch = gitr_default_br()) {
  if ( is_git() ) {
    out <- git("branch --merged", .shq(branch))
    if ( not_interactive() ) {
      cat(out$stdout, sep = "\n")
    } else {
      gsub("(.+)", "\033[32m\\1\033[0m", out$stdout) |> cat(sep = "\n")
    }
  }
  invisible()
}

#' @describeIn zsh `git branch --no-merged <branch>`.
#'
#' @export
gbnm <- function(branch = gitr_default_br()) {
  if ( is_git() ) {
    out <- git("branch --no-merged", .shq(branch))
    if ( not_interactive() ) {
      cat(out$stdout, sep = "\n")
    } else {
      gsub("(.+)", "\033[31m\\1\033[0m", out$stdout) |> cat(sep = "\n")
    }
  }
  invisible()
}

#' @describeIn zsh `git branch -m`.
#'
#' @export
gbm <- function(branch = NULL) {
  if ( is_git() ) {
    .check_branch(branch)
    git("branch -m", .shq(branch))
  }
  invisible()
}

#' @describeIn zsh `git add ...`.
#'
#' @export
ga <- function(...) {
  if ( is_git() ) {
    invisible(git("add", c(...)))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git add --all`.
#'
#' @export
gaa <- function() {
  if ( is_git() ) {
    invisible(git("add --all"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git add -u`.
#'
#' @export
gau <- function() {
  if ( is_git() ) {
    invisible(git("add -u"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash`.
#'
#' @export
gsta <- function() {
  if ( is_git() ) {
    invisible(git("stash"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash list`.
#'
#' @export
gstl <- function() {
  if ( is_git() ) {
    out <- git("stash list")
    cat(out$stdout, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash apply`.
#'   **Note** zero-indexing!
#'
#' @export
gstaa <- function(n = 0L) {
  .check_whole(n, "n", 0L)
  if ( is_git() ) {
    invisible(git("stash apply", .shq(paste0("stash@{", n, "}"))))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash drop`.
#'   **Note** zero-indexing!
#'
#' @export
gstd <- function(n = 0L) {
  .check_whole(n, "n", 0L)
  if ( is_git() ) {
    invisible(git("stash drop", .shq(paste0("stash@{", n, "}"))))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash clear`. Danger!
#'
#' @export
gstc <- function() {
  if ( is_git() ) {
    invisible(git("stash clear"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash show`.
#'
#' @param text `logical(1)`. Show the text diffs from the stash.
#'
#' @export
gsts <- function(text = FALSE) {
  if ( is_git() ) {
    if ( text ) {
      out <- git("stash show --text")$stdout
      tmp <- .color_diff(out)
    } else {
      out <- git("stash show")$stdout
      tmp <- out
      if ( !not_interactive() ) {
        tmp <- gsub("(\\+)", "\033[32m\\1\033[0m", tmp)
        tmp <- gsub("(\\-)", "\033[31m\\1\033[0m", tmp)
      }
    }
    cat(tmp, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git stash pop --quiet --index`.
#'
#' @export
gpop <- function() {
  if ( is_git() ) {
    invisible(git("stash pop --quiet --index"))
  } else {
    invisible()
  }
}

#' @describeIn zsh See `gpop()`.
#'
#' @export
gstp <- gpop

#' @describeIn zsh `git tag -n`.
#'
#' @export
gtn <- function() {
  if ( is_git() ) {
    # newest first by *version*; `rev()` of the alphabetical order put
    #   v0.9.0 before v0.10.0
    out <- git("tag -n --sort=-v:refname")$stdout
    if ( not_interactive() ) {
      cat(out, sep = "\n")
    } else {
      out <- gsub("^(v[0-9]+\\.[0-9]+\\.[0-9]+)", "\033[31m\\1\033[0m", out)
      cat(out, sep = "\n")
    }
  }
  invisible()
}

#' @describeIn zsh `git fetch --all --prune`.
#'
#' @export
gfa <- function() {
  if ( is_git() ) {
    out <- git("fetch --all --prune")
    cat(out$stdout, "\n")
    cat(out$stderr)
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git commit --no-verify --amend --no-edit`.
#'
#' @export
gac <- function() {
  if ( is_git() ) {
    invisible(git("commit --no-verify --amend --no-edit"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git commit --no-verify -m 'wip'`.
#'
#' @export
gwip <- function() {
  if ( is_git() ) {
    gau()
    invisible(gcmsg())
  } else {
    invisible()
  }
}

#' @describeIn zsh `git clean -f -d`.
#'
#' @param dry_run `logical(1)`. Clean as dry-run?
#'
#' @export
gclean <- function(dry_run = TRUE) {
  if ( is_git() ) {
    if ( dry_run ) {
      out <- git("clean -f -d -n")$stdout
    } else {
      out <- git("clean -f -d")$stdout
    }
    cat(out, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git diff <file>`.
#'
#' @param file A full file path within the repository to diff.
#'
#' @param staged `logical(1)`. Compare a staged file to `HEAD`?
#'   Otherwise the working directory is compared to the
#'   index (`staged` or `HEAD`).
#'
#' @export
gdf <- function(file = NULL, staged = FALSE) {
  stopifnot(
    "`file` must be a character vector of paths." =
      is.character(file) && length(file) > 0L && !anyNA(file) && all(nzchar(file))
  )
  if ( is_git() ) {
    if ( staged ) {
      out <- git("diff --cached --", .shq(file))$stdout
    } else {
      out <- git("diff --", .shq(file))$stdout
    }
    cat(.color_diff(out), sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git push --force-with-lease`.
#'
#' @export
gpf <- function() {
  if ( is_git() ) {
    out <- git("push --force-with-lease")
    cat(out$stdout, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git reset --hard && git clean -df`.
#'
#' @export
gnuke <- function() {
  if ( is_git() ) {
    out <- git("reset --hard")$stdout
    cat(out, sep = "\n")
    gclean(FALSE)
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git config --local` or `git config --global`.
#'
#' @param global `logical(1)`. Query global repository.
#'   Alternatively local configuration only.
#'
#' @export
gcf <- function(global = FALSE) {
  if ( global ) {
    out <- git("config --list --global")
  } else if ( is_git() ) {
    out <- git("config --list --local")
  } else {
    # not a repository: do not show the *global* configuration instead
    return(invisible())
  }
  if ( not_interactive() ) {
    cat(out$stdout, sep = "\n")
  } else {
    gsub("(^.*)=(.*$)", "\033[31m\\1\033[0m = \033[36m\\2\033[0m",
         out$stdout) |>
      cat(sep = "\n")
  }
  invisible()
}

#' @describeIn zsh Checkout the default branch.
#'
#' @export
gcm <- function() {
  if ( is_git() ) {
    gitr_checkout(gitr_default_br())
  }
  invisible()
}

#' @describeIn zsh `git rm ...`.
#'
#' @export
grm <- function(...) {
  if ( is_git() ) {
    out <- git("rm", c(...))$stdout
    cat(out, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}

#' @describeIn zsh `git rebase --continue`.
#'
#' @export
grbc <- function() {
  if ( is_git() ) {
    invisible(git("rebase --continue"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git rebase --abort`.
#'
#' @export
grba <- function() {
  if ( is_git() ) {
    invisible(git("rebase --abort"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git rebase --skip`.
#'
#' @export
grbs <- function() {
  if ( is_git() ) {
    invisible(git("rebase --skip"))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git rebase gitr_default_br()`.
#'
#' @export
grbm <- function() {
  if ( is_git() ) {
    invisible(git("rebase", .shq(gitr_default_br())))
  } else {
    invisible()
  }
}

#' @describeIn zsh `git remote -v`.
#'
#' @export
grv <- function() {
  if ( is_git() ) {
    out <- git("remote -v")
    cat(out$stdout, sep = "\n")
    invisible(out)
  } else {
    invisible()
  }
}
