
# Setup ----
sitrep <- function() {
  out <- capture.output(msgs <- testthat::capture_messages(gitr_sitrep()))
  c(out, msgs)
}

# Testing ----
test_that("`gitr_sitrep()` reports a branch that is in sync with its upstream", {
  skip_on_cran()    # fails on win-builder: upstream not found
  local_temp_repo()
  remote <- local_bare_remote(push = FALSE)
  git("push -q -u origin main")
  out <- sitrep()
  expect_true("Current branch: main" %in% out)
  expect_true("Default branch: main" %in% out)
  expect_true("Repo status:" %in% out)
  expect_true("Local status:" %in% out)
  expect_true(any(grepl("OK", out)))
  expect_true("Upstream remotes: origin" %in% out)
  expect_true(any(grepl("First commit", out)))        # the commit log
})

test_that("`gitr_sitrep()` reports the commits ahead and behind the upstream", {
  skip_on_cran()    # fails on win-builder: upstream not found
  local_temp_repo()
  remote <- local_bare_remote(push = FALSE)
  git("push -q -u origin main")
  writeLines("b", "b.txt")
  git("add b.txt")
  git("commit -q --no-verify -m", .shq("Second commit"))
  out <- sitrep()
  expect_true(any(grepl("is ahead of origin/main by 1 commit.", out)))
  expect_false(any(grepl("OK", out)))
  # 2 behind: a clone pushes 2 commits
  other <- withr::local_tempdir("gitr-other-")
  git("clone -q", .shq(remote), .shq(other))
  git("-C", .shq(other), "config user.name Other")
  git("-C", .shq(other), "config user.email other@e.com")
  git("-C", .shq(other), "reset -q --hard HEAD~0")
  for ( f in c("o1.txt", "o2.txt") ) {
    writeLines(f, file.path(other, f))
    git("-C", .shq(other), "add", f)
    git("-C", .shq(other), "commit -q --no-verify -m", .shq(paste0("Other ", f)))
  }
  git("-C", .shq(other), "push -q origin main")
  git("fetch -q origin")
  out <- sitrep()
  expect_true(any(grepl("is behind origin/main by 2 commits.", out)))
  expect_true(any(grepl("is ahead of origin/main by 1 commit.", out)))
})

test_that("`gitr_sitrep()` copes with no upstream (it echoed 2 git errors)", {
  local_temp_repo()
  withr::local_options(list(gitr_echo_cmd = FALSE))
  out <- sitrep()
  expect_true(any(grepl("No upstream is set for main", out)))
  expect_false(any(grepl("System command 'git' failed", out)))
  expect_true("Upstream remotes: " %in% out)      # no remote
})

test_that("`gitr_sitrep()` copes with a detached HEAD", {
  local_temp_repo()
  git("checkout -q --detach")
  out <- sitrep()
  expect_true("Current branch: (detached HEAD)" %in% out)
  expect_true(any(grepl("Not on a branch.", out)))
  expect_true("Commit log: (detached HEAD)" %in% out)
})

test_that("`gitr_sitrep()` copes with an unknown default branch", {
  # `gitr_default_br()` is an error, and was for the whole report
  local_temp_repo("develop")
  out <- sitrep()
  expect_true("Current branch: develop" %in% out)
  expect_true("Default branch: unknown" %in% out)
})

test_that("`gitr_sitrep()` is `NULL` outside a repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  expect_null(suppressMessages(quietly(gitr_sitrep())))
})
