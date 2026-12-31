# Git

## Workflow

- Commit with your noreply address, not a personal one: everybody can read it in
  the history. GitHub shows it under Settings → Emails, and it ends in
  `@users.noreply.github.com`. Set it once for all repos with
  `git config --global user.email "<noreply address>"`, and see which one a repo
  uses with `git config user.email`.
- Never commit to `main`. Work on a branch, tidy its commits, and let CI test it
  as `try/<name>`. When every check is green, `main` moves to exactly that
  commit: [try-branches.md](try-branches.md). For a large change, or work by
  others, open a pull request.
- Do not push to `main` with force. The one exception is
  [tidying it back to the last release](try-branches.md#tidy-main-back-to-the-last-release).
- Turn on deleting branches after merge for every repo:
  `gh repo edit --delete-branch-on-merge`. Protect `main` with the ruleset in
  [ci.md](ci.md#protect-main).
- Files that only you use, such as personal settings, stay out of the repo.
  Ignore them in `.git/info/exclude`, which Git does not share:

```sh
echo "<file or folder>" >> .git/info/exclude
```

## Update your local folder when main changed

**Problem.** `main` changes on GitHub, by a merge or from another folder. The
folder on your computer stays as it was, so you read old code, or start new work
from it.

```sh
path/to/dmk/howto/update-repos.sh path/to/repo   # one repo
path/to/dmk/howto/update-repos.sh --all ~/github # every repo in a folder
```

[branch-to-main.sh](branch-to-main.sh) does this by itself. It updates a folder
only when that is safe: the folder is on `main`, has no changes of its own, and
can simply move forward. Otherwise it changes nothing and says why:

| It says | What to do |
|---|---|
| `files changed or not in Git` | commit them, or have Git ignore them |
| `on <branch>, not on main` | nothing, until that work is done |
| `own commits on main` | move them to a branch: work never goes on `main` |
| `a submodule` | nothing: the repo around it decides which commit it has |
| `Git refused` | a file that Git ignores has the same name as a new one. Move yours first |

**Watch out:** it cannot see that a simulation is running from the folder. Check
that first, because the code changes under it.

## Notes folder

Private notes and plans about a project can be in a `notes/` folder in the repo,
as long as they never go to GitHub. So GitHub is no backup for them.

A repo without a remote needs nothing more: notes may be committed there. Before
it gets a remote, take them out of the history, because a push sends all of it.

In a repo with a remote, the easiest way is to let Git ignore the folder. Either
only on this computer:

```sh
mkdir -p notes
echo 'notes/' >> "$(git rev-parse --git-common-dir)/info/exclude"
```

or for every copy of the repo, with a line `notes/` in `.gitignore`.

In a package, also keep it out of the package file:

```sh
grep -qxF '^notes$' .Rbuildignore || echo '^notes$' >> .Rbuildignore
```

Were notes pushed already? `git ls-files notes` lists the ones that are in Git.

### Notes with their own history

**Why.** Git ignores the folder, so an overwritten plan is gone. With a Git of
its own inside, every version can be found back, and nothing of it reaches
GitHub.

First check that the project does not track the notes: `git ls-files notes` must
print nothing. Then:

```sh
git -C notes init -b main
git -C notes add -A
git -C notes commit -m "Start of the notes"
```

One file, `PLAN.md`, holds the plan of the repo:

```md
# Plan

## To do
- [ ] ...

## Ideas
Loose thoughts, not agreed yet.

## Decided
| What | Decision and why |
|---|---|

## History
- [x] Finished points of To do, as they were written.

## Log
- 29 December 2026: what was done, in one or two lines.
```

Commit after every change, and look back with `git -C notes log -p PLAN.md`.

**Watch out:**

- **It is no backup.** It is only on this computer, and `git clean -fdx` in the
  project skips it only because it has its own Git; `git clean -ffdx` does not.
- A worktree does not have the folder: use the one in the main folder.
- Never give it a remote that is public.

## Commands

### Undo last commit, keep changes

```sh
git reset --soft HEAD~1
```

Removes the last commit but leaves its changes staged. Source: <https://git-scm.com/docs/git-reset>

### Compact log graph

```sh
git log --oneline --graph --decorate --all
```

Shows branch history as a short graph. Source: <https://git-scm.com/docs/git-log>

### Delete merged local branches

```sh
git branch --merged main | grep -v "main" | xargs git branch -d
```

Removes local branches already merged into `main`. Source: <https://git-scm.com/docs/git-branch>
