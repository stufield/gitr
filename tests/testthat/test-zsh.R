
# Testing ----
test_that("`gcmsg()` commits a message with an apostrophe", {
  local_temp_repo()
  writeLines("b", "b.txt")
  git("add b.txt")
  # `'Don\'t panic'` is a shell syntax error, and no commit was made
  res <- quietly(gcmsg("Don't panic"))
  expect_equal(res$status, 0L)
  expect_equal(git("log -1 --format=%s")$stdout, "Don't panic")
})

test_that("`gcmsg()` keeps newlines, and runs no command in the message", {
  local_temp_repo()
  writeLines("b", "b.txt")
  git("add b.txt")
  quietly(gcmsg("Title; touch pwned\n\n- body $(touch pwned2) `touch pwned3`"))
  expect_false(any(file.exists(c("pwned", "pwned2", "pwned3"))))
  msg <- git("log -1 --format=%B")$stdout
  expect_equal(msg[1L], "Title; touch pwned")
  expect_equal(msg[2L], "")
  expect_equal(msg[3L], "- body $(touch pwned2) `touch pwned3`")  # real lines
})

test_that("`gcmsg()` defaults to 'wip', and checks `msg`", {
  local_temp_repo()
  writeLines("b", "b.txt")
  git("add b.txt")
  quietly(gcmsg())
  expect_equal(git("log -1 --format=%s")$stdout, "wip")
  for ( bad in list(NA_character_, "", c("a", "b"), 1L, NULL) ) {
    expect_error(gcmsg(bad), "`msg` must be a single string.", fixed = TRUE)
  }
})

test_that("`gst()` and `gss()` are `NULL` outside a repository", {
  # "object 'out' not found" from `invisible(out)`
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  expect_null(quietly(gst()))
  expect_null(quietly(gss()))
})

test_that("`gst()` and `gss()` print and return the status of a repository", {
  local_temp_repo()
  writeLines("new", "new.txt")
  out <- capture.output(res <- gss())
  expect_equal(res, "?? new.txt")
  expect_equal(out, "?? new.txt")
  out <- capture.output(res <- gst())
  expect_true(any(grepl("On branch main", res)))
  expect_true(any(grepl("new.txt", out)))
})

test_that("`gcf()` shows the local config, not the global one, outside a repo", {
  # outside a repository `!global && is_git()` was `FALSE`, so the
  #   `else` branch listed the *global* config instead
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  out <- capture.output(res <- suppressMessages(gcf()))
  expect_null(res)
  expect_false(any(grepl("user.name|user.email", out)))
})

test_that("`gcf()` lists the local config of a repository", {
  local_temp_repo()
  out <- capture.output(gcf())
  expect_true(any(grepl("user.name", out)))
  expect_true(any(grepl("Gandalf White", out)))
  expect_true(any(grepl("whitewizard@middleearth.com", out)))
})

test_that("`gcf(global = TRUE)` works with no repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  withr::local_envvar(GIT_CONFIG_GLOBAL = file.path(dir, "gc"))  # an empty one
  writeLines(c("[user]", "\tname = Frodo"), file.path(dir, "gc"))
  out <- capture.output(res <- gcf(global = TRUE))
  expect_true(any(grepl("Frodo", out)))
})
