# To `main` without a pull request: `try/` branches

A pull request is often only there to know that CI is green, and it leaves a
page behind. With a branch `try/<name>`, CI tests the branch itself. When it is
green, `main` moves to exactly that tested commit.

| | Use |
|---|---|
| your own work, small or normal | a `try/` branch |
| a large change that needs discussion, or work by someone else | a pull request: that works as before ([ci.md](ci.md)) |

## Find what you need

| I want to | Section |
|---|---|
| get my work on `main` | [From work to main](#from-work-to-main) |
| use this in another repo | [Set up](#set-up) |
| clean up a messy branch first | [Tidy the commits](#tidy-the-commits) |
| show in the history that it was a branch | [End with a merge](#end-with-a-merge) |
| know what to do when `main` got other changes | [Main moved on](#main-moved-on) |
| fix a run that failed on `main` | [The run on main fails](#the-run-on-main-fails) |
| know what others can still see of a branch | [What stays visible](#what-stays-visible) |
| know why this is safe | [How it works](#how-it-works) |

## Set up

1. The CI files of [a package](ci-packages.md#set-up),
   [a study or a paper](ci-studies.md#set-up) have it already. A repo with older
   files needs the new `ci.yaml`, `pkgdown.yaml` and `R-CMD-check.yaml`, and
   both `compare_with.sh` and `passed_before_merge.sh`.
2. `main` must not require a pull request, only that `ci-ok` passed:
   [Protect main](ci.md#protect-main). Do this after step 1 is on `main`.
3. Install `gh` and `jq` for the two scripts.

## Use

### From work to main

One session or person per `try/` branch: a push by someone else stops your run,
and replaces your work.

1. Work on a local branch, and commit as often as you like.
2. [Tidy the commits](#tidy-the-commits), on top of the newest `main`. Several
   steps of one piece of work? [End with a merge](#end-with-a-merge), which also
   pushes it.
3. Push. The name on GitHub starts with `try/`, the local name does not matter:

   ```sh
   git push origin HEAD:try/slow-tests
   ```

4. Wait for CI. It prints which checks passed or failed
   ([more](ci.md#wait-for-the-result-without-asking-over-and-over)):

   ```sh
   path/to/dmk/howto/wait-for-ci.sh try/slow-tests
   ```

   Red? Fix it, put the fix in the commit where it belongs, and push again with
   `--force-with-lease`. That stops the old run.

5. See what is going to happen. This changes nothing:

   ```sh
   path/to/dmk/howto/branch-to-main.sh --dry-run try/slow-tests
   ```

6. If that is right, the same without `--dry-run`.
   [branch-to-main.sh](branch-to-main.sh) checks that `ci-ok` passed on this
   commit and that `main` has not moved on, pushes it to `main` without force,
   and waits for the run on `main`. Only when that is green does it delete the
   branch on GitHub and the runs of that branch, and update the main folder.

**Watch out:**

- Run it in the folder of the branch, such as its worktree. It stops when that
  folder has another commit than GitHub, because then something was not tested.
- It cannot see that a simulation runs from the main folder. Add
  `--leave-folder` then.
- The local branch stays. Delete it with `git branch -d <name>`.

### Tidy the commits

```sh
git fetch
git rebase -i origin/main   # `fixup` puts a commit into the one above it
```

**Keep the steps and their order**, and leave out only what never deserved a
commit.

| Fold in | Keep apart |
|---|---|
| a typo, or formatting | things made one after the other |
| a repair of CI or of a test | a change of mind: first one way, later another |
| the same thing said better | a small decision of its own, such as removing Dependabot |
| two that are one thing, also with others in between | |

- **Not one polished commit per topic.** That looks as if everything was planned
  from the start.
- Only the last commit is tested, not the ones before it: those may be broken on
  their own.
- **Is it a step of its own?** Ask what someone would miss if the commit was
  gone. Keep it apart when it tells something: a choice with a reason, a first
  version that was really used, or something that turned out not to work. Fold
  it in when it was only on the way to the real thing. In doubt, keep it apart.
- Tidy **before** the push that has to pass. Every rewrite makes a new commit,
  which needs its own green CI.
- **A mistake on `main` gets a new commit.** Lock files such as `renv.lock` and
  the copies of other people point to the commits there. The one exception is
  below.

### Tidy main back to the last release

The commits of a development version (`.9000` and up) may be joined to form the
next release, so that `main` tells what changed and not every step. Only when
all of this is true:

- The last release and everything before it stay as they are.
- No lock file and no run uses one of the commits that go.
- Nobody else works from them.
- There is a backup, such as a branch or a copy of the repo.
- The files at the end are exactly the same:
  `git diff <old commit> <new commit>` shows nothing.
- CI has passed on the new commit before it goes to `main`.

Do it seldom: collect changes under `.9000` first
([versioning.md](versioning.md)). `branch-to-main.sh` and `update-repos.sh` do
not support this: they only move `main` forward. A rule that blocks a force push
blocks it too.

### End with a merge

Several real steps end with a merge commit, so the history shows them as a
branch. One commit goes on the line without a merge. So do loose commits that
have nothing to do with each other: they go on `main` one after the other,
because together they are not one piece of work.

```sh
git switch --detach origin/main
git merge --no-ff slow-tests   # the local branch, already on top of origin/main
git push origin HEAD:refs/heads/try/slow-tests
```

CI tests the merge commit itself, and `main` moves to it.
`git log --first-parent` shows only the main line, and `git log --graph` the
branches too.

### Main moved on

`branch-to-main.sh` stops, and GitHub would refuse the push too: the combination
was never tested. Put the branch on top of the new `main` and test again:

```sh
git fetch
git rebase origin/main
git push --force-with-lease origin HEAD:try/slow-tests
```

Did it end with a merge? A rebase would silently drop that. Rebase the local
branch instead (`git switch slow-tests`, `git rebase origin/main`),
[make the merge again](#end-with-a-merge), and push with `--force-with-lease`.

So with two branches ready, finish one first and then rebase the other.

### The run on main fails

On `main` mostly the website is built, and that can fail on a download. The work
is on `main` then, and the branch and its runs are still there.

- Nothing wrong with the code: `gh run rerun <run id> --failed`, and start
  `branch-to-main.sh` again. It sees that the commit is on `main`, waits, and
  cleans up.
- A real mistake: fix it in a new `try/` branch.

### What stays visible

| | After `branch-to-main.sh` |
|---|---|
| the commits on `main` | stay |
| the branch, and its runs with their logs | gone from the lists of branches and runs |
| that the branch was made, rewritten and deleted | stays in the activity list of the repo, with the numbers of the old commits |
| a commit from before a rewrite | can still be opened on GitHub with its number, which is in that list |
| reports on Codecov | stay there |

The activity list is at `https://github.com/<owner>/<repo>/activity`, or:

```sh
gh api repos/<owner>/<repo>/activity
```

So a rewrite does not hide a password or private data. Change the password, and
ask GitHub to remove the commit.

### How it works

- **`ci.yaml` also starts on `try/**`.** It compares with the commit where the
  branch left `main` (`.github/scripts/compare_with.sh`), so it chooses the same
  checks as a pull request. The previous push is no good for that: a new branch
  has none, and after a rewrite it is another version of the same work.
- **A new push stops the older run** of the same branch.
- **On `main` the checks are not repeated**, because exactly this commit passed
  ([more](ci.md#on-main-skip-checks-that-already-passed)).
- **Only `main` publishes the website.** A `try/` branch builds it, to see
  whether that works.
- **GitHub guards it too.** With the rule in [Protect main](ci.md#protect-main)
  it refuses a commit on which `ci-ok` did not pass, and one that is not on top
  of `main`.
- **The runs of the branch go last.** The result on `main` is a run of its own,
  so `main` keeps its green check.

## Not this

- A pull request from a `try/` branch: every push then runs CI twice. Give that
  branch another name.
- `git push --force` to `main`, to repair something there. A repair is a new
  commit.
- Deleting the runs of the branch before the run on `main` is done: that run
  uses them to see that the commit passed.
- `gh run watch`, or a loop that asks every few seconds: use `wait-for-ci.sh`.

Source: <https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets>
