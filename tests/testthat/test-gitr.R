
test_that("`is_git()` can detect whether it is in a Git repo", {
  dir <- tempfile("gitr-is_git-")
  dir.create(dir)
  # not git
  withr::with_dir(dir, expect_false(suppressMessages(is_git())))
  # now git
  withr::with_dir(dir, {
    git("init", echo_cmd = FALSE)
    expect_true(is_git())
  })
})

test_that("the basic functionality of `git()` works as expected", {
  skip_if(isTRUE(Sys.which("git") == ""))
  skip_if_not(is_git())
  expect_invisible(out <- git("status", echo_cmd = FALSE))
  expect_equal(out$status, 0L)
  expect_equal(out$stderr, "")
})

test_that("silencing the echo is possible via `gitr_echo_cmd=` global option", {
  # use `git("--version")` for testing b/c does not
  # require a git repository

  # default; NULL (unset); TRUE
  withr::with_options(
    list(gitr_echo_cmd = NULL),
    expect_snapshot(ver <- git("--version"))
  )

  # passed param; FALSE
  withr::with_options(
    list(gitr_echo_cmd = NULL),
    expect_snapshot(ver <- git("--version", echo_cmd = FALSE))
  )

  # over-ride passed param; TRUE
  withr::with_options(
    list(gitr_echo_cmd = TRUE),
    expect_snapshot(ver <- git("--version", echo_cmd = FALSE))
  )

  # over-ride default; FALSE
  withr::with_options(
    list(gitr_echo_cmd = FALSE),
    expect_snapshot(ver <- git("--version", echo_cmd = FALSE))
  )
})

test_that("`git()` echoes failure only when the command has output", {
  # neither command needs a repo; no snapshot b/c stderr text
  #   varies by git version
  withr::local_options(list(gitr_echo_cmd = FALSE))

  # quiet: `config --get` of an unset key (empty config file)
  #   exits 1 with no output; an answer, not a failure
  expect_silent(res <- git("config --file", nullfile(), "--get gitr.nope"))
  expect_equal(res$status, 1L)

  # real error: unknown flag exits 129 with usage text
  expect_output(res <- git("--gitr-bogus-flag"), "System command 'git' failed")
  expect_true(res$status != 0L)
})

test_that("`git_version()` returns the correct expected value", {
  ver <- system2("git", "--version", stdout = TRUE)
  ver <- gsub(".*([1-3]\\.[0-9]{1,3}\\.[0-9]{1,3}).*", "\\1", ver)
  expect_equal(git_version(), ver)
})

test_that("`git_version()` is a 3 part version, of any major version", {
  expect_match(git_version(), "^[0-9]+\\.[0-9]+\\.[0-9]+$")
  # the version is taken from the text of `git --version`
  fake <- function(txt) {
    gsub(".*?([0-9]+\\.[0-9]+\\.[0-9]+).*", "\\1", txt, perl = TRUE)
  }
  expect_equal(fake("git version 2.39.3 (Apple Git-145)"), "2.39.3")
  expect_equal(fake("git version 2.43.0.windows.1"), "2.43.0")
  expect_equal(fake("git version 10.2.15"), "10.2.15")  # was `[1-3]`
})

test_that("`.shq()` quotes only the values that need it", {
  expect_equal(.shq(c("main", "feature/x-1.2", "v1.0.0", "a@b", "HEAD~1x")),
               c("main", "feature/x-1.2", "v1.0.0", "a@b", "'HEAD~1x'"))
  expect_equal(.shq("my file.txt"), shQuote("my file.txt"))
  expect_equal(.shq("a;b"), shQuote("a;b"))
  expect_equal(.shq("it's"), shQuote("it's"))
  expect_equal(.shq(1L), "1")
  expect_equal(.shq(character(0)), character(0))
})
