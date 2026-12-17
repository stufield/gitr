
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
