#!/usr/bin/env bash
# Update local folders to what is on GitHub, for example after a merge.
#
#   update-repos.sh <folder> [<folder> ...]
#   update-repos.sh --all [<folder>]   every repo in a folder, default ~/github
#
# A folder is updated only when it is on main, has no changes of its own and can
# simply move forward. Otherwise nothing in it changes, and it says why. A
# submodule is never updated: the repo around it decides which commit it has.
#
# It cannot see that something is running from the folder, such as a simulation:
# check that first, because the files change under it.
#
# Exit code: 0 everything has the newest main, 1 something was left as it was.
set -u
export GIT_TERMINAL_PROMPT=0 # never wait for a password
export GIT_SSH_COMMAND=${GIT_SSH_COMMAND:-ssh -o BatchMode=yes -o ConnectTimeout=10}

left=0

leave() {
  echo "left alone  $1: $2"
  left=1
}

update() {
  local folder=$1 top branch before error count
  if ! top=$(git -C "$folder" rev-parse --show-toplevel 2> /dev/null); then
    leave "$folder" "not a Git repo"
    return
  fi
  if [[ -n $(git -C "$top" rev-parse --show-superproject-working-tree) ]]; then
    leave "$top" "a submodule"
    return
  fi
  if ! git -C "$top" remote get-url origin > /dev/null 2>&1; then
    leave "$top" "no remote called origin"
    return
  fi
  branch=$(git -C "$top" branch --show-current)
  if [[ $branch != main ]]; then
    leave "$top" "on ${branch:-no branch}, not on main"
    return
  fi
  if ! count=$(git -C "$top" status --porcelain); then
    leave "$top" "Git cannot read its status"
    return
  fi
  if [[ -n $count ]]; then
    leave "$top" "files changed or not in Git: $(wc -l <<< "$count" | tr -d ' ')"
    return
  fi
  if ! error=$(git -C "$top" fetch --quiet --no-recurse-submodules origin main 2>&1); then
    leave "$top" "cannot get main from GitHub ($(head -n 1 <<< "$error"))"
    return
  fi
  count=$(git -C "$top" rev-list --count origin/main..main)
  if [[ $count != 0 ]]; then
    leave "$top" "own commits on main that are not on GitHub: $count"
    return
  fi
  before=$(git -C "$top" rev-parse HEAD)
  count=$(git -C "$top" rev-list --count main..origin/main)
  if [[ $count == 0 ]]; then
    echo "up to date  $top"
    return
  fi
  # Without --no-overwrite-ignore, Git replaces ignored files without a word
  if ! error=$(git -C "$top" -c submodule.recurse=false \
    merge --quiet --ff-only --no-overwrite-ignore origin/main 2>&1); then
    leave "$top" "Git refused ($(tr -s '\n\t' '  ' <<< "$error"))"
    return
  fi
  echo "updated     $top: $count new commits, now $(git -C "$top" log -1 --format='%h %s')"
  if git -C "$top" diff --raw "$before" HEAD | grep -qE '^:[0-9]+ 160000 '; then
    echo "            a submodule in it was not updated. To do that: git submodule update"
  fi
}

if [[ $# == 0 || $1 == -h || $1 == --help ]]; then
  sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'
  exit 0
fi

if [[ $1 == --all ]]; then
  # hidden folders are skipped: they hold worktrees and copies
  while IFS= read -r -d '' found; do
    folder=${found%/.git}
    # without a remote there is nothing to update
    if git -C "$folder" remote get-url origin > /dev/null 2>&1; then
      update "$folder"
    fi
  done < <(find "${2:-$HOME/github}" \( -name node_modules -o -name library \) -prune -o \
    -name .git -print0 -prune -o -mindepth 1 -name '.*' -prune)
else
  for folder in "$@"; do
    update "$folder"
  done
fi
exit "$left"
