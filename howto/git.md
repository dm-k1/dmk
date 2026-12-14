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
- No AI files in the repo: no `CLAUDE.md`, `.claude/`, `AGENTS.md`, `.cursor/`,
  and no Co-Authored-By lines. Ignore them in `.git/info/exclude`, never in
  `.gitignore` or `.Rbuildignore`:

```sh
printf '%s\n' CLAUDE.md .claude/ AGENTS.md .cursor/ >> .git/info/exclude
```

An AI statement in the README is fine and wanted
([packages.md](packages.md#ai-statement)); AI files are not.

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
