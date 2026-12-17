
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

# Branches ----
test_that("`gcb()` creates and switches to a branch, quoting it", {
  local_temp_repo()
  quietly(gcb("feature/x-1"))
  expect_equal(gitr_current_br(), "feature/x-1")
  # `;` and `$()` ran another command: this created the file `pwned`
  quietly(gcb("a; touch pwned"))
  quietly(gcb("b$(touch pwned)"))
  expect_false(file.exists("pwned"))
  expect_equal(gitr_current_br(), "feature/x-1")
})

test_that("`gcb()`, `gbm()` and `gbd()` check `branch`", {
  local_temp_repo()
  for ( fn in list(gcb, gbm, gbd) ) {
    expect_error(fn(), "`branch` must be a single string|`branch` must be strings")
    expect_error(fn(NA_character_), "`branch` must be")
    expect_error(fn(""), "`branch` must be")
    expect_error(fn("-x"), "`branch` cannot start with '-'.", fixed = TRUE)
  }
  expect_error(gcb(c("a", "b")), "`branch` must be a single string.", fixed = TRUE)
})

test_that("`gbm()` renames the current branch", {
  local_temp_repo()
  quietly(gbm("renamed"))
  expect_equal(gitr_current_br(), "renamed")
})

test_that("`gbd()` deletes a branch, and `force` an un-merged one", {
  local_temp_repo()
  git("branch merged")
  git("checkout -q -b unmerged")
  writeLines("u", "u.txt")
  git("add u.txt")
  git("commit -q --no-verify -m 'Unmerged work'")
  git("checkout -q main")
  quietly(gbd("merged"))
  expect_false("merged" %in% gitr_local_br())
  quietly(gbd("unmerged"))                       # git refuses: not merged
  expect_true("unmerged" %in% gitr_local_br())
  quietly(gbd("unmerged", force = TRUE))
  expect_false("unmerged" %in% gitr_local_br())
})

test_that("`gbmm()` and `gbnm()` list merged and un-merged branches", {
  local_temp_repo()
  git("branch merged")
  git("checkout -q -b unmerged")
  writeLines("u", "u.txt")
  git("add u.txt")
  git("commit -q --no-verify -m 'Unmerged work'")
  git("checkout -q main")
  merged <- capture.output(gbmm())
  unmerged <- capture.output(gbnm())
  expect_true(any(grepl("merged", merged)) && !any(grepl("unmerged", merged)))
  expect_true(any(grepl("unmerged", unmerged)))
  expect_false(any(grepl("main", unmerged)))
  # a given `branch`
  expect_true(any(grepl("main", capture.output(gbmm("main")))))
})

test_that("`gba()` lists all the branches", {
  local_temp_repo()
  git("branch dev")
  out <- capture.output(gba())
  expect_equal(trimws(out), c("dev", "* main"))
})

test_that("`gcm()` switches to the default branch, `grbm()` rebases on it", {
  local_temp_repo()
  git("checkout -q -b feature")
  quietly(gcm())
  expect_equal(gitr_current_br(), "main")
  git("checkout -q feature")
  writeLines("m", "m.txt")
  git("checkout -q main")
  git("add m.txt")
  git("commit -q --no-verify -m 'On main'")
  git("checkout -q feature")
  quietly(grbm())
  expect_true(file.exists("m.txt"))      # feature now has the main commit
  expect_equal(gitr_current_br(), "feature")
})

# Stash ----
test_that("the stash functions save, list, apply, drop and clear", {
  local_temp_repo()
  writeLines("changed", "a.txt")
  quietly(gsta())
  expect_equal(readLines("a.txt"), "a")                  # stashed
  expect_match(capture.output(gstl()), "stash@\\{0\\}")
  quietly(gstaa())                                       # apply
  expect_equal(readLines("a.txt"), "changed")
  git("checkout -q a.txt")
  quietly(gstd())                                        # drop
  expect_equal(capture.output(gstl()), "")
  # again: the pop, and the show
  writeLines("again", "a.txt")
  quietly(gsta())
  expect_true(any(grepl("a.txt", capture.output(gsts()))))
  expect_true(any(grepl("again", capture.output(gsts(text = TRUE)))))
  quietly(gpop())
  expect_equal(readLines("a.txt"), "again")
  git("checkout -q a.txt")
  writeLines("one more", "a.txt")
  quietly(gsta())
  quietly(gstc())                                        # clear
  expect_equal(capture.output(gstl()), "")
})

test_that("`gstaa()` and `gstd()` check `n`", {
  local_temp_repo()
  for ( fn in list(gstaa, gstd) ) {
    for ( bad in list(-1L, 1.5, NA, "0; touch pwned", c(0L, 1L)) ) {
      expect_error(fn(bad), "`n` must be a single whole number >= 0.",
                   fixed = TRUE)
    }
  }
  expect_false(file.exists("pwned"))
})

# Staging, status and diff ----
test_that("`ga()`, `gaa()`, `gau()` stage files", {
  local_temp_repo()
  writeLines("1", "one.txt")
  writeLines("2", "two.txt")
  quietly(ga("one.txt"))
  expect_equal(gitr_staged(), "one.txt")
  quietly(gaa())
  expect_equal(gitr_staged(), c("one.txt", "two.txt"))
  git("reset -q")
  writeLines("changed", "a.txt")                 # tracked
  quietly(gau())                                 # tracked only
  expect_equal(gitr_staged(), "a.txt")
})

test_that("`gdf()` shows the diff of a file, with a space in its name", {
  local_temp_repo()
  writeLines("v1", "my file.txt")
  git("add 'my file.txt'")
  git("commit -q --no-verify -m 'Add my file'")
  writeLines("v2", "my file.txt")
  out <- capture.output(res <- gdf("my file.txt"))
  expect_true(all(c("-v1", "+v2") %in% out))
  expect_equal(res, out)
  # staged
  git("add 'my file.txt'")
  expect_equal(capture.output(gdf("my file.txt")), "")
  expect_true("+v2" %in% capture.output(gdf("my file.txt", staged = TRUE)))
})

test_that("`gdf()` checks `file`", {
  expect_error(gdf(), "`file` must be a character vector of paths.", fixed = TRUE)
  expect_error(gdf(NA_character_), "`file` must be a character vector")
})

test_that("`glog()` prints the `n` latest commits, and checks `n`", {
  local_temp_repo()
  writeLines("b", "b.txt")
  git("add b.txt")
  git("commit -q --no-verify -m 'Second commit'")
  out <- capture.output(glog(1L))
  expect_length(out, 1L)
  expect_match(out, "Second commit")
  expect_length(capture.output(glog()), 2L)
  for ( bad in list(0L, -1L, 1.5, NA, "1", c(1L, 2L)) ) {
    expect_error(glog(bad), "`n` must be a single whole number >= 1.",
                 fixed = TRUE)
  }
})

test_that("`gclean()` is a dry-run by default", {
  local_temp_repo()
  writeLines("junk", "junk.txt")
  out <- capture.output(gclean())
  expect_match(out, "Would remove junk.txt")
  expect_true(file.exists("junk.txt"))
  quietly(gclean(dry_run = FALSE))
  expect_false(file.exists("junk.txt"))
})

test_that("`gnuke()` resets the changes and cleans untracked files", {
  local_temp_repo()
  writeLines("changed", "a.txt")
  writeLines("junk", "junk.txt")
  quietly(gnuke())
  expect_equal(readLines("a.txt"), "a")
  expect_false(file.exists("junk.txt"))
})

# Commits ----
test_that("`gwip()` commits the tracked changes as 'wip'", {
  local_temp_repo()
  writeLines("changed", "a.txt")
  quietly(gwip())
  expect_equal(git("log -1 --format=%s")$stdout, "wip")
  expect_equal(git("rev-list --count HEAD")$stdout, "2")
})

test_that("`gac()` amends the last commit with the staged changes", {
  local_temp_repo()
  writeLines("changed", "a.txt")
  git("add a.txt")
  quietly(gac())
  expect_equal(git("rev-list --count HEAD")$stdout, "1")
  expect_equal(git("show HEAD:a.txt")$stdout, "changed")
})

test_that("`gcc()` passes its arguments to `git commit`", {
  local_temp_repo()
  writeLines("changed", "a.txt")
  git("add a.txt")
  quietly(gcc("--no-verify", "-m", "'Via gcc'"))
  expect_equal(git("log -1 --format=%s")$stdout, "Via gcc")
})

test_that("`grm()` removes a tracked file", {
  local_temp_repo()
  out <- capture.output(grm("a.txt"))
  expect_false(file.exists("a.txt"))
  expect_equal(gitr_staged(), "a.txt")
})

test_that("`gtn()`, `grv()` and `gcf()` print the tags, remotes and config", {
  local_temp_repo()
  git("tag -a v1.0.0 -m 'Tag one'")
  expect_match(capture.output(gtn()), "^v1.0.0 +Tag one")
  expect_equal(capture.output(grv()), "")       # no remote
  remote <- withr::local_tempdir("gitr-remote-")
  git("init -q --bare", remote)
  git("remote add origin", remote)
  expect_length(capture.output(grv()), 2L)      # fetch and push
})

# Remote ----
local_remote <- function(env = parent.frame()) {
  remote <- withr::local_tempdir("gitr-remote-", .local_envir = env)
  git("init -q --bare", remote)
  git("remote add origin", remote)
  git("push -q origin main")
  invisible(remote)
}

test_that("`gp()`, `gpu()`, `gpd()`, `gpf()` push to the remote", {
  local_temp_repo()
  remote <- local_remote()
  writeLines("b", "b.txt")
  git("add b.txt")
  git("commit -q --no-verify -m 'Second commit'")
  expect_true(length(capture.output(gpd())) >= 1L)     # dry-run: not pushed
  expect_equal(git("rev-list --count", "origin/main")$stdout, "1")
  quietly(gp("origin", "main"))
  expect_equal(git("-C", remote, "rev-list --count main")$stdout, "2")
  # a new branch with `-u`
  git("checkout -q -b feature")
  quietly(gpu())
  expect_true(any(grepl("feature", git("-C", remote, "branch --list")$stdout)))
  # force with lease, after an amend
  git("commit -q --amend --no-verify -m 'Amended'")
  quietly(gpf())
  expect_equal(git("-C", remote, "log -1 --format=%s feature")$stdout, "Amended")
})

test_that("`gfa()` fetches and `gpr()` pulls with a rebase", {
  local_temp_repo()
  remote <- local_remote()
  # a 2nd clone pushes a commit
  other <- withr::local_tempdir("gitr-other-")
  git("clone -q", remote, other)
  git("-C", other, "config user.name Other")
  git("-C", other, "config user.email other@e.com")
  writeLines("o", file.path(other, "o.txt"))
  git("-C", other, "add o.txt")
  git("-C", other, "commit -q --no-verify -m 'From the other'")
  git("-C", other, "push -q origin main")
  git("branch -q --set-upstream-to=origin/main main")
  quietly(gfa())
  expect_equal(git("rev-list --count main..origin/main")$stdout, "1")
  quietly(gpr())
  expect_true(file.exists("o.txt"))
})

test_that("the aliases do nothing, quietly, outside a repository", {
  dir <- withr::local_tempdir("gitr-not-a-repo-")
  withr::local_dir(dir)
  withr::local_options(list(gitr_echo_cmd = FALSE))
  fns <- list(gpr, gpd, gpu, gsta, gstl, gstaa, gstd, gstc, gsts, gpop, gfa,
              gac, gwip, gclean, gpf, gnuke, gcm, grbc, grba, grbs, grbm, grv,
              gaa, gau, gba, gbmm, gbnm, gtn, glog)
  for ( fn in fns ) {
    res <- suppressMessages(quietly(fn()))
    expect_null(res)
  }
})

test_that("`gpu()` pushes a new branch and sets its upstream, with no config", {
  # `git push -u origin` alone fails ("has no upstream branch") unless the
  #   user has `push.autoSetupRemote`; so the test is with a clean config
  withr::local_envvar(GIT_CONFIG_GLOBAL = nullfile(), GIT_CONFIG_NOSYSTEM = "1")
  local_temp_repo()
  remote <- local_bare_remote()
  git("checkout -q -b feature")
  quietly(gpu())
  expect_true(any(grepl("feature", git("-C", .shq(remote), "branch --list")$stdout)))
  expect_equal(git("rev-parse --abbrev-ref @{upstream}")$stdout,
               "origin/feature")
})

test_that("`gpu()` is an error for a detached HEAD", {
  local_temp_repo()
  git("checkout -q --detach")
  expect_error(gpu(), "no current branch", fixed = TRUE)
})
