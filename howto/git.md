# Git

## Workflow

- Commit as `192165061+dm-k1@users.noreply.github.com`, never a personal
  address:
  `git config user.email 192165061+dm-k1@users.noreply.github.com`.
- Never commit to `main`. Work on a branch, open a pull request, merge only when
  every check is green, then delete the branch.
- Turn on deleting branches after merge for every repo:
  `gh repo edit --delete-branch-on-merge`. Protect `main` with the ruleset in
  [ci.md](ci.md#protect-main).
- Ask before every push.
- Files that only I use, such as personal settings, stay out of the repo. Ignore them in
  `.git/info/exclude`, which Git does not share:

```sh
echo "<file or folder>" >> .git/info/exclude
```

## Notes folder

Every repo has a `notes/` folder for my own notes, and those never go to the
remote (GitHub). So GitHub is no backup for them.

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
