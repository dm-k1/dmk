# See which checks will run, with mise

Tried in December 2026 with mise 2026.12.21, on a Mac (R 4.6.2) and on GitHub.

[mise](https://mise.jdx.dev) is an open source program that runs a project's
named tasks from one file, `mise.toml`. It can choose the tasks whose files
changed. That can also choose the CI checks: your computer and GitHub run the
same script with the same list, so you can see the choice before a push.

## Find what you need

| I want to | Section |
|---|---|
| see what GitHub will run | [Preview](#preview) |
| use this in another repo | [Set up](#set-up) |
| add or change a check | [Add, change or remove a check](#add-change-or-remove-a-check) |
| know what to do with "No check knows" | [A file on no list](#a-file-on-no-list) |
| use it for a simulation study | [Simulation study](#a-simulation-study) |
| not run slow tests for a comment | [Tags](#tags-what-counts-as-a-change) |
| know why a pattern matches too much | [Patterns](#patterns) |
| run one check here | [Run a check here](#run-a-check-here) |
| do all this without mise | [ci.md](ci.md) |

## Install

```sh
brew install mise
```

The script also needs Python, and R when an R file or `DESCRIPTION` changed:
only R can tell a comment from code. Without mise, or without R when it is
needed, it stops with a message and does not guess.

mise can ask whether you trust a `mise.toml`, because it can run commands. Say
yes, or run `mise trust` in that repo.

## Set up

For a repo without CI, see [checks-without-ci.md](checks-without-ci.md).

Set up the CI first ([ci.md](ci.md#set-up)). Then copy from dmk:

- `mise.toml`: the list of checks. Adapt the files, and leave out the comment
  about two lists.
- `.github/scripts/choose_checks.py`: chooses, and says why. The other scripts
  there come with the CI.
- [ci-mise.yaml](ci-mise.yaml), as `.github/workflows/ci.yaml`, in place of the
  one with `paths-filter`. This file itself has not run on GitHub yet.

Add `^mise\.toml$` to `.Rbuildignore` in a package.

## Use

### Preview

Commit, and then:

```sh
mise run preview
```

```
R-CMD-check    -     only comments or details changed in R/apa.R
format-check   runs  R/apa.R
lint           runs  R/apa.R
pkgdown        -     only comments or details changed in R/apa.R
test-coverage  -     only comments or details changed in R/apa.R

On no list in mise.toml:
  new.txt

ERROR: No check knows new.txt. Add it in mise.toml to the checks that use it, or
to no-check when it needs none.
```

It compares the last commit with `main` on GitHub, as CI does for a
[`try/` branch](try-branches.md) or a pull request. The same table is on the
summary page of the run on GitHub.

**Watch out:**

- **Changes that are not committed do not count**, because GitHub does not see
  them.
- On `main` GitHub skips even more:
  [ci.md](ci.md#on-main-skip-checks-that-already-passed).

### How it works

1. mise compares the changed files with the `sources` of every task.
2. `choose_checks.py` leaves out the R files in which only comments changed,
   with `changed_code.R`. mise cannot see that. It also stops with an error when
   a changed file is on no list.
3. On GitHub the job `changes` passes the names on, and only those jobs start.

R is only installed on GitHub when an R file or `DESCRIPTION` changed. The other
jobs wait for that, about half a minute.

### A file on no list

Every file is in a check, or in the task `no-check`. A changed file that is in
neither stops the CI, and the preview shows the same error.

**Why:** a list of what starts a check can miss a new folder. Without the error
its files would never be tested, and everything would stay green. The other way
round, a list of what does *not* start a check, is safe too, but then every
new text file starts the slow checks.

**What to do:** can the file make a check fail? Add it to the `sources` of that
check. Otherwise add it to `no-check`. A deleted file gives no error.

Look once at all files, also those that did not change for a long time. In a
copy, because it changes every file:

```sh
git clone . /tmp/all-files
cd /tmp/all-files
git ls-files | grep -v '^mise.toml$' | while read -r f; do echo >> "$f"; done
git commit -qam "Change everything"
mise trust
python3 .github/scripts/choose_checks.py HEAD~1
```

### A simulation study

The quick checks run every time, so they need no list of files: give them the
tag `always` in place of `check`. Only the slow small run has a list:

```toml
[tasks.code]
tags = ["always"]
description = "Layout and likely mistakes"
run = "air format . --check"

[tasks.tests]
tags = ["always"]
description = "The tests without fits"
run = "Rscript -e 'testthat::test_dir(\"tests/testthat\")'"

[tasks.small-run]
tags = ["check", "not-comments"]
description = "The whole study, small, with real fits"
run = "Rscript ci/small_run.R"
sources = [
  "R/**",
  "studies/**",
  "!**/*.md",
  "./run.R",
  "./renv.lock",
  "ci/small_run.R",
  ".github/workflows/ci.yaml",
]

[tasks.no-check]
hide = true
run = "true"
sources = ["**/*.md", "tests/**", "ci/static_check.R", ".github/scripts/**"]
```

`no-check` here means: no check of its own. `code` and `tests` still look at
those files. In a repo without `DESCRIPTION`, changed comments are left out in
every R file, not only in `R/` and `tests/`.

### Add, change or remove a check

A check is a task in `mise.toml` with the tag `check`:

```toml
[tasks.shellcheck]
tags = ["check"]
description = "Mistakes in shell scripts"
run = "git ls-files -z '*.sh' | xargs -0 shellcheck"
sources = ["**/*.sh", ".github/workflows/ci.yaml"]
```

and a job with the same name in `ci.yaml`, which is also in the `needs` of
`ci-ok`:

```yaml
  shellcheck:
    needs: changes
    if: >-
      needs.changes.outputs.passed != 'true' &&
      contains(fromJSON(needs.changes.outputs.checks), 'shellcheck')
```

If one of the two is missing, the script stops with an error. A change to
`mise.toml` itself starts every check.

### Tags: what counts as a change

| Tag | Does not count |
|---|---|
| none | every change counts |
| `not-comments` | changed comments and layout in R files |
| `only-code` | also changed roxygen comments, and in `DESCRIPTION` the version, authors, title and links |
| `always` | nothing: the check runs every time, also when no file changed. In place of `check` |
| `only-used` | also R files that no [slow test](testing.md#slow-tests-run-them-only-when-a-change-can-affect-them) uses. Leave out the task `slow-tests` when a repo has none |

Which R files need care with this:
[ci-packages.md](ci-packages.md#skip-the-slow-tests-when-no-code-changed).

### Patterns

| Pattern | Matches |
|---|---|
| `"./README.md"` | only the one at the top |
| `"README.md"` | the one in **every** folder |
| `"**/*.R"` | every R file |
| `"R/**"` | everything in `R/` |
| `"!inst/WORDLIST"` | leaves this file out |

The second one is easy to get wrong: with it, a change to a README in any folder
starts the check.

### Run a check here

```sh
mise run --force lint
```

Without `--force`, mise skips a task when its files did not change since the
last time. The `run` line is only for your own computer: GitHub uses its own
workflow for each check, which also installs R and the packages. So a check can
still fail there and pass here.

### A new version of mise

GitHub uses the version in `ci.yaml`, so nothing changes by itself. mise has a
new version almost every day. To update, change it there and in `min_version`,
and look whether the preview of a few old commits stays the same:

```sh
python3 .github/scripts/choose_checks.py HEAD~1
```

## Not this

- The list in both `mise.toml` and `paths-filter`: they start to differ.
- `mise run --affected` without a base: it compares with the previous commit,
  not with `main`.
- mise for installing R or Python here: that is for CRAN R and uv
  ([setup.md](setup.md), [python.md](python.md)).

Source: <https://mise.jdx.dev/tasks/>
