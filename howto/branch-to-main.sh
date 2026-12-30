#!/usr/bin/env bash
# Put a tested branch on main, without a pull request, and clean up.
#
#   branch-to-main.sh [--dry-run] [--leave-folder] <branch> [<folder>]
#
#   <branch>        such as try/slow-tests, as it is called on GitHub
#   <folder>        where the work was done, default the current folder
#   --dry-run       do all the checks, and only say what would happen
#   --leave-folder  do not update the main folder, because something runs from
#                   it
#
# 1. Checks: the folder has exactly the commit that is on GitHub, main has not
#    moved on, and ci-ok passed on this commit.
# 2. Pushes the commit to main, never with force.
# 3. Waits for the run on main.
# 4. Only when that is green: deletes the branch on GitHub, and the runs of that
#    branch.
# 5. Updates the main folder with update-repos.sh.
#
# It stops at the first problem. After a stop in step 3 or later the work is on
# main already: solve the problem and start it again, and it goes on from there.
#
# Exit code: 0 done, 1 stopped. See howto/ci.md.
set -uo pipefail
export GIT_TERMINAL_PROMPT=0 # never wait for a password
here=$(cd "$(dirname "$0")" && pwd)

stop() {
  echo "STOPPED: $1" >&2
  exit 1
}

dry=
leave_folder=
while [[ ${1:-} == -* ]]; do
  case $1 in
    --dry-run) dry=yes ;;
    --leave-folder) leave_folder=yes ;;
    -h | --help)
      sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'
      exit 0
      ;;
    *) stop "unknown option $1. See --help" ;;
  esac
  shift
done
[[ $# == 1 || $# == 2 ]] || stop "give the branch, and if needed the folder. See --help"
branch=$1
[[ $branch == try/?* ]] || stop "$branch is not a branch try/<name>"
cd "${2:-.}" || stop "no folder $2"

# ---- 1. checks ----

url=$(git remote get-url origin) || stop "no Git repo with a remote called origin"
repo=$(gh repo view "$url" --json nameWithOwner --jq .nameWithOwner) ||
  stop "GitHub did not answer, or does not know $url"
[[ -z $(git status --porcelain) ]] ||
  stop "this folder has changes that are not committed. Commit them, or have Git ignore them"
git fetch --quiet origin +refs/heads/main:refs/remotes/origin/main ||
  stop "cannot get main from GitHub"
main=$(git rev-parse origin/main)
commit=$(git rev-parse HEAD)
short=$(git rev-parse --short "$commit")

on_main=
if git merge-base --is-ancestor "$commit" "$main"; then on_main=yes; fi

remote=$(git ls-remote origin "refs/heads/$branch") || stop "cannot read the branches on GitHub"
remote=${remote%%[[:space:]]*}
if [[ -n $remote && $remote != "$commit" ]]; then
  stop "$branch on GitHub is at ${remote:0:7}, and this folder at $short. Only a commit that is on GitHub is tested: push first, or go to the folder of this branch"
fi
if [[ -z $remote && -z $on_main ]]; then
  stop "$branch is not on GitHub: push it first, and let CI run"
fi

if [[ -z $on_main ]]; then
  git merge-base --is-ancestor "$main" "$commit" ||
    stop "main has moved on since this branch was made. Put the branch on top of it (git rebase origin/main), push it again with --force-with-lease and wait for CI"

  busy=$(gh run list --repo "$repo" --branch "$branch" --commit "$commit" \
    --json status --jq 'any(.[]; .status != "completed")') || stop "GitHub did not answer"
  [[ $busy == false ]] || stop "CI is still busy on $short. Wait with $here/wait-for-ci.sh $branch"
  # 15368 is GitHub Actions
  passed=$(gh api "repos/$repo/commits/$commit/check-runs?check_name=ci-ok&app_id=15368&per_page=100" \
    --jq '.check_runs | max_by(.started_at) | .conclusion // "not finished, or never started"') ||
    stop "GitHub did not answer"
  [[ $passed == success ]] || stop "ci-ok did not pass on $short: $passed"

  needs_pr=$(gh api "repos/$repo/rules/branches/main" \
    --jq 'any(.[]; .type == "pull_request")') || stop "GitHub did not answer"
  [[ $needs_pr == false ]] ||
    stop "main of $repo only takes pull requests. See 'Protect main' in howto/ci.md"
fi

# The runs of this branch, and no others: not of a branch with the same name in
# a copy of the repo by someone else
runs_of_branch() {
  [[ $branch == try/?* ]] || return 1
  gh api --method GET --paginate "repos/$repo/actions/runs" -f branch="$branch" -F per_page=100 \
    --jq ".workflow_runs[] | select(.head_branch == \"$branch\") |
      select(.head_repository.full_name == \"$repo\") | .id"
}

if [[ -n $on_main ]]; then
  # The newest commit always gets a run, but GitHub can show it a few seconds
  # late. An older one without a run never gets one
  if [[ $commit != "$main" ]]; then
    tested=$(gh run list --repo "$repo" --branch main --commit "$commit" --event push \
      --json status --jq length) || stop "GitHub did not answer"
    [[ $tested != 0 ]] ||
      stop "$short is on main already, and has no run there to wait for. Does $branch have commits of its own?"
  fi
  echo "$short is on main already: $repo"
else
  echo "To main of $repo, tested as $branch:"
  git --no-pager log --format='  %h %s' "$main..$commit"
fi

folder=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
if [[ -n $dry ]]; then
  runs=$(runs_of_branch) || stop "GitHub did not answer"
  [[ -n $on_main ]] || echo "Would push $short to main"
  echo "Would wait for the run on main"
  [[ -z $remote ]] || echo "Would delete the branch $branch on GitHub"
  echo "Would delete the runs of $branch: $(grep -c . <<< "$runs")"
  [[ -n $leave_folder ]] || echo "Would update $folder"
  echo "Nothing was changed"
  exit 0
fi

# ---- 2. main ----

if [[ -z $on_main ]]; then
  git push --quiet origin "$commit:refs/heads/main" ||
    stop "main did not take it, see above. Nothing was changed"
  echo "main is now at $short"
fi

# ---- 3. the run on main ----

"$here/wait-for-ci.sh" "https://github.com/$repo/tree/main" 60m "$commit"
case $? in
  0) ;;
  1) stop "the run on main failed. $short is on main; $branch and its runs are still there" ;;
  *) stop "the run on main is not finished. $short is on main; start this again later to clean up" ;;
esac

# ---- 4. clean up ----

if [[ -n $remote ]]; then
  # only when nobody pushed to it in the meantime
  git push --quiet --force-with-lease="refs/heads/$branch:$commit" origin ":refs/heads/$branch" ||
    stop "could not delete $branch on GitHub, see above"
  echo "deleted     the branch $branch"
fi
runs=$(runs_of_branch) || stop "GitHub did not answer, so the runs of $branch are still there"
count=0
for id in $runs; do
  gh api --method DELETE "repos/$repo/actions/runs/$id" --silent ||
    stop "could not delete run $id of $branch"
  count=$((count + 1))
done
echo "deleted     the runs of $branch: $count"

# ---- 5. the main folder ----

note=
if [[ -z $leave_folder ]]; then
  "$here/update-repos.sh" "$folder" || note=". Only the folder was not updated: see the reason above"
fi
echo "DONE $short is on main of $repo$note"
