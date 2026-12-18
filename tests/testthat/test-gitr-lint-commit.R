
# Setup ----
msg <- function(..., sha = "abc1234") {
  structure(c(...), sha = sha)
}
lint <- function(x) {
  warns <- character()
  n <- withCallingHandlers(
    lint_commit_msg(x),
    warning = function(w) {
      warns <<- c(warns, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  list(n = n, warns = warns)
}
good <- msg("Add a new thing", "", "- because it is good", "- Fixes #12", "")

# Testing ----
test_that("`lint_commit_msg()` finds no lints in a good message", {
  res <- lint(good)
  expect_equal(res$n, 0L)
  expect_length(res$warns, 0L)
  expect_invisible(lint_commit_msg(good))
})

test_that("`lint_commit_msg()` is 0 for an empty message", {
  expect_equal(lint_commit_msg(character(0)), 0L)
  expect_equal(lint_commit_msg(NULL), 0L)
})

test_that("`lint_commit_msg()` lints a title that is not a sentence", {
  res <- lint(msg("add a new thing", "", "- body", "Fixes #12"))
  expect_equal(res$n, 1L)
  expect_true(any(grepl("Title should begin with a capital (abc1234)", res$warns, fixed = TRUE)))
  res <- lint(msg("Add a new thing.", "", "- body", "Fixes #12"))
  expect_true(any(grepl("Title should not end with a period (abc1234)", res$warns, fixed = TRUE)))
  long <- paste(rep("long", 20L), collapse = " ")
  res <- lint(msg(paste("Add", long, "(#12)"), "", "- body", "Fixes #12"))
  expect_true(any(grepl("Title is too long (", res$warns, fixed = TRUE)))
  res <- lint(msg("Add a new thing", "- no empty line", "Fixes #12"))
  expect_true(any(grepl("Title should be followed by empty line", res$warns, fixed = TRUE)))
})

test_that("`lint_commit_msg()` lints the bullets", {
  res <- lint(msg("Add a thing", "", "* a star bullet", "Fixes #12"))
  expect_true(any(grepl("Please use `-` for bullets", res$warns, fixed = TRUE)))
  res <- lint(msg("Add a thing", "", "-no space", "Fixes #12"))
  expect_true(any(grepl("Please place space following `-` bullet", res$warns, fixed = TRUE)))
})

test_that("`lint_commit_msg()` finds work in progress, as a word only", {
  res <- lint(msg("WIP: add a thing", "", "- body", "Fixes #12"))
  expect_equal(res$n, 1L)
  expect_true(any(grepl("Work in progress commit detected! (abc1234)", res$warns, fixed = TRUE)))
  expect_equal(lint(msg("Add a thing", "", "- wip", "Fixes #12"))$n, 1L)  # any case
  # "wipe" and "swipe" contain `wip`, and were work in progress
  expect_equal(lint(msg("Wipe the cache", "", "- swipe left", "Fixes #12"))$n, 0L)
  expect_equal(lint(msg("Add a thing", "", "- wiping it", "Fixes #12"))$n, 0L)
})

test_that("`lint_commit_msg()` wants an issue number, JIRA or GitHub", {
  res <- lint(msg("Add a thing", "", "- body"))
  expect_equal(res$n, 1L)
  expect_true(any(grepl("Could not find an issue number in commit message", res$warns, fixed = TRUE)))
  expect_equal(lint(msg("Add a thing", "", "- Fixes #12"))$n, 0L)
  expect_equal(lint(msg("Add a thing", "", "- closes the issue #12"))$n, 0L)
  expect_equal(lint(msg("Add a thing ABC-123", "", "- body"))$n, 0L)
})

test_that("`lint_commit_msg()` counts all the lints, with a missing `sha`", {
  x <- c("add a thing.", "- * body WIP")
  res <- lint(x)
  # lowercase, period, no empty line, WIP, and no issue number
  expect_equal(res$n, 5L)
  # a missing sha is a symbol in the parentheses, `<U+2716>` in some locales
  expect_true(any(grepl("capital \\(.+\\)$", res$warns)))
  expect_false(any(grepl("capital \\([a-f0-9]{5,40}\\)$", res$warns)))
  expect_true(any(grepl("issue number", res$warns)))
})
