
# These run in a throw-away repository (`local_temp_repo()`), so they
# also run where the tests are not in a git repository, e.g. `R CMD check`.

# Temp repo ----
test_that("`gitr_checkout()` restores a file with a space or a non-ASCII name", {
  skip_on_os("windows")    # the encoding of a file name
  local_temp_repo()
  files <- c("my file.txt", "\u00e9.qmd")
  for ( f in files ) writeLines("orig", f)
  git("add .")
  git("commit -q -m", .shq("Add files"))
  for ( f in files ) writeLines("changed", f)
  # the space split the file in 2 paths; "\303\251.qmd" was not "tracked"
  quietly(gitr_checkout(file = files))
  for ( f in files ) expect_equal(readLines(f), "orig")
  expect_error(gitr_checkout(file = "nope.txt"),
               "the `file` must be tracked by git.", fixed = TRUE)
})

test_that("`gitr_checkout(file = )` of a file named like a branch restores it", {
  local_temp_repo()
  git("branch dev")
  writeLines("tracked", "dev")      # a file `dev`, and a branch `dev`
  git("add dev")
  git("commit -q -m", .shq("Add the dev file"))
  writeLines("changed", "dev")
  # `git checkout dev` switches to the branch (or fails on the changes)
  quietly(gitr_checkout(file = "dev"))
  expect_equal(gitr_current_br(), "main")
  expect_equal(readLines("dev"), "tracked")
})

test_that("`gitr_checkout()` quotes the branch for the shell", {
  local_temp_repo()
  # `;` ran a 2nd command: this created the file `pwned`
  quietly(try(gitr_checkout("x; touch pwned"), silent = TRUE))
  expect_false(file.exists("pwned"))
  quietly(try(gitr_checkout("x$(touch pwned)"), silent = TRUE))
  expect_false(file.exists("pwned"))
  expect_equal(gitr_current_br(), "main")
})

test_that("`gitr_checkout()` checks the `branch` and `file` values", {
  local_temp_repo()
  expect_error(gitr_checkout(c("a", "b")), "`branch` must be a single string.",
               fixed = TRUE)
  expect_error(gitr_checkout(NA_character_), "`branch` must be a single string.",
               fixed = TRUE)
  expect_error(gitr_checkout(""), "`branch` must be a single string.",
               fixed = TRUE)
  expect_error(gitr_checkout("-b"), "`branch` cannot start with '-'.",
               fixed = TRUE)
  expect_error(gitr_checkout(file = character(0)),
               "`file` must be a character vector of paths.", fixed = TRUE)
  expect_error(gitr_checkout(file = NA_character_),
               "`file` must be a character vector of paths.", fixed = TRUE)
})

test_that("`gitr_checkout()` creates a new branch, then switches back to it", {
  local_temp_repo()
  quietly(gitr_checkout("feature/new-1"))
  expect_equal(gitr_current_br(), "feature/new-1")
  quietly(gitr_checkout("main"))
  expect_equal(gitr_current_br(), "main")
  quietly(gitr_checkout("feature/new-1"))      # exists: no `-b`
  expect_equal(gitr_current_br(), "feature/new-1")
})

test_that("`gitr_checkout()` needs a `branch` or a `file`, not both", {
  local_temp_repo()
  expect_error(gitr_checkout(), "You must pass a either `branch` or a `file`")
  expect_error(gitr_checkout("main", "a.txt"),
               "You cannot pass *both* a `branch` and a `file`", fixed = TRUE)
})

test_that("`gitr_checkout()` is `NULL` outside a repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  expect_null(suppressMessages(quietly(gitr_checkout("main"))))
})

test_that("`gitr_checkout()` refuses a branch named like a tracked file", {
  local_temp_repo()
  expect_error(gitr_checkout("a.txt"),
               "`branch` cannot have the same name as a tracked file.",
               fixed = TRUE)
})

test_that("`gitr_checkout()` reports the number of paths it restores", {
  local_temp_repo()
  withr::local_options(list(gitr_echo_cmd = TRUE))
  writeLines("changed", "a.txt")
  out <- capture.output(gitr_checkout(file = "a.txt"))
  expect_true("Updated 1 path from the index" %in% out)
  out <- capture.output(gitr_checkout(file = "a.txt"))     # nothing to do
  expect_true("Updated 0 paths from the index" %in% out)
  out <- capture.output(gitr_checkout("feature"))          # new branch
  expect_true(any(grepl("Switched to a new branch 'feature'", out)))
})
