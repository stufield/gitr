
# Setup ----
skip_if_not(is_git())

dir <- local_create_worktree()

tag_name <- "gitr-unit-tag"

# create a new tag
git("tag -a", tag_name, "-m", encodeString("Unit test tag v0.0.9000",
                                          quote = sh_quote))

withr::defer(git("tag --delete", tag_name))


# Testing ----
test_that("`gitr_recent_tag()` gets the most recent tag", {
  expect_equal(gitr_recent_tag(), tag_name)
})

test_that("`gitr_tag_info()` unit tests (minimal)", {
  tag_df <- gitr_tag_info()
  expect_s3_class(tag_df, "data.frame")
  expect_named(tag_df, c("tag", "tag_sha", "target_sha", "message",
                          "author", "email", "user", "tagdate",
                          "size", "path"))
  expect_true(nrow(tag_df) > 0L)
  recent_tag <- tag_df[tag_name, ]
  expect_equal(recent_tag$tag, tag_name)
  expect_equal(recent_tag$message, "Unit test tag v0.0.9000")
})

# Temp repo ----
tag_at <- function(name, date, annotated = TRUE) {
  withr::local_envvar(list(GIT_COMMITTER_DATE = date))
  if ( annotated ) {
    git("tag -a", name, "-m", paste0("'Tag ", name, "'"))
  } else {
    git("tag", name)
  }
}

test_that("`gitr_tag_info()` handles lightweight tags", {
  local_temp_repo()
  git("tag v0.9.0")
  git("tag v0.10.0")
  # `%(tag)` is empty for a lightweight tag: "duplicate 'row.names'"
  info <- gitr_tag_info()
  expect_s3_class(info, "data.frame")
  expect_equal(info$tag, c("v0.10.0", "v0.9.0"))    # newest *version* first
  expect_equal(rownames(info), info$tag)
  sha <- gitr_current_sha()
  expect_equal(info$target_sha, c(sha, sha))
  expect_equal(info$author, c("", ""))      # no tagger for a lightweight tag
  expect_equal(info$message, c("First commit", "First commit"))
})

test_that("`gitr_tag_info()` reads annotated tags, with the tagger", {
  local_temp_repo()
  tag_at("v1.0.0", "2021-01-01T12:00:00")
  info <- gitr_tag_info()
  expect_equal(nrow(info), 1L)
  expect_equal(info$tag, "v1.0.0")
  expect_equal(info$message, "Tag v1.0.0")
  expect_equal(info$author, "Gandalf White")
  expect_equal(info$email, "<whitewizard@middleearth.com>")
  expect_equal(info$user, "whitewizard")
  expect_equal(info$target_sha, gitr_current_sha())
  expect_match(info$tagdate, "2021")
  expect_equal(info$tag_sha == info$target_sha, FALSE)  # a tag object
})

test_that("`gitr_tag_info()$path` is the git directory, from a sub-directory", {
  dir <- local_temp_repo()
  dir.create("sub")
  git("tag v1.0.0")
  withr::local_dir("sub")
  info <- gitr_tag_info()
  expect_equal(basename(info$path), ".git")
  expect_equal(normalizePath(dirname(info$path)), normalizePath(dir))
})

test_that("`gitr_tag_info()` is `NULL` with no tags, and outside a repository", {
  local_temp_repo()
  expect_null(suppressMessages(quietly(gitr_tag_info())))
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  expect_null(suppressMessages(quietly(gitr_tag_info())))
})

test_that("`gitr_recent_tag()` is the newest tag, annotated or not", {
  local_temp_repo()
  # the newest is not the last alphabetically
  tag_at("v2.0.0", "2020-01-01T12:00:00")
  tag_at("v1.0.0", "2021-01-01T12:00:00")
  expect_equal(gitr_recent_tag(), "v1.0.0")
  # lightweight tags have no tagger date: ordered by the commit date
  local_temp_repo()
  git("tag v0.9.0")
  git("tag v0.10.0")
  # same commit: ties by version
  expect_equal(gitr_recent_tag(), "v0.10.0")
})

test_that("`gtn()` lists the tags newest version first", {
  local_temp_repo()
  for ( v in c("v0.2.0", "v0.9.0", "v0.10.0") ) git("tag", v)
  out <- capture.output(gtn())
  # `rev()` of the alphabetical order gave v0.9.0, v0.2.0, v0.10.0
  expect_equal(sub(" .*", "", out), c("v0.10.0", "v0.9.0", "v0.2.0"))
})
