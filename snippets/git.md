# Git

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
