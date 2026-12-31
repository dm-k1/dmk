# One repo or several

How to divide a project over Git repos, and how to turn a submodule back into a
normal repo.

## Find what you need

| I want to | Section |
|---|---|
| choose between one repo, several, a lockfile and a submodule | [What to use when](#what-to-use-when) |
| know if a submodule fits | [Submodules pin code](#submodules-pin-code) |
| keep the folders tidy | [Habits](#habits) |
| get rid of a submodule without losing work | [Turn a submodule into a normal repo](#turn-a-submodule-into-a-normal-repo) |

## What to use when

| You have | Use |
|---|---|
| parts with their own releases, readers or privacy | separate repos, side by side in a normal folder |
| parts that always change together | one repo with subfolders |
| a package that must keep the same version | a lockfile, such as [`renv.lock`](setup.md#packages-that-are-not-on-cran-from-github-or-from-r-universe) |
| fixed code that no package manager can install | a submodule |
| a need for one page that shows all parts | the README of the main repo, with links |

For example, a public package, its simulation studies and a paper that is still
private:

```
shrinkage/                 # a normal folder, not a repo
├── shrinker/              # the package; its README links to the other public parts
├── shrinker-simulations/  # its renv.lock says which version of shrinker it used
└── shrinker-paper/        # private until it is published
```

Is the paper public too, and do its text and simulations change together? Then
those two are one repo.

## Submodules pin code

A submodule is a repo inside another repo (the parent). The parent saves one
thing about it: which commit it should have. That is right for code from others
that has to stay the same. For your own projects that all move on, it gives work
and risk:

- **You update every pin by hand.** After new work in the submodule, the parent
  still points to the old commit until you commit the new one there.
- **You can work on no branch.** `git submodule update` normally leaves a
  [detached HEAD](https://git-scm.com/docs/git-submodule#Documentation/git-submodule.txt-checkout).
  A commit made there is on no branch, and is easy to lose at the next update.
- **The Git data is in the parent**, usually in
  [`.git/modules/`](https://git-scm.com/docs/gitsubmodules). Delete the parent,
  and branches and stashes that were never pushed are gone too.

The Git documentation also names
[splitting one project over several repos](https://git-scm.com/docs/gitsubmodules#_description)
as a use, for large files or to give people access to only a part. For that,
separate repos without a parent are often enough. Choose submodules when you
need to know exactly which commits belong together.

## Habits

- **Split late.** Start with one repo, and split when a part gets its own
  releases, readers or privacy.
- **A hub repo only when it has content of its own**, such as a website. For a
  list of links, a README is enough.
- **Clean up at the end of each phase:** finished notes, old copies and
  worktrees that are no longer used.

## Turn a submodule into a normal repo

**Problem.** Git has no command for this. A new clone misses everything that is
only on your computer: local branches, stashes and ignored files.

**How it works.** Move the Git data from the parent into the submodule, move the
folder out, and only then remove the submodule from the parent. In this example
`shrinker-simulations` is a submodule of `overview`. A submodule inside a
submodule? Do the innermost one first, then the same steps for the one around
it.

**1. Make a backup and a list.** Stop everything that uses the folders. Copy the
outermost repo, because that one has all Git data. A clone or a bundle is not
enough: it misses ignored files, hooks and repos inside the repo. Use full
paths:

```sh
top=~/work/overview                    # the outermost repo
parent=~/work/overview                 # the repo directly around the submodule
name=shrinker-simulations              # path of the submodule in the parent
new=~/work/shrinker-simulations        # where it goes; must not exist yet
backup=~/work/overview-backup          # must not exist yet: a second round needs another name

cp -Rp "$top" "$backup"
list() { git -C "$1" for-each-ref; git -C "$1" stash list; git -C "$1" rev-parse HEAD; }
list "$parent/$name" > ~/before.txt
git -C "$parent/$name" worktree list   # extra worktrees: note their paths
```

**2. Move the Git data into the submodule, and the folder out of the parent:**

```sh
cd "$parent/$name"
gitdir=$(git rev-parse --absolute-git-dir)
echo "$gitdir"                         # must be in .git/modules/ of a parent
# Before the move: after it, Git gives an error. The second part is for a sparse checkout.
git config --unset core.worktree || git config --worktree --unset core.worktree
rm .git                                # a small file that points to the Git data
mv "$gitdir" .git
cd "$parent/.."
mv "$parent/$name" "$new"
```

**3. Only with extra worktrees: repair their links.** Give the path where each
one is now. One that was inside the submodule moved along with it. Git prints
`repair: ...` for each link it repaired:

```sh
git -C "$new" worktree repair ~/work/simulations-fix "$new/worktrees/try"
```

**4. Check that nothing is lost.** Both lines with `diff` must print nothing:

```sh
git -C "$new" rev-parse --show-toplevel    # must be the new folder
list "$new" | diff ~/before.txt -
diff -r --exclude=.git "$backup/${parent#"$top"}/$name" "$new"
git -C "$new" status                       # "HEAD detached"? See below
```

**5. Remove the submodule from the parent**, on a branch:

```sh
cd "$parent"
git switch -c remove-submodule
git submodule deinit "$name"
git rm "$name"
git commit -m "$name is now a repo of its own"
```

An empty `.gitmodules` can go too: `git rm .gitmodules`. Keep the backup until
you have worked in the new folder for a while.

**Watch out:**

- **Never do step 5 first.** `git submodule deinit` and `git rm` delete the
  folder, with the ignored files in it.
- **On a detached HEAD**, first give the commit a branch:
  `git switch -c <name>`. After that you can go to `main`.
- **Paths that Git does not know** can break: relative links to files outside
  the folder, a Python `.venv`, scripts with a full path. `diff` in step 4
  reports a link that no longer works. It skips `.git`, so look at links to
  hooks yourself: `ls -l "$new/.git/hooks"`.
- **Should the repo stay inside the parent's folder?** Move it back after step
  5, add `/shrinker-simulations/` to the parent's `.gitignore`, and do step 3
  again.

## Not this

- **Submodules or a hub repo to group your own projects.** A folder and a README
  do that.
- **`git submodule absorbgitdirs`** to get a normal repo: it does the opposite,
  and moves the Git data into the parent.
- **Copying code from one repo to the other.** Make it a package, and pin its
  version in the lockfile.
