#!/usr/bin/env bash
# Sleep until every check on a pull request has finished, then print the result.
#
# GitHub sends an event when a CI run completes, so nothing is asked over and
# over. The checks are read when the listener connects and after each event.
#
#   wait-for-ci.sh <pull request url> [longest wait, default 60m]
#
# Exit code: 0 all passed, 1 a check failed, 2 not finished (the wait was too
# long, or the listener could not start).
set -u
url=$1
longest=${2:-60m}

dir=$(mktemp -d)
mkfifo "$dir/events"
gh event listen --resource "$url" --follow --timeout "$longest" \
  --event com.github.pull_request.check_suite.status.changed.v1 \
  > "$dir/events" 2>&1 &
listener=$!
stop() {
  kill "$listener" 2> /dev/null
  wait "$listener" 2> /dev/null
  rm -rf "$dir"
}
trap stop EXIT

# Stops the script when all checks have finished, otherwise does nothing
finish_if_done() {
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
echo "NOT FINISHED $url"
exit 2
