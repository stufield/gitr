# Changelog

## gitr (development version)

- 

## gitr 0.2.1

- Fixed (skipped) edge case tests that break on CRAN
- Add a `.lintr` file and a test of the style
  (`megaverse::full_linters()`), and fix the lints: `gitr` had no
  linting, as the other packages do.

## gitr 0.2.0

### Breaking changes ⚠️

No function is removed or renamed, and no signature changes. These calls
used to run (or gave a wrong result) and now give a different result or
an error:

| Call | Before | Now |
|----|----|----|
| [`gitr_checkout()`](https://stufield.github.io/gitr/dev/reference/checkout.md) and the aliases with a branch or file with a space or `;` | Split into 2 arguments, or ran a second shell command (`gitr_checkout("x; touch pwned")`) | The value is quoted |
| [`gcmsg()`](https://stufield.github.io/gitr/dev/reference/zsh.md) with an apostrophe (`gcmsg("Don't")`) or a newline | A shell syntax error and no commit; `\n` was written as 2 characters | Committed, with real newlines |
| [`gitr_current_br()`](https://stufield.github.io/gitr/dev/reference/branch.md) with a detached `HEAD` | `""` | `NULL`, as documented |
| [`gitr_local_br()`](https://stufield.github.io/gitr/dev/reference/branch.md) with a detached `HEAD` | A branch named `"HEAD detached at 62382ff)"` | The branches only; `character(0)` with no commits |
| [`gitr_default_br()`](https://stufield.github.io/gitr/dev/reference/branch.md) in a repository where `origin/HEAD` is set | The first of `main`, `trunk`, `master` that exists, local branches first: a local `master` was returned when the remote’s default is `main` | The default branch of the remote (`main` here); the names are the fallback if `origin/HEAD` is not set |
| `gitr_commit_msgs(n = 0)`, or a `sha` that is not a commit | The message of `HEAD`, or `""` with the git error echoed twice | Error |
| [`gitr_reset_soft()`](https://stufield.github.io/gitr/dev/reference/commit.md), [`gitr_diff_commits()`](https://stufield.github.io/gitr/dev/reference/commit.md), [`glog()`](https://stufield.github.io/gitr/dev/reference/zsh.md), [`gstaa()`](https://stufield.github.io/gitr/dev/reference/zsh.md), [`gstd()`](https://stufield.github.io/gitr/dev/reference/zsh.md) with `n` that is not a whole number | Pasted into the command (`n = 0` was a no-op; `n = "1; cmd"` ran `cmd`) | Error |
| [`gitr_reset_hard()`](https://stufield.github.io/gitr/dev/reference/commit.md) with a detached `HEAD` | `git reset --hard origin/` | Error |
| [`gitr_tag_info()`](https://stufield.github.io/gitr/dev/reference/tag.md) with lightweight tags | Error “duplicate ‘row.names’” | A data frame; `path` is the git directory |
| [`gitr_recent_tag()`](https://stufield.github.io/gitr/dev/reference/tag.md) and [`gtn()`](https://stufield.github.io/gitr/dev/reference/zsh.md) | Sorted by `taggerdate`, and alphabetical (`v0.9.0` before `v0.10.0`) | Sorted by creation date and version |
| [`gst()`](https://stufield.github.io/gitr/dev/reference/zsh.md), [`gss()`](https://stufield.github.io/gitr/dev/reference/zsh.md) and [`gcf()`](https://stufield.github.io/gitr/dev/reference/zsh.md) outside a repository | “object ‘out’ not found” ([`gcf()`](https://stufield.github.io/gitr/dev/reference/zsh.md): the *global* config) | `NULL` |
| [`gdf()`](https://stufield.github.io/gitr/dev/reference/zsh.md), [`gsts()`](https://stufield.github.io/gitr/dev/reference/zsh.md), [`gcf()`](https://stufield.github.io/gitr/dev/reference/zsh.md) and [`gitr_diff_commits()`](https://stufield.github.io/gitr/dev/reference/commit.md) output in a report or test | Escape codes `\033[32m` in the text | Colors only if interactive |
| [`gitr_pr_sha()`](https://stufield.github.io/gitr/dev/reference/pr.md) with a detached `HEAD`, or `branch` that is a vector | A malformed range, or “‘length = 2’ in coercion to ‘logical(1)’” | `NULL`, or a message |
| [`gitr_sitrep()`](https://stufield.github.io/gitr/dev/reference/sitrep.md) with no upstream, or a default branch that is not `main`, `trunk` or `master` | 2 echoed git errors, or the error “Unable to determine default branch.” | Reported as such |
| [`lint_commit_msg()`](https://stufield.github.io/gitr/dev/reference/lint.md) of a message with “wipe” or “swipe” | “Work in progress commit detected!” | Only the word WIP |
| `gitr_checkout(file = )`, the echoed commands | `git checkout <file>`, `git ls-files` | `git checkout -- <file>`, `git -c core.quotePath=false ls-files` |
| [`gpu()`](https://stufield.github.io/gitr/dev/reference/zsh.md) in a branch with no upstream | “fatal: The current branch has no upstream branch”, and nothing pushed (unless `push.autoSetupRemote` was set) | Pushes the current branch (`git push -u origin <branch>`); an error for a detached `HEAD` |

### Bugs 🐛

- **Shell quoting.**
  [`git()`](https://stufield.github.io/gitr/dev/reference/git.md) pastes
  its arguments into 1 command line, so a value with a space was split,
  and one with `;`, `$()` or a backtick ran another command. The values
  that the functions pass are now quoted (new internal `.shq()`): the
  branch, file, SHA, commit message and range.
  [`git()`](https://stufield.github.io/gitr/dev/reference/git.md) itself
  is unchanged: you still write the whole command.
- A tracked file with a non-ASCII name was “not tracked” for
  [`gitr_checkout()`](https://stufield.github.io/gitr/dev/reference/checkout.md)
  (`git ls-files` quotes it as `"\303\251.qmd"`), and a file named like
  a branch switched branches in place of restoring the file (files now
  follow `--`).
- [`gst()`](https://stufield.github.io/gitr/dev/reference/zsh.md) and
  [`gss()`](https://stufield.github.io/gitr/dev/reference/zsh.md) failed
  outside a repository, and
  [`gcf()`](https://stufield.github.io/gitr/dev/reference/zsh.md) listed
  the *global* configuration there.
- [`gitr_tag_info()`](https://stufield.github.io/gitr/dev/reference/tag.md)
  failed for 2 or more lightweight tags;
  [`gitr_recent_tag()`](https://stufield.github.io/gitr/dev/reference/tag.md)
  ignored lightweight tags in the sort.
- [`gitr_default_br()`](https://stufield.github.io/gitr/dev/reference/branch.md)
  now asks the remote for its default branch (`origin/HEAD`) *first*.
  Before, it only looked for `main`, `trunk` and `master`, local
  branches first, so a repository with a local `master` and a remote
  default of `main` gave `master`, and one with a default of `develop`
  was an error. Those names are still the fallback if `origin/HEAD` is
  not set. It also hid its commands with
  [`sink()`](https://rdrr.io/r/base/sink.html) to a temp file that was
  never removed; it now sets the echo option for the call only.
- [`gitr_staged()`](https://stufield.github.io/gitr/dev/reference/commit.md)
  and
  [`gitr_checkout()`](https://stufield.github.io/gitr/dev/reference/checkout.md)
  list the files with `core.quotePath=false`.
- [`git_version()`](https://stufield.github.io/gitr/dev/reference/git.md)
  accepts any major version (only 1 to 3 before).
- [`gpu()`](https://stufield.github.io/gitr/dev/reference/zsh.md) pushed
  with `git push -u origin`, which fails for a new branch unless the
  user’s git has `push.autoSetupRemote`. It names the branch.

### Tests 🧪

- Coverage is 98%, from 15%. The tests do not depend on the user’s git
  configuration (`init.defaultBranch`, `push.autoSetupRemote`), as they
  first did, so they pass on the CI runners. The older tests, in a
  worktree, also run from the detached, shallow checkout of a pull
  request. The new tests run in a throw-away repository
  (`local_temp_repo()` in the test helper), in `test-*-repo.R` files
  with no `skip_if_not(is_git())`, so they also run in `R CMD check` and
  `covr`. The older tests, in a worktree of this repository, are
  unchanged and still need it.

- [`gitr_sitrep()`](https://stufield.github.io/gitr/dev/reference/sitrep.md),
  [`gitr_staged()`](https://stufield.github.io/gitr/dev/reference/commit.md),
  [`scrape_commits()`](https://stufield.github.io/gitr/dev/reference/commit.md),
  [`lint_commit_msg()`](https://stufield.github.io/gitr/dev/reference/lint.md),
  [`gitr_pr_sha()`](https://stufield.github.io/gitr/dev/reference/pr.md)
  and most of the aliases had no tests.

- New
  [`gitr_staged()`](https://stufield.github.io/gitr/dev/reference/commit.md)
  returns the files currently staged for commit

  - paths are relative to the repository root
  - returns `character(0)` if nothing is staged
  - non-ASCII file names are returned as-is (not octal-escaped)

- [`git()`](https://stufield.github.io/gitr/dev/reference/git.md) no
  longer prints “System command ‘git’ failed” when a command exits
  non-zero *without* any output

  - quiet commands (e.g. `git diff --quiet`, `git show-ref -q`) answer
    via exit status only; this is not a failure
  - real errors still print, as they always produce output
  - exit status is still returned in `$status`

## gitr 0.1.0 🚧

CRAN release: 2025-04-21

### Breaking Changes ⚠️

- Major naming convention change to package function infrastructure
  ([\#18](https://github.com/stufield/gitr/issues/18))
  - most function names that began with `git_*()` are now `gitr_*()`
  - functions that previously were `get_*()` are now unified towards
    `gitr_*()`
  - this involves renaming prefix `*.R` files with `"gitr_*.R`”
  - renamed `'test-*.R`’ suite of files
  - many BREAKING changes! Please bear with me and be aware
  - this results in a minor version increment to indicate that the API
    has changed but without committing to a full major version increment
    indicating an API lock.

### Bugs 🐛

- Fixed
  [`git_version()`](https://stufield.github.io/gitr/dev/reference/git.md)
  unit test for CRAN checks
  - edge-case for Apple/Mac systems with non-standard git version
    strings
  - `git` regex needed to be more robust and is now fixed

------------------------------------------------------------------------

## gitr 0.0.2

CRAN release: 2025-04-12

### Features 🚀

- Feature upgrade for `git_checkout()`
  ([\#2](https://github.com/stufield/gitr/issues/2))
  - you can now checkout *either* a “branch” or a “file”. File checkout
    is commonly used to revert local changes to that file to the most
    recent commit state.
  - improved edge-case catches and unit testing

### New Functions ✨

- `git_current_sha()`
  - self explanatory, gets current commit sha
- `git_local_br()`
  - gets all the local branches
- [`is_sha()`](https://stufield.github.io/gitr/dev/reference/sha.md)
  - logical, does it look like a SHA-1 hex?

### Unit tests ([\#5](https://github.com/stufield/gitr/issues/5)) 🦺

- Set up special `gitr` unit testing fixtures
  - new: `local_create_worktree()`
  - see: <https://testthat.r-lib.org/articles/test-fixtures.html>
  - special worktree for unit testing
  - cleans up when finished each `test-*.R` file
  - does the following:
    - sets `gitr_echo_cmd = FALSE`
    - creates git worktree for testing
    - sets working directory to that worktree
    - returns to testing working directory when complete
    - deletes git worktree when complete
- New unit tests for:
  - `get_commit_msgs()`
  - `get_recent_tag()`
  - [`gitr_checkout()`](https://stufield.github.io/gitr/dev/reference/checkout.md)
  - [`gitr_tag_info()`](https://stufield.github.io/gitr/dev/reference/tag.md)
  - [`gitr_recent_tag()`](https://stufield.github.io/gitr/dev/reference/tag.md)
  - [`gitr_checkout()`](https://stufield.github.io/gitr/dev/reference/checkout.md)
  - [`gitr_current_br()`](https://stufield.github.io/gitr/dev/reference/branch.md)
  - [`gitr_default_br()`](https://stufield.github.io/gitr/dev/reference/branch.md)
  - [`gitr_current_sha()`](https://stufield.github.io/gitr/dev/reference/sha.md)
  - `gitr_version()`
- Updated
  [`git()`](https://stufield.github.io/gitr/dev/reference/git.md) unit
  tests
  - now more meaningful
  - previously didn’t return anything (very bare bones)
  - now actually tests something and uses `testthat::snapshot` framework

### Breaking changes! ⚠️

- [`gclean()`](https://stufield.github.io/gitr/dev/reference/zsh.md)
  - parameter to
    [`gclean()`](https://stufield.github.io/gitr/dev/reference/zsh.md)
    is now `dry_run` (not `dry.run`)
  - note the move away from `.` dot notation; now underscore to better
    fit with package convention

### Documentation 📖

- Major documentation cleanup
  - updated syntax and spacing of roxygen docs
  - expanded examples
  - collated docs by group

### Bug Fixes 🐛

- Make `git_recent_tag()` more robust
  ([@malcook](https://github.com/malcook);
  [\#16](https://github.com/stufield/gitr/issues/16))
  - allow for asynchronous date tagging, aka the most “recent” tag,
    rather than the alpha-numeric sorting
  - thanks [@malcook](https://github.com/malcook)!
  - `git_recent_tag()` no longer echos command by default
    - small, possibly breaking, change depending on unit tests
    - mostly a UI change at the console
- Fixed a bug in `git_diffcommits()`
  - indexing is now correct (`x - 1`)
- Fix bug in `get_pr_sha()` ([@stu](https://github.com/stu).g.field;
  [\#10](https://github.com/stufield/gitr/issues/10),
  [\#11](https://github.com/stufield/gitr/issues/11))
  - index the `stdout` properly in the `if-else` so that the function
    returns `NULL` rather than `""` if there is no SHA to find
  - the presence/absence of `NULL` can then be tested for in downstream
    code

### Improvements 🚧

- New `gitr_echo_cmd` global option feature
  ([\#14](https://github.com/stufield/gitr/issues/14))
  - the `echo_cmd` parameter is now additionally controlled by a global
    option, `gitr_echo_cmd`
  - this option defaults to `TRUE`
  - **note:** the global option is takes precedence over passed the
    `echo_cmd =` parameter inside
    [`git()`](https://stufield.github.io/gitr/dev/reference/git.md) call
  - added color (blue) to the echoed command when `echo_cmd = TRUE`
- No longer print full diff-commit to the console
  - much too verbose
  - more streamlined now and user friendly
- Fixed pipe `|` escapes in README
  - some ZSH aliases had ‘\|’ in the definition, messing up the table
    tabs in markdown syntax
- Upgrades to the pkgdown ‘Git Started’ in the navbar
  - for the `gitr` vignette introduction
  - more vignettes/articles to come
- Minor tweak to `trim_sha()`
  ([\#9](https://github.com/stufield/gitr/issues/9))
  - returns `char(7)` if a sha
  - otherwise no trim occurs (orig string)
  - overall:
    [`is_sha()`](https://stufield.github.io/gitr/dev/reference/sha.md)
    must be `TRUE` for any trimming
  - now vectorized; `character(1)` -\> `character(n)`

------------------------------------------------------------------------

## gitr 0.0.1 🎉

CRAN release: 2023-02-15

- Now released ([\#7](https://github.com/stufield/gitr/issues/7)) on
  CRAN! 🥳

- The package repository was restructured

  - now functions should be easier to find
  - new `pkgdown` website was added
  - documentation was improved
  - preparations were made for package release on CRAN

- Samples and templates

  - sample git hooks were added to package `inst/`
  - new sample templates include:
    - `_gitignore_global`
    - `_gitconfig`
    - `commit-msg-template`

## gitr 0.0.0.9000

- Initial public release on GitHub!
