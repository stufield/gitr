
# Setup ----
skip_if_not(is_git())
dir <- local_create_worktree()


# Testing ----
test_that("`gitr_default_br()` returns proper default", {
  expect_equal(gitr_default_br(), "main")
})

test_that("`gitr_current_br()` returns proper default", {
  expect_equal(gitr_current_br(), "gitr-test-br")  # default
  new_br <- "wip-foo"
  withr::defer({
    git("checkout gitr-test-br")  # when finished; jump back to orig br
    git("branch -D", new_br)      # and then delete the 'new_br' branch
  })
  gitr_checkout(new_br)
  expect_equal(gitr_current_br(), new_br)
})

# Temp repo ----
test_that("`gitr_local_br()` lists branches, not a detached HEAD", {
  local_temp_repo()
  git("branch feature/x-1")
  git("branch dev")
  expect_equal(gitr_local_br(), c("dev", "feature/x-1", "main"))
  # `git branch --list` has "(HEAD detached at <sha>)" for a detached HEAD
  git("checkout -q --detach")
  expect_equal(gitr_local_br(), c("dev", "feature/x-1", "main"))
})

test_that("`gitr_local_br()` is empty with no commits", {
  skip_if(identical(unname(Sys.which("git")), ""), "git is not installed")
  dir <- withr::local_tempdir("gitr-empty-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  git("init -q")
  expect_length(gitr_local_br(), 0L)
})

test_that("`gitr_current_br()` is `NULL` for a detached HEAD", {
  local_temp_repo()
  git("branch feature/x-1")
  quietly(git("checkout -q feature/x-1"))
  expect_equal(gitr_current_br(), "feature/x-1")
  git("checkout -q --detach")
  expect_null(gitr_current_br())
})

test_that("`gitr_default_br()` finds `main`, `trunk` or `master`", {
  local_temp_repo("master")
  expect_equal(gitr_default_br(), "master")
  git("branch trunk")
  expect_equal(gitr_default_br(), "trunk")   # trunk before master
  git("branch main")
  expect_equal(gitr_default_br(), "main")    # main first
})

test_that("`gitr_default_br()` is an error if there is none", {
  local_temp_repo("develop")
  expect_error(gitr_default_br(), "Unable to determine default branch.",
               fixed = TRUE)
})

test_that("`gitr_default_br()` uses the default of the remote", {
  local_temp_repo("main")
  git("branch develop")
  remote <- withr::local_tempdir("gitr-remote-")
  git("init -q --bare", remote)
  git("remote add origin", remote)
  git("push -q origin main develop")
  git("remote set-head origin develop")
  # `develop` is not one of main, trunk, master; `main` is, and was returned
  expect_equal(gitr_default_br(), "develop")
})

test_that("`gitr_default_br()` prints nothing, even if echoing commands", {
  local_temp_repo()
  withr::local_options(list(gitr_echo_cmd = TRUE))
  out <- capture.output(res <- gitr_default_br())
  expect_equal(res, "main")
  expect_length(out, 0L)
  # and the global option is restored
  expect_true(getOption("gitr_echo_cmd"))
})

test_that("the branch functions return `NULL` outside a repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  expect_null(suppressMessages(quietly(gitr_default_br())))
  expect_null(suppressMessages(quietly(gitr_current_br())))
  expect_null(suppressMessages(quietly(gitr_local_br())))
})
