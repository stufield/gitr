
# These run in a throw-away repository (`local_temp_repo()`), so they
# also run where the tests are not in a git repository, e.g. `R CMD check`.

# Temp repo ----
tag_at <- function(name, date, annotated = TRUE) {
  withr::local_envvar(list(GIT_COMMITTER_DATE = date))
  if ( annotated ) {
    git("tag -a", name, "-m", .shq(paste0("Tag ", name)))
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
  expect_equal(info$tag, c("v0.10.0", "v0.9.0"))    # the newest version first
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
  skip_on_cran()    # fails on win-builder: temp path differs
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
