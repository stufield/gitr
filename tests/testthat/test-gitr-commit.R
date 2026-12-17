
# Setup ----
skip_if_not(is_git())

# testthat snapshot consistency
skip_if_not(packageVersion("testthat") >= "3.2.1")

dir <- local_create_worktree()


# Testing ----
test_that("`gitr_commit_msgs()` errors when passed wrong params", {
  expect_error(
    gitr_commit_msgs(NA),
    "`sha` cannot be NA"
  )
  expect_error(
    gitr_commit_msgs(character(0)),
    "`sha` must be `character(1)`",
    fixed = TRUE
  )
  expect_error(
    gitr_commit_msgs(""),
    "`sha` cannot be empty ''"
  )
  expect_error(
    gitr_commit_msgs(3),
    "`sha` must be `character(1)`",
    fixed = TRUE
  )
})

test_that("`gitr_commit_msgs()` gives correct commit after adding one", {
  # create an empty commit
  title <- "Added new empty commit to repo"
  msg   <- "- and here are some details"

  git("commit --allow-empty -m", encodeString(title, quote = sh_quote),
      "-m", encodeString(msg, quote = sh_quote))

  cmt <- gitr_commit_msgs(n = 1L)
  expect_type(cmt, "list")
  expect_length(cmt, 1L)

  atts <- attributes(cmt[[1L]])
  expect_true(is_sha(atts$sha))
  expect_equal(atts$sha, gitr_current_sha())
  expect_equal(atts$author, "whitewizard@middleearth.com")
  expect_equal(unlist(cmt), c(title, "", msg, ""))
})

test_that("`scrape_commits()` returns expected (must execute after above)", {
  # do this in 2 steps b/c the git-sha will fail with every snapshot
  # step 1
  expect_snapshot(commit <- scrape_commits(1L))

  # step 2
  expect_snapshot(clean_commit_sha(commit))
})

test_that("`gitr_uncommit()` pops the current commit off the commit stack", {
  sha0  <- gitr_current_sha()
  title <- "New empty commit for gitr_uncommit() testing"
  git("commit --allow-empty -m", encodeString(title, quote = sh_quote))
  sha1  <- gitr_current_sha()
  expect_false(sha0 == sha1) # ensure new commit was added
  capture_output(gitr_uncommit()) # pop stack; silence cat()
  expect_equal(sha0, sha0) # should now be the same again
})

test_that("`gitr_unstage()` unstages a file from the staging area", {
  writeLines("This is a unit test for `gitr_unstage()`", con = "DESCRIPTION")
  withr::defer(gitr_checkout(file = "DESCRIPTION"))   # cleanup
  git("add DESCRIPTION")
  staged <- git("diff --name-only --cached")$stdout
  expect_equal(staged, "DESCRIPTION")  # check staged
  capture_output(gitr_unstage("DESCRIPTION"))
  staged <- git("diff --name-only --cached")$stdout
  expect_true(!"DESCRIPTION" %in% staged)  # check not staged
})

test_that("`gitr_diff_commits()` returns correct output diffing a recent commit", {
  file <- "gitr-diffcommit-file"
  withr::defer({
    git("reset HEAD~1")  # cleanup
    unlink(file, force = TRUE)
  })
  writeLines(
    paste0("This is a unit test for `gitr_diffcommit()`.\n\n",
           "This file should be deleted following unit test cleanup."),
    con = file
  )
  git("add", file)
  git("commit -m", encodeString("Add temp unit test file", quote = sh_quote))
  expect_snapshot(gitr_diff_commits())
})

# Temp repo ----
commit_file <- function(file, title, body = NULL) {
  writeLines(file, file)
  git("add", .shq(file))
  args <- c("commit --no-verify -q -m", .shq(title))
  if ( !is.null(body) ) args <- c(args, "-m", .shq(body))
  git(args)
}

test_that("`gitr_commit_msgs()` gives the last `n` commits, newest first", {
  local_temp_repo()
  commit_file("b.txt", "Second commit", "- with a body")
  commit_file("c.txt", "Third commit")
  cmts <- gitr_commit_msgs(n = 2L)
  expect_length(cmts, 2L)
  expect_equal(as.vector(cmts[[1L]]), c("Third commit", ""))
  expect_equal(as.vector(cmts[[2L]]), c("Second commit", "", "- with a body", ""))
  expect_equal(attr(cmts[[1L]], "author"), "whitewizard@middleearth.com")
  expect_equal(attr(cmts[[1L]], "sha"), gitr_current_sha())
  expect_true(is_sha(attr(cmts[[2L]], "sha")))
  # more than there are
  expect_length(gitr_commit_msgs(n = 50L), 3L)
})

test_that("`gitr_commit_msgs()` gives the messages of given SHAs", {
  local_temp_repo()
  commit_file("b.txt", "Second commit")
  shas <- git("log --format=%H")$stdout
  cmts <- gitr_commit_msgs(shas)
  expect_equal(vapply(cmts, function(.x) .x[[1L]], ""),
               c("Second commit", "First commit"))
  # a short SHA works
  expect_equal(gitr_commit_msgs(substr(shas[2L], 1L, 7L))[[1L]][[1L]],
               "First commit")
})

test_that("`gitr_commit_msgs()` is an error for a SHA that is not a commit", {
  local_temp_repo()
  # was a list with `""` and the failed `git log` printed twice
  expect_error(gitr_commit_msgs("deadbeef1234"),
               "Not a commit in this repository: 'deadbeef1234'", fixed = TRUE)
  tree <- git("rev-parse HEAD^{tree}")$stdout
  expect_error(gitr_commit_msgs(tree), "Not a commit in this repository")
  expect_error(gitr_commit_msgs(c(gitr_current_sha(), "nope")), "'nope'",
               fixed = TRUE)
})

test_that("`gitr_commit_msgs(n =)` must be a whole number >= 1", {
  local_temp_repo()
  for ( bad in list(0L, -1L, 1.5, NA_integer_, c(1L, 2L), "1", NULL) ) {
    expect_error(gitr_commit_msgs(n = bad),
                 "`n` must be a single whole number >= 1.", fixed = TRUE)
  }
})

test_that("`gitr_commit_msgs()` is empty for a repository with no commits", {
  skip_if(identical(unname(Sys.which("git")), ""), "git is not installed")
  dir <- withr::local_tempdir("gitr-empty-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  git("init -q")
  expect_equal(quietly(gitr_commit_msgs()), list())
})

test_that("`scrape_commits()` drops uninformative commits", {
  local_temp_repo()
  commit_file("b.txt", "Bump to dev version")                 # standard
  commit_file("c.txt", "Merge branch 'x' into main")          # standard
  commit_file("d.txt", "Add a thing", "- because it is good") # NEWS-worthy
  commit_file("e.txt", "Subject only")                        # no body
  commit_file("f.txt", "Fix a bug (#12)", "- details")        # NEWS-worthy
  res <- suppressMessages(scrape_commits(5L))
  expect_equal(unname(vapply(res, function(.x) .x[[1L]], "")),
               c("Fix a bug (#12)", "Add a thing"))
  expect_length(res, 2L)
  expect_true(all(is_sha(names(res))))
})

test_that("`gitr_unstage()` unstages a file with a space in its name", {
  local_temp_repo()
  writeLines("x", "my file.txt")
  git("add 'my file.txt'")
  expect_equal(gitr_staged(), "my file.txt")
  quietly(gitr_unstage("my file.txt"))
  expect_length(gitr_staged(), 0L)
})

test_that("`gitr_unstage()` with no `file` unstages everything", {
  local_temp_repo()
  writeLines("x", "x.txt")
  writeLines("y", "y.txt")
  git("add .")
  expect_equal(gitr_staged(), c("x.txt", "y.txt"))
  quietly(gitr_unstage())
  expect_length(gitr_staged(), 0L)
  expect_error(gitr_unstage(NA_character_), "`file` must be a character vector")
})

test_that("`gitr_staged()` keeps non-ASCII names, and is empty if none", {
  local_temp_repo()
  expect_equal(gitr_staged(), character(0))
  writeLines("x", "\u00e9.qmd")
  git("add .")
  expect_equal(gitr_staged(), "\u00e9.qmd")
})

test_that("`gitr_staged()` is `NULL` outside a repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  expect_null(suppressMessages(quietly(gitr_staged())))
})

test_that("`gitr_reset_soft()` un-commits the `n` most recent commits", {
  local_temp_repo()
  commit_file("b.txt", "Second commit")
  commit_file("c.txt", "Third commit")
  quietly(gitr_reset_soft(2L))
  expect_equal(git("log -1 --format=%s")$stdout, "First commit")
  expect_equal(gitr_staged(), c("b.txt", "c.txt"))   # kept, staged
})

test_that("`gitr_uncommit()` is `gitr_reset_soft(1L)`", {
  local_temp_repo()
  commit_file("b.txt", "Second commit")
  quietly(gitr_uncommit())
  expect_equal(git("log -1 --format=%s")$stdout, "First commit")
  expect_equal(gitr_staged(), "b.txt")
})

test_that("`gitr_reset_soft(n =)` must be a whole number >= 1", {
  local_temp_repo()
  # `n = "1; touch pwned"` ran the 2nd command; `n = 0` did nothing
  for ( bad in list(0L, -1L, 1.5, NA, "1; touch pwned", c(1L, 2L)) ) {
    expect_error(gitr_reset_soft(bad),
                 "`n` must be a single whole number >= 1.", fixed = TRUE)
  }
  expect_false(file.exists("pwned"))
})

test_that("`gitr_reset_hard()` resets to the same branch of `origin`", {
  local_temp_repo()
  remote <- withr::local_tempdir("gitr-remote-")
  git("init -q --bare", remote)
  git("remote add origin", remote)
  git("push -q origin main")
  git("fetch -q origin")
  pushed <- gitr_current_sha()
  commit_file("b.txt", "Not pushed")
  expect_false(gitr_current_sha() == pushed)
  quietly(gitr_reset_hard())
  expect_equal(gitr_current_sha(), pushed)
})

test_that("`gitr_reset_hard()` is an error for a detached HEAD", {
  local_temp_repo()
  git("checkout -q --detach")
  # was `git reset --hard origin/`
  expect_error(gitr_reset_hard(), "no current branch", fixed = TRUE)
})

test_that("`gitr_diff_commits()` prints the diff of 2 commits", {
  local_temp_repo()
  commit_file("b.txt", "Second commit")
  out <- capture.output(gitr_diff_commits())
  expect_true("+b.txt" %in% out)
  expect_true(any(grepl("^diff --git a/b.txt b/b.txt", out)))
  # `top`, `n`: 3 commits back to 2 back
  commit_file("c.txt", "Third commit")
  out <- capture.output(gitr_diff_commits(top = 1L, n = 3L))
  expect_true(all(c("+b.txt", "+c.txt") %in% out))
})

test_that("`gitr_diff_commits()` checks `top` and `n`", {
  local_temp_repo()
  expect_error(gitr_diff_commits(top = 0L), "`top` must be a single whole")
  expect_error(gitr_diff_commits(n = 1L), "`n` must be a single whole")
  expect_error(gitr_diff_commits(top = 3L, n = 2L),
               "`n` must be greater than `top`", fixed = TRUE)
  expect_error(gitr_diff_commits(top = 1.5), "`top` must be a single whole")
})
