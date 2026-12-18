
local_create_worktree <- function(dir    = tempfile("gitr-"),
                                  branch = "gitr-test-br",
                                  env    = parent.frame()) {
  withr::local_options(
    list(gitr_echo_cmd = FALSE),
    .local_envir = env
  )

  # get current directory
  pwd <- getwd()

  # create new directory
  dir.create(dir)

  # a CI checkout of a pull request is shallow and detached: it has none of
  #   `main`, `trunk` or `master`, locally or in `origin`, and
  #   `gitr_default_br()` and `gitr_pr_sha()` need one. Create `main` and
  #   `origin/main` at `HEAD` for the test, only where there is none
  has_ref <- function(ref) git("show-ref -q --verify", ref)$status == 0L
  defaults <- c("main", "trunk", "master")
  if ( !any(vapply(paste0("refs/heads/", defaults), has_ref, NA)) ) {
    git("update-ref refs/heads/main HEAD")
    withr::defer(git("update-ref -d refs/heads/main"), envir = env)
  }
  if ( !any(vapply(paste0("refs/remotes/origin/", defaults), has_ref, NA)) ) {
    git("update-ref refs/remotes/origin/main HEAD")
    withr::defer(git("update-ref -d refs/remotes/origin/main"), envir = env)
  }

  # initialize testing git worktree repo
  git("worktree add -B", branch, dir)

  # rm local branch (last)
  # local branch created automatically as worktree added
  # remove local branch connected to worktree
  withr::defer(git("branch -D", branch), envir = env)

  # delete git worktree and delete directory when done
  withr::defer(git("worktree remove --force", dir), envir = env)

  # change working directory to worktree
  setwd(dir)

  # temp change commit authorship for worktree during fixture
  user  <- "Gandalf White"
  email <- "whitewizard@middleearth.com"
  git("config --local user.name", encodeString(user, quote = sh_quote))
  git("config --local user.email", encodeString(email, quote = sh_quote))

  # return to original (global) authorship
  # warning! this removes any local user configs
  # you may have in the repository; be careful running tests!
  withr::defer({
    git("config --unset user.name")
    git("config --unset user.email")
  }, envir = env)

  # return to original pwd when done
  withr::defer(setwd(pwd), envir = env)

  invisible(dir)
}

# helper for standardizing non-standard
# sha entries
clean_commit_sha <- function(x, fake_sha = "abc1234") {
  stopifnot(length(x) == 1L)
  attr(x[[1L]], "sha") <- fake_sha  # clean attr of 1L
  setNames(x, fake_sha)             # rename
}

# this is for command line quoting
# around encoded strings; see encodeString()
sh_quote <- ifelse(.Platform$OS.type == "windows", "\"", "'")


# A fresh, throw-away repository with 1 commit on branch `branch`, as the
# working directory for the test. Unlike `local_create_worktree()` it does not
# need to run inside a repository, nor does it touch the one it runs in.
local_temp_repo <- function(branch = "main", env = parent.frame()) {
  skip_if(identical(unname(Sys.which("git")), ""), "git is not installed")
  dir <- withr::local_tempdir("gitr-repo-", .local_envir = env)
  withr::local_dir(dir, .local_envir = env)
  withr::local_options(list(gitr_echo_cmd = FALSE), .local_envir = env)
  git("init -q")
  git("symbolic-ref HEAD", paste0("refs/heads/", branch))  # any git version
  git("config user.name", .shq("Gandalf White"))
  git("config user.email whitewizard@middleearth.com")
  git("config commit.gpgsign false")      # not the user's global config
  git("config core.autocrlf false")
  writeLines("a", "a.txt")
  git("add a.txt")
  git("commit -q --no-verify -m", .shq("First commit"))
  invisible(dir)
}

# run `expr`, silently (the commands print to the console)
quietly <- function(expr) {
  utils::capture.output(res <- suppressMessages(withVisible(expr)))
  if ( res$visible ) res$value else invisible(res$value)
}


# A bare repository as the remote `origin` of the repository of the test.
# A bare repository has `HEAD` -> `master` unless `init.defaultBranch` is
# set, and it is not on a CI runner: a clone of it then has no branch checked
# out, and a push of `main` leaves the remote with no default. `push`: push
# `main` too.
local_bare_remote <- function(push = TRUE, env = parent.frame()) {
  remote <- withr::local_tempdir("gitr-remote-", .local_envir = env)
  git("init -q --bare", .shq(remote))
  git("-C", .shq(remote), "symbolic-ref HEAD refs/heads/main")
  git("remote add origin", .shq(remote))
  if ( push ) {
    git("push -q origin main")
  }
  invisible(remote)
}
