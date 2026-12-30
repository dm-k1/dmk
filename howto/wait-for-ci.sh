#!/usr/bin/env bash
# Sleep until CI has finished on a pull request or a branch, then print the
# result.
#
#   wait-for-ci.sh <pull request url> [longest wait, default 60m]
#   wait-for-ci.sh <branch> [longest wait] [commit, default the newest one]
#
# A branch is a name such as try/slow-tests, in the repo of the current folder,
# or a link such as https://github.com/<owner>/<repo>/tree/try/slow-tests.
#
# Pull request: GitHub sends an event when a CI run completes, so nothing is
# asked over and over. The checks are read when the listener connects and after
# each event.
# Branch: GitHub has no such event. It sleeps as long as the last runs that
# passed took, and then looks once every 2 minutes.
#
# Exit code: 0 all passed, 1 a check failed, 2 not finished (the wait was too
# long, or the listener could not start). With 2 it prints the checks that have
# not passed yet: 2 does not mean that CI is red.
set -u
if [[ $# == 0 || $1 == -h || $1 == --help ]]; then
  sed -n '2,/^set -u/p' "$0" | sed '$d; s/^# \{0,1\}//'
  exit 2
fi
url=$1
longest=${2:-60m}

# ---- a branch ----

# "90m" or "1h30m" in seconds
to_seconds() {
  local rest=$1 total=0
  while [[ $rest =~ ^([0-9]+)([hms])(.*)$ ]]; do
    case ${BASH_REMATCH[2]} in
      h) total=$((total + 3600 * 10#${BASH_REMATCH[1]})) ;;
      m) total=$((total + 60 * 10#${BASH_REMATCH[1]})) ;;
      s) total=$((total + 10#${BASH_REMATCH[1]})) ;;
    esac
    rest=${BASH_REMATCH[3]}
  done
  [[ -z $rest && $total -gt 0 ]] && echo "$total"
}

# How many seconds do the runs normally take? The middle one of the last 5 that
# passed, of the slowest workflow. Main has its own, because it skips what
# already passed on a branch. 0 when there are none
normal_time() {
  gh run list --repo "$repo" --status success --limit 100 \
    --json event,headBranch,workflowName,startedAt,updatedAt 2> /dev/null |
    jq --arg main "$([[ $branch == main ]] && echo yes)" '
      [.[] | select(.event == "push" or .event == "pull_request")
           | select((.headBranch == "main") == ($main == "yes"))
           | {name: .workflowName,
              took: ((.updatedAt | fromdateiso8601) - (.startedAt | fromdateiso8601))}]
      | group_by(.name) | map(.[:5] | map(.took) | sort | .[length / 2 | floor])
      | max // 0' 2> /dev/null || echo 0
}

# The newest run of every workflow that a push of this commit started. Not those
# started by hand
read_runs() {
  local sha=$commit
  if [[ -z $sha ]]; then
    sha=$(gh api "repos/$repo/commits/heads/$branch" --jq .sha 2> /dev/null) || return 1
  fi
  gh run list --repo "$repo" --branch "$branch" --commit "$sha" --event push --limit 50 \
    --json databaseId,workflowName,status,conclusion,url,startedAt,headSha 2> /dev/null |
    jq -e 'group_by(.workflowName) | map(max_by(.databaseId))' 2> /dev/null
}

# In jq: what the status and conclusion of a run or job mean, in the words of
# `gh pr checks`
# shellcheck disable=SC2016 # not for the shell
bucket='def bucket:
  if .status != "completed" then "pending"
  elif .conclusion == "success" then "pass"
  elif .conclusion == "cancelled" then "cancel"
  elif .conclusion == "skipped" or .conclusion == "neutral" then "skipping"
  else "fail" end;'

# One line per check: the bucket, the name and the link. First the runs
# themselves, because a run can fail without any job. Then their jobs, and the
# checks from outside, such as Codecov
read_checks() {
  local id sha
  jq -r "$bucket"' .[] | [bucket, "all of " + .workflowName, .url] | @tsv' <<< "$runs"
  for id in $(jq -r '.[].databaseId' <<< "$runs"); do
    gh run view "$id" --repo "$repo" --json jobs 2> /dev/null |
      jq -r "$bucket"' .jobs[] | [bucket, .name, .url] | @tsv' || return 1
  done
  sha=$(jq -r '.[0].headSha' <<< "$runs")
  # 15368 is GitHub Actions
  gh api "repos/$repo/commits/$sha/check-runs?per_page=100" 2> /dev/null |
    jq -r "$bucket"' .check_runs[] | select(.app.id != 15368) |
      [bucket, .name, .html_url] | @tsv' || return 1
  gh api "repos/$repo/commits/$sha/status?per_page=100" 2> /dev/null |
    jq -r '.statuses[] | [
      (if .state == "success" then "pass" elif .state == "pending" then "pending"
       else "fail" end), .context, .target_url // ""] | @tsv' || return 1
}

wait_for_branch() {
  local limit every=${LOOK_EVERY:-120} normal busy pause checks="" runs=""
  set -o pipefail # when GitHub does not answer, that must not look like no checks
  if ! limit=$(to_seconds "$longest"); then
    echo "Not a time: $longest. Write it as 90m or 1h30m" >&2
    exit 2
  fi
  if ! gh api "repos/$repo/commits/${commit:-heads/$branch}" --silent 2> /dev/null; then
    echo "NOT FINISHED: GitHub does not show $branch ${commit:+with commit $commit }in $repo" >&2
    exit 2
  fi
  normal=$(normal_time)
  # how long the run is already busy
  runs=$(read_runs) || runs="[]"
  busy=$(jq '[.[].startedAt | now - fromdateiso8601] | max // 0 | floor' <<< "$runs")
  pause=$((normal - busy))
  if ((normal > 0)); then
    echo "$(date +%T) $branch in $repo: a run normally takes $(((normal + 59) / 60)) minutes"
  else
    echo "$(date +%T) $branch in $repo: no earlier runs to go by, so it looks every $every seconds"
  fi
  while true; do
    if runs=$(read_runs) && jq -e 'length > 0 and all(.status == "completed")' \
      <<< "$runs" > /dev/null; then
      if checks=$(read_checks) && ! grep -q '^pending' <<< "$checks"; then
        sort <<< "$checks"
        if grep -qE '^(fail|cancel)' <<< "$checks"; then
          echo "FAILED $branch"
          exit 1
        fi
        echo "PASSED $branch"
        exit 0
      fi
    fi
    ((SECONDS < limit)) || break
    ((pause >= every)) || pause=$every
    ((SECONDS + pause <= limit)) || pause=$((limit - SECONDS))
    sleep "$pause"
    pause=$every
  done
  [[ -n $runs ]] && read_checks | grep -vE '^(pass|skipping)' | sort
  echo "NOT FINISHED $branch: a CI run or a check above is still busy, there is no run, or GitHub did not answer"
  exit 2
}

if [[ ! $url =~ /pull/[0-9]+ ]]; then
  commit=${3:-}
  if [[ $url =~ ^https://github\.com/([^/]+/[^/]+)/tree/(.+)$ ]]; then
    repo=${BASH_REMATCH[1]}
    branch=${BASH_REMATCH[2]}
  else
    branch=$url
    if ! repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner); then
      echo "Run this in the folder of the repo, or give a link to the branch" >&2
      exit 2
    fi
  fi
  wait_for_branch
fi

# ---- a pull request ----

dir=$(mktemp -d)
mkfifo "$dir/events"
gh event listen --resource "$url" --follow --timeout "$longest" \
  --event com.github.pull_request.check_suite.status.changed.v1 \
  > "$dir/events" 2>&1 &
listener=$!
# shellcheck disable=SC2329 # used by trap
stop() {
  kill "$listener" 2> /dev/null
  wait "$listener" 2> /dev/null
  rm -rf "$dir"
}
trap stop EXIT

# Has every CI run of the pull request finished? The list of checks alone does
# not tell: just after failed checks are started again, it can have only a check
# from outside, such as Codecov. When GitHub does not answer, the answer is no.
runs_finished() {
  local commit runs
  commit=$(gh pr view "$url" --json headRefOid --jq .headRefOid 2> /dev/null) || return 1
  runs=$(gh run list --repo "${url%/pull/*}" --commit "$commit" --limit 50 \
    --json status,event 2> /dev/null) || return 1
  # not the runs started by hand on the branch
  jq -e '[.[] | select(.event | startswith("pull_request"))] | all(.status == "completed")' \
    <<< "$runs" > /dev/null 2>&1
}

# Stops the script when all checks have finished, otherwise does nothing
finish_if_done() {
  runs_finished || return 0
  checks=$(gh pr checks "$url" --json name,bucket,link 2> /dev/null)
  jq -e 'length > 0 and all(.bucket != "pending")' <<< "$checks" > /dev/null 2>&1 ||
    return 0
  jq -r '.[] | [.bucket, .name, .link] | @tsv' <<< "$checks" | sort
  if jq -e 'any(.bucket == "fail" or .bucket == "cancel")' <<< "$checks" > /dev/null; then
    echo "FAILED $url"
    exit 1
  fi
  echo "PASSED $url"
  exit 0
}

while IFS= read -r line; do
  echo "$(date +%T) ${line:0:120}"
  finish_if_done
  # Checks from outside Actions (Codecov) can come in just after the event and
  # send none themselves, so look one more time
  if [[ $line == "{"* ]]; then
    sleep "${WAIT_AFTER_EVENT:-60}"
    finish_if_done
  fi
done < "$dir/events"

finish_if_done
gh pr checks "$url" --json name,bucket,link 2> /dev/null |
  jq -r '.[] | select(.bucket != "pass" and .bucket != "skipping") |
    [.bucket, .name, .link] | @tsv' | sort
echo "NOT FINISHED $url: a CI run or a check above is still busy, or GitHub did not answer"
exit 2
