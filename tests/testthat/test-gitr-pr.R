
# Setup ----
skip_if_not(is_git())
dir <- local_create_worktree()   # creates a test br
title <- "Added new empty commit to repo"
msg <- "- and here are some details"


# Testing ----
test_that("`gitr_pr_sha()` errors when not passing a local branch", {
  sha <- gitr_current_sha()
  expect_error(
    gitr_pr_sha(sha),   # passing a SHA is bad
    "branch` must be a local branch. See `gitr_local_br()`",
    fixed = TRUE
  )
  expect_error(
    gitr_pr_sha("foo-br"), # passing non-existing br is bad
    "branch` must be a local branch. See `gitr_local_br()`",
    fixed = TRUE
  )
  expect_error(
    gitr_pr_sha(NA_character_), # passing NA is bad
    "branch` must be a local branch. See `gitr_local_br()`",
    fixed = TRUE
  )
  expect_no_error(gitr_pr_sha(NULL)) # passing NULL is ok
})

test_that("`gitr_pr_sha()` returns proper default", {
  cur_br <- gitr_current_br()
  expect_equal(cur_br, "gitr-test-br")

  git("commit", "--allow-empty -m", encodeString(title, quote = sh_quote),
      "-m", encodeString(msg, quote = sh_quote))

  # here simply take the first sha in case
  # there are local commits that also differ
  # from origin/main we can't rely to be constant
  pr_sha <- gitr_pr_sha(cur_br) |> gitr_trim_sha() |> head(1L)
  expect_true(is_sha(pr_sha))
  expect_equal(pr_sha, gitr_current_sha())
})

test_that("`gitr_pr_msgs()` returns proper default", {
  # here simply take the first sha in case
  # there are local commits that also differ
  # from origin/main we can't rely to be constant
  pr_msg <- gitr_pr_msgs() |> head(1L)

  # test just as in `gitr_commit_msgs()`
  expect_type(pr_msg, "list")
  atts <- attributes(pr_msg[[1L]])
  expect_true(is_sha(atts$sha))
  expect_equal(atts$sha, gitr_current_sha())
  expect_equal(atts$author, "whitewizard@middleearth.com")
  expect_equal(unlist(pr_msg), c(title, "", msg, ""))
})

# Temp repo ----
local_pr_repo <- function(env = parent.frame()) {
  local_temp_repo(env = env)
  remote <- withr::local_tempdir("gitr-remote-", .local_envir = env)
  git("init -q --bare", remote)
  git("remote add origin", remote)
  git("push -q origin main")
  git("fetch -q origin")
  git("checkout -q -b feature")
  for ( f in c("b.txt", "c.txt") ) {
    writeLines(f, f)
    git("add", f)
    git("commit -q --no-verify -m", paste0("'Add ", f, "'"))
  }
  invisible(remote)
}

test_that("`gitr_pr_sha()` gives the commits of a branch not in the default", {
  local_pr_repo()
  shas <- gitr_pr_sha()
  expect_length(shas, 2L)
  expect_equal(shas[[1L]], git("rev-parse HEAD")$stdout)   # newest first
  expect_true(all(is_sha(shas)))
  expect_equal(gitr_pr_sha("feature"), shas)
  # nothing to merge
  git("checkout -q main")
  expect_null(gitr_pr_sha())
})

test_that("`gitr_pr_msgs()` gives the messages of those commits", {
  local_pr_repo()
  msgs <- gitr_pr_msgs()
  expect_length(msgs, 2L)
  expect_equal(vapply(msgs, function(.x) .x[[1L]], ""),
               c("Add c.txt", "Add b.txt"))
  git("checkout -q main")
  expect_equal(gitr_pr_msgs(), list(NULL))
})

test_that("`gitr_pr_sha()` is `NULL` for a detached HEAD", {
  local_pr_repo()
  git("checkout -q --detach")
  # was `HEAD..` with the branch `""`
  withr::local_options(list(gitr_quiet = FALSE))
  expect_null(suppressMessages(quietly(gitr_pr_sha())))
})

test_that("`gitr_pr_sha()` checks `branch` is a single local branch", {
  local_pr_repo()
  # `||` of a length 2 vector: "'length = 2' in coercion to 'logical(1)'"
  expect_error(gitr_pr_sha(c("main", "feature")),
               "`branch` must be a local branch. See `gitr_local_br()`",
               fixed = TRUE)
  expect_error(gitr_pr_sha(character(0)), "`branch` must be a local branch")
  expect_error(gitr_pr_sha(1L), "`branch` must be a local branch")
  expect_error(gitr_pr_sha(c("main", "feature")), "main, feature")
})

test_that("`gitr_pr_sha()` is `NULL` if there is no remote", {
  local_temp_repo()
  expect_null(quietly(gitr_pr_sha()))
})
