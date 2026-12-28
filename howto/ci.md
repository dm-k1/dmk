# CI on GitHub Actions

How my repos run their checks: only the checks a change needs, one job
(`ci-ok`) that sums them up, and a protected `main` that needs `ci-ok` to be
green before a pull request can merge.

## Install

Nothing to install locally. The workflows use `dorny/paths-filter` (pinned to
a commit) and the r-lib actions. `gh` is needed for the ruleset below.

## Set up

Copy `.github/workflows/` and `.github/scripts/` from dmk:

- `ci.yaml`: the only workflow with triggers (pull requests and pushes to
  `main`). It runs `changes` and `r-code`, then the checks that are needed,
  then `ci-ok`.
- `changed_code.R` (in `scripts/`): tells a changed comment from changed code.
- `passed_before_merge.sh` (in `scripts/`): says whether the files of a merge
  already passed on the branch.
- `standalone_headers.R` (in `scripts/`): `lint.yaml` runs it to check the name
  and version of the standalone files ([versioning.md](versioning.md#standalone-files)).
  It passes when a package has none.
- `R-CMD-check.yaml`, `test-coverage.yaml`, `lint.yaml`, `format-check.yaml`,
  `pkgdown.yaml`: reusable workflows (`on: workflow_call`) that `ci.yaml`
  calls. `R-CMD-check.yaml` and `test-coverage.yaml` also run every week
  ([New versions of dependencies](#new-versions-of-dependencies)).

Coverage works with or without a Codecov token:

- **Without a token:** the tests still run and must pass, but Codecov refuses
  the upload ("Token required - not valid tokenless upload"), so there is no
  coverage report. The upload error does not fail the check.
- **With a token:** get one at codecov.io (log in with GitHub, add the repo)
  and add it as the repo secret `CODECOV_TOKEN` (Settings → Secrets and
  variables → Actions, or `gh secret set CODECOV_TOKEN`). Then reports appear
  and an upload error fails the check. Private repos always need the token.

## Use

### Run only the checks a change needs

The `changes` job lists, per check, the files that can make it fail. A check
runs only when one of its files changed; on a pull request the change is
compared with the base branch, on a push with the previous commit.

```yaml
jobs:
  changes:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      pull-requests: read
    outputs:
      r_check: ${{ steps.filter.outputs.r_check }}
      lint: ${{ steps.filter.outputs.lint }}
    steps:
      - uses: actions/checkout@v6
      - uses: dorny/paths-filter@ceb8a2b8f2d89434be7ff52d3de7ec3738c5cc9d # v4.0.3
        id: filter
        with:
          filters: |
            r_check:
              - 'R/**'
              - 'tests/**'
              - 'DESCRIPTION'
              - '.github/workflows/R-CMD-check.yaml'
              - '.github/workflows/ci.yaml'
            lint:
              - '**.R'
              - '**.Rmd'
              - '.lintr'
              - '.github/workflows/lint.yaml'
              - '.github/workflows/ci.yaml'

  R-CMD-check:
    needs: changes
    if: needs.changes.outputs.r_check == 'true'
    uses: ./.github/workflows/R-CMD-check.yaml

  lint:
    needs: changes
    if: needs.changes.outputs.lint == 'true'
    uses: ./.github/workflows/lint.yaml
```

The full list (also `coverage`, `format` and `pkgdown`) is in dmk's
`ci.yaml`. To add a check: a reusable workflow, a filter with its files, an
output, a job, and the job's name in the `needs` of `ci-ok`. Every filter
lists its own workflow file and `ci.yaml`, so a change to CI runs the checks
it touches.

### Run the tests only when the code changed

The filters above see files, not what changed inside them, so one changed
comment would run every test. In dmk the `r-code` job looks inside the `.R`
files in `R/` and `tests/`:

| Changed in an `.R` file | lint, format | R CMD check, pkgdown | test coverage |
|---|---|---|---|
| the code | yes | yes (pkgdown: only for `R/`) | yes |
| roxygen comments (`#'`) | yes | yes: they make the help pages | no |
| other comments, layout | yes | no | no |

It does the same for `DESCRIPTION`: a new version, date, title, description,
author or link does not start the test coverage, any other line does. R CMD
check, lint and pkgdown run for every change in it. The lines are in
`not_tested` in the script. If a test reads one of them, such as the version,
take it out of that list.

`.github/scripts/changed_code.R` decides. It parses the file before and after
and compares the code without comments, so a `#` inside a string still counts
as code. When unsure (a new or deleted file, one that does not parse, an
unknown earlier commit) it says `code`. Try it on the last commit:

```sh
Rscript .github/scripts/changed_code.R HEAD~1 R tests DESCRIPTION
```

It prints `code`, `docs` or `comments` for each changed file. In `ci.yaml`:

- The checks' own filters list the other files only: `'R/**/!(*.R)'` instead
  of `'R/**'`. The check runs when its filter or `r-code` says so:

  ```yaml
    test-coverage:
      needs: [changes, r-code]
      if: >-
        needs.changes.outputs.coverage == 'true' ||
        needs.r-code.outputs.code == 'true'
  ```

- `r-code` is a separate job because installing R takes about half a minute;
  lint and format do not wait for it. Its steps have the `if`, not the job: a
  skipped job also skips the jobs that need it.
- `r-code` is in the `needs` of `ci-ok`, so if it fails, `ci-ok` does too.
- On a pull request it compares with `HEAD^1`: GitHub checks out the pull
  request merged into the base branch, so the first parent is that branch.
- **`inst/` starts the tests too**, except the word list: apps, Stan models and
  examples there are often what the tests use. Without it, 31 of the 73 changes
  to `inst/` in reprokit would not have started the coverage.
- **A file read as text keeps counting by file.** If a test or the docs read
  a source file as text, its comments matter: in flatcor the README shows
  `inst/examples/quick_start.R`, and in reprokit
  `tests/testthat/test-app-text.R` reads the app's source, so `inst/**` there
  must never get this rule. Before using it in a repo, search the tests for
  `readLines`, `readChar` or `parse` on source files and leave those files
  out. In dmk only `README.Rmd` reads the standalone files (their license
  headers), and the README is not built in CI.

### Not again after a merge

A merge usually gives `main` exactly the files that just passed on the branch,
so the same checks would run twice. `passed_before_merge.sh` prints `true` when

- the push is one merge commit,
- its files are the same as those of the merged branch, and
- `ci-ok` passed on that branch.

Then only pkgdown runs, because it publishes the website from `main`. In every
other case, also after a squash merge, the checks run as usual. In `ci.yaml`, the
`changes` job needs `checks: read` and `fetch-depth: 2`, and passes the answer on:

```yaml
      - id: merged
        name: Did these files already pass on the branch?
        if: github.event_name == 'push'
        env:
          GH_TOKEN: ${{ github.token }}
          BEFORE: ${{ github.event.before }}
        run: echo "passed=$(.github/scripts/passed_before_merge.sh "$BEFORE")" >> "$GITHUB_OUTPUT"
```

The other checks then start with
`if: needs.changes.outputs.passed != 'true' && ...`.

The second run can only find something outside the files, such as a new version of
a dependency or a package that is missing on GitHub. From November to December 2026
that happened in 1 of 44 merges. The weekly runs are there for this, so do not
leave those out.

Codecov gets no new report from such a merge. It compares with an earlier commit
instead, and the weekly run on `main` brings the number up to date. To do that
sooner: `gh workflow run test-coverage.yaml`.

### One check that sums them up: `ci-ok`

A skipped job never reports, so branch protection cannot require the
separate checks. `ci-ok` always runs and fails only when a needed check failed
or was cancelled; a skipped check counts as passed.

```yaml
  ci-ok:
    needs: [changes, r-code, R-CMD-check, test-coverage, format-check, lint, pkgdown]
    if: always()
    runs-on: ubuntu-latest
    steps:
      - name: Every needed check passed
        if: contains(needs.*.result, 'failure') || contains(needs.*.result, 'cancelled')
        run: |
          echo "::error::A check failed or was cancelled: see the jobs above"
          exit 1
      - run: echo "All needed checks passed (skipped ones were not needed)"
```

### Protect main

Once the repo is on GitHub and `ci.yaml` has run at least once, add the
ruleset "Protect main" (as on dmk and cached). It blocks direct pushes, force
pushes and deleting `main`, and a pull request merges only when `ci-ok` is
green. No review is required, because I am the only author.

```sh
repo=dm-k1/<name>
gh repo edit "$repo" --delete-branch-on-merge
gh api --method POST "repos/$repo/rulesets" --input - <<'EOF'
{
  "name": "Protect main",
  "target": "branch",
  "enforcement": "active",
  "conditions": {"ref_name": {"include": ["~DEFAULT_BRANCH"], "exclude": []}},
  "rules": [
    {"type": "deletion"},
    {"type": "non_fast_forward"},
    {"type": "pull_request", "parameters": {
      "required_approving_review_count": 0,
      "dismiss_stale_reviews_on_push": false,
      "require_code_owner_review": false,
      "require_last_push_approval": false,
      "required_review_thread_resolution": false,
      "allowed_merge_methods": ["merge", "squash", "rebase"]
    }},
    {"type": "required_status_checks", "parameters": {
      "strict_required_status_checks_policy": false,
      "required_status_checks": [{"context": "ci-ok", "integration_id": 15368}]
    }}
  ]
}
EOF
```

`integration_id` 15368 is GitHub Actions, so only a `ci-ok` reported by
Actions counts. Check the result with `gh api "repos/$repo/rulesets"`, or on
GitHub under Settings → Rules → Rulesets.

### Merge by itself once green

Allow it once per repo, then turn it on per pull request, after I say it may
merge:

```sh
gh repo edit "$repo" --enable-auto-merge
gh pr merge <number> --auto --merge
```

GitHub then merges as soon as `ci-ok` is green, and waits while it is red. It
does not wait for checks outside `ci-ok`, such as `codecov/patch`: look at
those before turning it on. It needs the ruleset above: without a required check there is nothing
to wait for, and the pull request merges at once.

### For scripts: is every function there?

A script with a typo such as `mutat()`, or with a function that was renamed
elsewhere, only fails when that line runs. `missing_functions()` finds these in
seconds, without running anything. For a package `R CMD check` does this; for a
project of scripts, copy the function into it:

```r
usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")
```

or download `R/standalone-dmk-missing-functions.R` to `ci/`. Then `ci/static_check.R`:

```r
source("ci/standalone-dmk-missing-functions.R")
files <- list.files(c("shared", "studies", "tests"), "[.]R$",
  recursive = TRUE, full.names = TRUE
)
# testthat attaches itself, so no file says library(testthat)
missing <- missing_functions(files, packages = "testthat")
if (nrow(missing) > 0) {
  print(missing)
  quit(status = 1)
}
```

Run it on your own computer before a push, and as a step on GitHub:

```yaml
      - name: Is every function there?
        run: Rscript ci/static_check.R
```

- Give it all files that are used together, or it reports the functions of the
  files you left out.

`script_problems(files)` does the same for the order and the arguments: something
that is used before the line that makes it, or a call to one of your own functions
with a wrong or lacking argument. Copy it with
`usethis::use_standalone("dm-k1/dmk", "dmk-script-problems")`, and add it to
`ci/static_check.R` in the same way.

What these two cannot see, such as a wrong column name, `dry_run_script()` finds by
running the script with quick stand-ins for its slow functions:

```r
dmk::dry_run_script("analysis.R", replace = list(slow_fit = readRDS("small_fit.rds")))
```

Do this on your own computer, before you start a long run.
- It looks in the packages themselves, so they must be installed where it runs.
- It does not see a variable that does not exist: that looks the same as a
  column name. The tests find those.

For shell scripts, use ShellCheck: see [shell.md](shell.md#check-a-script-for-mistakes-shellcheck).

### Tests outside a package: use edition 3

In a package, `DESCRIPTION` says that the tests use testthat's edition 3. A
project of scripts has no such line, so its tests use edition 2. There,
`tolerance` in `expect_equal()` is absolute, and a wrong small number can pass:

```r
expect_equal(0.0110, 0.0105, tolerance = 0.001) # 5% off: passes in edition 2
```

Put this in a helper file next to the tests, such as `tests/helper.R`:

```r
testthat::local_edition(3, .env = testthat::teardown_env())
```

In edition 3 the tolerance is relative, but only when the expected number is
larger than the tolerance: `expect_equal(2e-4, 1e-4, tolerance = 0.001)` still
passes. So compare small numbers as a ratio with 1:

```r
expect_equal(estimate / expected, 1, tolerance = 0.001)
```

Tried with testthat 3.3.2. Source: <https://testthat.r-lib.org/articles/third-edition.html>

### For a simulation or pipeline: one small run of everything

The tests of a package do not show whether a long pipeline still works from
start to end. A smoke test does: the real script, on a design so small that
everything runs once with real fits. flatcor-simulation-studies has this as
`ci/smoke_test.R`. It takes an hour or more, so run it on GitHub, not on your
own computer:

1. Copy the code to `cache/smoke/`, so the test never touches real results.
2. Make the plans there small: the smallest rows that together have every
   method, every kind of data and every item. 2 datasets per task are usually
   enough, 3 when the kurtosis is needed. Take batches of 1, so that a task
   still has several batches. In the studies this took 56 minutes instead of
   about 95 with twice as many datasets (one run each).
3. Run the real script (`run.R`), then check three things: every study is
   finished and makes its tables, a second run has nothing left to do, and one
   dataset per study gives the same numbers again.

Run it with several workers, as in a real run: clashes over shared files only
show then. On a small runner, pretend to have more cores with
`R_PARALLELLY_AVAILABLECORES_SYSTEM=16`.

It is slow, so skip it when only text, comments or tests differ from `main`:
the tests have a step of their own, and the smoke test does not use them. This
needs `fetch-depth: 0` at the checkout, R, and `changed_code.R` in `ci/`:

```yaml
      - name: Does the smoke test need to run?
        id: smoke
        run: |
          base=$(git merge-base origin/main HEAD)
          files=$(git diff --name-only "$base" HEAD -- . \
            ':!*.R' ':!*.md' ':!.lintr' ':!air.toml' ':!.vscode' ':!.gitignore')
          code=$(Rscript ci/changed_code.R "$base")
          # not the tests
          code=$(printf '%s\n' "$code" | sed -n '\,[/[:space:]]tests/,d; /^code/p')
          if [ -n "$files$code" ]; then echo "run=true" >> "$GITHUB_OUTPUT"; fi
      - name: Smoke test
        if: steps.smoke.outputs.run == 'true'
        run: Rscript ci/smoke_test.R
```

Start here. The next section is only for when even the small run takes too long.

### For a slow pipeline: test only the parts that changed

When a small run of everything still takes an hour, test only the parts that
changed. flatcor-simulation-studies did this until December 2026, and then
went back to one small run, because that is much simpler. The template below is for a repo with one folder per
part (`studies/<part>/`).

Two things make it safe:

- **Compare with the last passed run, not the last push.** If run 2 fails and
  run 3 fixes something else, comparing run 3 with run 2 would skip what run
  2 changed. Comparing with the last commit on the branch that passed the
  workflow tests everything changed since the branch last passed.
- **When unsure, test everything:** no passed run yet, that commit no longer
  in the history (after a rebase), a part folder that is gone, or a changed
  file outside the part folders (shared code, the lockfile, the CI itself).
  A new branch has no passed run yet, so its first run tests everything.

A changed comment is not a changed part. One comment in shared code would set
off the test of every part, so the script asks `changed_code.R` (copy it
to `ci/`) which `.R` files have changed code. Other files, such as `.sh`,
still count by file.

`ci/changed_parts.sh`:

```sh
#!/bin/sh
# Prints the parts to test, one per line, or "all". Nothing printed: no file
# a test reads changed.
#   ci/changed_parts.sh           compare with the last passed run of check.yml
#   ci/changed_parts.sh <commit>  compare with that commit (to try it out)
# Needs GH_TOKEN, GITHUB_REPOSITORY and GITHUB_REF_NAME (set in Actions),
# unless a commit is given.
set -e

base=$1
if [ -z "$base" ]; then
  base=$(gh run list -R "$GITHUB_REPOSITORY" --workflow check.yml \
    --branch "$GITHUB_REF_NAME" --status success --limit 1 \
    --json headSha -q '.[0].headSha // empty')
fi
if [ -z "$base" ] || ! git cat-file -e "$base^{commit}" 2>/dev/null; then
  echo "No passed run to compare with: test everything" >&2
  echo all
  exit 0
fi
echo "Compared with $base, the last commit that passed" >&2

# what a changed file sets off: one part, or "all"
part_of() {
  case "$1" in
    studies/*/*)
      part=${1#studies/}
      part=${part%%/*}
      if [ -d "studies/$part" ]; then echo "$part"; else echo all; fi
      ;;
    *) echo all ;;
  esac
}

# files no test reads never count
files=$(git diff --name-only --no-renames "$base" HEAD -- . \
  ':!*.R' ':!*.md' ':!docs' ':!.github' ':!.lintr')
# of the .R files, only those with changed code
r_files=$(Rscript ci/changed_code.R "$base" .)
r_files=$(printf '%s\n' "$r_files" | sed -n "s/^code$(printf '\t')//p")
parts=$(
  printf '%s\n' "$files" "$r_files" | sed '/^$/d' |
    while read -r file; do part_of "$file"; done | sort -u
)
if echo "$parts" | grep -qx all; then echo all; elif [ -n "$parts" ]; then echo "$parts"; fi
```

In the workflow, the job needs the whole history and may read the runs:

```yaml
permissions:
  contents: read
  actions: read     # gh run list

jobs:
  test:
    runs-on: ubuntu-latest
    env:
      GH_TOKEN: ${{ github.token }}
    steps:
      - uses: actions/checkout@v6
        with:
          fetch-depth: 0   # to compare with earlier commits
      - uses: r-lib/actions/setup-r@v2
      - name: What changed since the last passed run?
        run: |
          ci/changed_parts.sh > "$RUNNER_TEMP/parts"
          cat "$RUNNER_TEMP/parts"
      - name: Test those parts
        run: |
          while read -r part; do
            Rscript run_tests.R "$part"   # "all": every part
          done < "$RUNNER_TEMP/parts"
```

Try the script locally against a commit before relying on it:
`ci/changed_parts.sh main~3`.

To leave out a folder in a pattern with a wildcard, end it with `/*`:
`':!project_*/docs'` misses the files inside those folders, while
`':!project_*/docs/*'` leaves them out. A plain name such as `':!docs'` works
as it is.

Extensions, when needed:

- a part that other parts use: after the list, add the parts that depend on
  a changed one;
- several projects with parts each: print `project part part` per line.

### For separate workflows: one shared "what changed?" job

Untested in a real repo: this was tried on copies of reprokit and crew.remote
only, and is not used anywhere yet.

dmk runs every check from one `ci.yaml`, so one `r-code` job answers for all
of them. A repo with a workflow per check can share the answer through a
reusable workflow, `.github/workflows/what-changed.yaml`. It installs R only
when R files are all that changed; anything else counts as code at once.

```yaml
name: What changed

on:
  workflow_call:
    outputs:
      code:
        value: ${{ jobs.what-changed.outputs.code }}
      docs:
        value: ${{ jobs.what-changed.outputs.docs }}

jobs:
  what-changed:
    runs-on: ubuntu-latest
    outputs:
      code: ${{ steps.files.outputs.code == 'true' || steps.r.outputs.code == 'true' }}
      docs: ${{ steps.r.outputs.docs == 'true' }}
    env:
      BASE: ${{ github.event_name == 'pull_request' && 'HEAD^1' || github.event.before }}
    steps:
      - uses: actions/checkout@v6
        with:
          fetch-depth: 0   # to compare with the earlier commit

      - id: files
        name: Anything changed besides R files?
        run: |
          if ! git cat-file -e "$BASE^{commit}" 2>/dev/null; then
            echo "Unknown earlier commit: count it as code"
            echo "code=true" >> "$GITHUB_OUTPUT"
          elif [ -n "$(git diff --name-only "$BASE" HEAD -- . ':!R/*.R' ':!tests/*.R')" ]; then
            echo "Other files changed: count it as code"
            echo "code=true" >> "$GITHUB_OUTPUT"
          fi

      - uses: r-lib/actions/setup-r@v2
        if: steps.files.outputs.code != 'true'

      - id: r
        if: steps.files.outputs.code != 'true'
        run: |
          Rscript .github/scripts/changed_code.R "$BASE" R tests > "$RUNNER_TEMP/kinds"
          cat "$RUNNER_TEMP/kinds"
          for kind in code docs; do
            if grep -q "^$kind" "$RUNNER_TEMP/kinds"; then
              echo "$kind=true" >> "$GITHUB_OUTPUT"
            fi
          done
```

Each slow workflow runs it first and waits for it:

```yaml
jobs:
  what-changed:
    uses: ./.github/workflows/what-changed.yaml

  test-coverage:
    needs: what-changed
    if: needs.what-changed.outputs.code == 'true'
    runs-on: ubuntu-latest
    steps: ...
```

Lint and format leave it out and run on every change. A file read as text
(see above) must stay outside the `':!R/*.R' ':!tests/*.R'` patterns, so that
it still counts by file.

### `ci-ok` when a test runs in another workflow

Sometimes another workflow does the test for some commits, such as an image
build that also tests the new image. That workflow only runs for some changes,
so it cannot be required itself. Let `ci-ok` wait for it instead:

```yaml
      - name: The image build of this commit passed, if there is one
        run: |
          build=$(gh run list -R "$GITHUB_REPOSITORY" --workflow image.yml \
            --commit "$GITHUB_SHA" --limit 1 --json databaseId -q '.[0].databaseId // empty')
          if [ -z "$build" ]; then exit 0; fi
          gh run watch "$build" -R "$GITHUB_REPOSITORY" --exit-status --interval 60 > /dev/null
```

Give `ci-ok` a `timeout-minutes` longer than that workflow takes, and
`GH_TOKEN: ${{ github.token }}` with `actions: read`.

When the other workflow only builds the image, let the test job itself wait for
it and then test in the new image: `ci/wait_for_image.sh` in
flatcor-simulation-studies.

### New versions of dependencies

Every Monday the tests run with the newest version of every dependency, even
when nothing changed in the package. If that run fails and the last one passed,
a dependency is the likely cause: compare "Session info" in the two logs. A
badge in the README shows the result ([packages.md](packages.md#badges)).

```yaml
on:
  workflow_call:
  schedule:
    - cron: "0 6 * * 1"  # weekly: catch breakage from dependency updates
```

- GitHub notifies whoever made the schedule, if Actions notifications are on in
  the GitHub settings.
- In a public repo the schedule stops after 60 days without activity. Turn it
  on again with `gh workflow enable R-CMD-check.yaml`, and the same for
  `test-coverage.yaml`.
- Pull requests use a fixed CmdStan, the weekly run the newest (see
  `test-coverage.yaml`). When a new one passes, raise the fixed number.
- Schedules run only from `main`, so a new one starts after the merge.

Source: <https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule>

### When the website build cannot download a file

Only for packages with a pkgdown website. While it builds the site, pkgdown
downloads small files from outside servers (jsdelivr, cdnjs). Sometimes such a
server refuses for a moment (`403 Forbidden`), and the check goes red while
nothing is wrong with the package.

This step downloads the files first, at most 3 times with 30 seconds in
between. pkgdown keeps them, so the build does not need the server again. Put
it in `pkgdown.yaml`, just before "Build site" (dmk's own file has it):

```yaml
      # An outside server sometimes refuses a file for a moment. pkgdown keeps what it downloaded,
      # so the build below does not need the server again
      - name: Download what the site needs, at most 3 tries
        run: |
          for (try in 1:3) {
            problem <- tryCatch(
              {
                pkgdown::init_site(override = list(destination = tempfile("site-")))
                NULL
              },
              error = identity
            )
            if (is.null(problem)) break
            if (try == 3) stop(problem)
            message("Try ", try, " failed: ", conditionMessage(problem))
            unlink(tools::R_user_dir("pkgdown", "cache"), recursive = TRUE)
            Sys.sleep(30)
          }
        shell: Rscript {0}
```

- A real mistake in the website still fails, at once in "Build site". Only a
  `_pkgdown.yml` that cannot be read fails a minute later, after the 3 tries.
- It does not help when a server is down for longer. Run the failed check again
  later.
- Tried with pkgdown 2.2.1.

### Wait for the result without asking over and over

Asking GitHub every few seconds whether CI is done uses up the hourly call
limit. `gh event listen` keeps one connection open instead, and GitHub sends an
event when a CI run completes. [wait-for-ci.sh](wait-for-ci.sh) sleeps on that
and prints which checks passed or failed:

```bash
~/github/packages/dmk/howto/wait-for-ci.sh https://github.com/dm-k1/dmk/pull/6
```

The exit code is 0 when all passed, 1 when a check failed and 2 when CI was not
finished after 60 minutes (a second argument, such as `90m`, changes that). On
a run of 13 minutes it read the checks 3 times.

- Needs `jq` and a `gh` that has `gh event` (it is in 2.107.0). It is a preview,
  so it can change, and an account needs access to it.
- It works for pull requests, not for a push to `main`.
- An event is lost when the connection drops at that moment. The longest wait
  is there for that: the checks are read one last time when it ends.

## Not this

- Dependabot or Renovate for new versions of R packages: neither supports R.
- Finding changed comments with `grep '^#'` on the diff: a line that starts
  with `#` inside a string is code. Let R parse the file.
- Requiring each check in branch protection: a skipped check then blocks the
  merge forever. Require `ci-ok` only.
- `paths:` or `paths-ignore:` on the workflow trigger: a workflow that does
  not start never reports, which has the same problem.
- Running the full check locally before every push: the pull request's CI is
  the check.
- `gh pr checks --watch`, `gh run watch` or a loop with a short `sleep` to wait
  for a pull request: they ask again every few seconds. Use `wait-for-ci.sh`.
