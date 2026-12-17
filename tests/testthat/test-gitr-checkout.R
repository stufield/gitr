
# Setup ----
skip_if_not(is_git())

# testthat snapshot consistency
skip_if_not(packageVersion("testthat") >= "3.2.1")

dir <- local_create_worktree()


# Testing ----
test_that("`gitr_checkout()` errors when params are bad", {
  expect_error(
    gitr_checkout(),
    "You must pass a either `branch` or a `file` to checkout."
  )
  expect_error(
    gitr_checkout("DESCRIPTION"),  # common error; param order
    "`branch` cannot have the same name as a tracked file."
  )
  expect_error(
    gitr_checkout("foo", "bar"),
    "You cannot pass *both* a `branch` and a `file` to checkout.",
    fixed = TRUE
  )
})

test_that("`gitr_checkout()` checks out a branch when asked", {
  new_br <- "feature-wip"
  withr::defer(git("branch -D", new_br)) # delete the 'new_br' branch
  gitr_checkout(new_br)
  expect_true(new_br %in% gitr_local_br())   # new br is created
  expect_equal(gitr_current_br(), new_br)    # switched to new br
  gitr_checkout("gitr-test-br")          # go back to default br
  expect_equal(gitr_current_br(), "gitr-test-br")
})

test_that("`gitr_checkout()` checks out a file when asked", {
  withr::local_options(list(gitr_echo_cmd = TRUE)) # turn on for snapshot
  # no changes; 0 paths updated from index
  expect_snapshot(gitr_checkout(file = "DESCRIPTION"))

  files <- c("NAMESPACE", "DESCRIPTION", "NEWS.md", "README.Rmd")
  unlink(files, force = TRUE)  # delete 4 files
  # 4 deletions; 4 paths updated from index
  expect_snapshot(gitr_checkout(file = files))
})

# Temp repo ----
test_that("`gitr_checkout()` restores a file with a space or a non-ASCII name", {
  local_temp_repo()
  files <- c("my file.txt", "\u00e9.qmd")
  for ( f in files ) writeLines("orig", f)
  git("add .")
  git("commit -q -m 'Add files'")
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
  git("commit -q -m 'Add the dev file'")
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
