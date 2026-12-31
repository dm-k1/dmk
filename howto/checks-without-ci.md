# Checks without CI

Tried in December 2026 with mise 2026.12.21, Air 0.13.0 and testthat, on a Mac.

Checks on your own computer, before a push to `main`, for a repo without CI.
Mostly a private one: there every run on GitHub costs Actions minutes
([Does a repo need CI?](ci.md#does-a-repo-need-ci)). One command runs all the
quick checks, and Git can run that command by itself.

## Find what you need

| I want to | Section |
|---|---|
| run all checks with one command | [One task: `check`](#one-task-check) |
| not have to remember it | [Before every push](#before-every-push-to-main) |
| switch off the CI that a private repo has | [CI that is already there](#ci-that-is-already-there) |
| give the repo CI after all | [When the repo gets CI](#when-the-repo-gets-ci) |

## Install

```sh
brew install mise
```

And what the checks use: here [Air](https://posit-dev.github.io/air/) and the R
package testthat.

## Set up

1. Put the task `check` in `mise.toml`: [One task](#one-task-check).
2. Add the hook, and switch it on in every clone:
   [Before every push](#before-every-push-to-main).

## Use

### One task: `check`

[mise](https://mise.jdx.dev) runs named tasks from `mise.toml`. `check` has no
command of its own: it starts the others.

```toml
[tasks.check]
description = "All checks, before a push to main"
depends = ["layout", "tests"]

[tasks.layout]
description = "The layout of the code (Air)"
run = "air format . --check"

[tasks.tests]
description = "The tests of the functions"
run = "Rscript -e 'testthat::test_dir(\"tests/testthat\")'"
```

```sh
mise run check
```

- **Only quick checks**, together at most a minute. When it takes longer, you
  will start to skip it. Run slow ones by hand, as a task that is not in
  `depends`.
- The checks run at the same time, and `check` stops at the first one that
  fails.
- One check: `mise run layout`.
- These tasks have no `sources`, so they run every time. In a small repo,
  choosing by changed files ([mise.md](mise.md)) is not worth it.

### Before every push to main

**Problem.** Without CI, nothing notices that you forgot to run the checks.

**How it works.** Git runs the script `pre-push` before every push, and stops
the push when the script fails. Save this as `.githooks/pre-push`:

```sh
#!/bin/sh
# Before a push to main: run the checks, and refuse the push when one fails.
# Git gives one line per branch that is pushed.
while read -r _ commit remote_ref _; do
  [ "$remote_ref" = refs/heads/main ] || continue
  case "$commit" in *[!0]*) ;; *) continue ;; esac # main is deleted: no files
  if [ "$commit" != "$(git rev-parse HEAD)" ]; then
    echo "Push refused: check out the commit that you push to main." >&2
    exit 1
  fi
  if [ -n "$(git status --porcelain)" ]; then
    echo "Push refused: commit your changes first, also new files." >&2
    exit 1
  fi
  mise run check </dev/null || exit 1
done
```

Make it a program, and commit it:

```sh
chmod +x .githooks/pre-push
git add .githooks/pre-push
```

Then switch it on. Git does not do that by itself, so do it once in every clone:

```sh
git config core.hooksPath .githooks
```

**Watch out:**

- **It tests the files in the folder, not the commit.** So it refuses a push
  when the folder is at another commit, or has changes or new files that are not
  committed. Otherwise the checks could pass on files that nobody else gets.
- **Push from the main folder** when the project uses renv, not from a worktree
  (`git worktree`): the packages of renv are not in Git, so a worktree does not
  have them.
- In the hook, mise trusts the `mise.toml` of the folder without asking. So look
  at that file first in a repo of someone else.
- With `core.hooksPath` set, Git no longer looks in `.git/hooks`. Hooks that
  are there stop working: move them to `.githooks`.
- `git push --no-verify` skips the hook. So it helps you remember, but it does
  not protect `main` as [a ruleset](ci.md#protect-main) does.

### CI that is already there

Switch the workflow off, without removing its file:

```sh
gh workflow disable ci.yaml
```

- Do this for every workflow, also those that run each month: `gh workflow list`
  shows which ones are still on.
- Does `main` require `ci-ok`? Take that rule off, or nothing can be pushed.
- Let `ci.yaml` call `mise run check` too. Each command is then in one place,
  and CI still does the same when you switch it on again.

### When the repo gets CI

For example because it becomes public. Set up [ci.md](ci.md#set-up), or switch
the old workflow on with `gh workflow enable ci.yaml`. Then remove the hook, or
every check runs twice: before the push and on GitHub.

```sh
git rm .githooks/pre-push
git config --unset core.hooksPath
```

## Not this

- The commands in both `mise.toml` and a workflow: they start to differ.
- The checks before every commit: that is in the way of small commits. Only
  `main` has to be right.
- Slow models or a whole simulation in `check`.
- Only these checks for code that others use: they test one computer, with what
  happens to be installed there. That needs [CI](ci.md).

Sources:
[Git, pre-push](https://git-scm.com/docs/githooks#_pre_push);
[mise, tasks](https://mise.jdx.dev/tasks/);
[GitHub, what Actions costs](https://docs.github.com/en/billing/concepts/product-billing/github-actions)
