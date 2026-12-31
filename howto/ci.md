# CI on GitHub Actions

How to set up checks on GitHub: only the checks a change needs, one job
(`ci-ok`) that sums them up, and a protected `main` that only takes work on
which `ci-ok` is green. Work gets there from a [`try/` branch](try-branches.md),
or with a pull request.

This page is for every repo. What to check depends on the kind of repo:

| Repo | Its checks |
|---|---|
| an R package | [ci-packages.md](ci-packages.md): R CMD check, tests, lint, website |
| a simulation study, or a paper | [ci-studies.md](ci-studies.md): a small run from start to end, the same versions as the real run |

## Find what you need

| I want to | Section |
|---|---|
| know if a repo needs CI at all | [Does it need CI?](#does-a-repo-need-ci) |
| run the checks without CI, as in a private repo | [checks-without-ci.md](checks-without-ci.md) |
| set this up in a repo | [Set up](#set-up) |
| get my work on `main` without a pull request | [try-branches.md](try-branches.md) |
| see before a push which checks will run | [mise.md](mise.md) |
| add, change or remove a check | [Run only the checks a change needs](#run-only-the-checks-a-change-needs) |
| know why a check ran, or did not | [Why did a check run?](#why-did-a-check-run) |
| be sure that new rules choose the right checks | [Test new CI rules](#test-new-ci-rules-before-trusting-them) |
| not run everything again on `main` | [On main](#on-main-skip-checks-that-already-passed) |
| stop the old run when I push again | [Stop older runs](#stop-older-runs-of-a-branch) |
| merge two pull requests after each other | [On main](#on-main-skip-checks-that-already-passed) |
| keep red work off `main` | [`ci-ok`](#one-check-that-sums-them-up-ci-ok), [Protect main](#protect-main) |
| let a pull request merge once it is green | [Merge by itself](#merge-by-itself-once-green) |
| know when CI is done | [Wait for the result](#wait-for-the-result-without-asking-over-and-over) |
| stop a job that hangs while installing R or packages | [A job that hangs](#a-job-that-hangs-while-installing) |
| not run the tests for a comment or a new version number | [ci-packages.md](ci-packages.md#skip-the-slow-tests-when-no-code-changed) |
| test on Windows, Mac and other versions of R | [ci-packages.md](ci-packages.md#r-cmd-check-on-windows-mac-and-other-versions-of-r) |
| notice that a new version of a package breaks mine | [ci-packages.md](ci-packages.md#new-versions-of-dependencies) |

## Does a repo need CI?

| What is in the repo | CI |
|---|---|
| code that others use, or that results depend on | yes, the full checks |
| a paper or a study | yes, if it is public: see [ci-studies.md](ci-studies.md) |
| anything in a private repo | not recommended: check on your own computer, see [checks-without-ci.md](checks-without-ci.md) |
| only text with links, such as a profile or an overview | at most a link check once a week, nothing before `main` |
| a list or settings that something else checks, such as an R-universe registry | no |
| finished and quiet | no, until work on it starts again |

**Why not in a private repo?** Every run costs Actions minutes there, and each
job is rounded up to a whole minute. An account gets a limited amount for free
each month; a public repo is always free. Private code that others depend on can
be worth it.

## Install

Nothing to install locally, except for the preview ([mise.md](mise.md)). The
workflows use `dorny/paths-filter` (pinned to a commit) and the r-lib actions.
`gh` is needed for the ruleset below.

## Set up

1. The checks themselves: copy the files from [`ci-files/`](ci-files), for
   [a package](ci-packages.md#set-up), or for
   [a study or a paper](ci-studies.md#set-up).
2. Once CI has run on GitHub: [protect main](#protect-main).
3. If you use pull requests: allow them to
   [merge by themselves](#merge-by-itself-once-green).

There are two ways to choose the checks. A repo uses one of them, never both:
two lists would start to differ.

| | The list of files per check is in | Preview on your own computer |
|---|---|---|
| `paths-filter`, on this page | `ci.yaml` | no |
| mise: [mise.md](mise.md) | `mise.toml` | yes |

Everything else on this page is the same for both.

## Use

### Run only the checks a change needs

The `changes` job lists, per check, the files that can make it fail. A check
runs only when one of its files changed. What the change is compared with, says
`.github/scripts/compare_with.sh`:

| Push to | Compared with |
|---|---|
| a branch `try/<name>` | the commit where it left `main` |
| a pull request | the base branch |
| `main` | `main` before the push |

Never compare a branch with its previous push (`github.event.before`): a new
branch has none, and after a rewrite it is another version of the same work, so
checks would be skipped that `main` needs.

Shortened, for a repo that only has pull requests and `main`:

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

The full list (also `coverage`, `format` and `pkgdown`) is in
[`ci-files/package`](ci-files/package/.github/workflows/ci.yaml). To add a
check: a reusable workflow, a filter with its files, an output, a job, and the
job's name in the `needs` of `ci-ok`. Every filter lists its own workflow file
and `ci.yaml`, so a change to CI runs the checks it touches.

### Why did a check run?

With mise, the run's summary page on GitHub shows the table with reasons. With
`paths-filter`, open the run and look in two jobs:

- **`changes`**, step `dorny/paths-filter`: for every check `Filter lint = true`
  or `false`, with the files that matched.
- **`r-code`**: `code`, `docs` or `comments` for each R file and `DESCRIPTION`,
  and below that the files that can affect a slow test.

If a check ran for a file that cannot make it fail, take that file out of the
check's filter in `ci.yaml`. A change to `ci.yaml` itself runs every check.

### Test new CI rules before trusting them

**Problem.** A mistake in the rules is easy to miss: a check that should run is
skipped, and everything stays green.

**1. Old commits.** Let the old and the new rules choose for changes of the
past, and explain every difference. Commit the new rules first, then run this in
the repo (it needs uv, and works in temporary copies):

```sh
uv run path/to/dmk/snippets/replay_ci_choices.py origin/main HEAD 30
```

`DIFFER` means that the old and new rules choose differently, `DISAGREE` that
`paths-filter` and mise do.

**2. Made-up changes,** for what history does not have. Say beforehand what
should run:

- only a comment, only a test, only a new version number;
- an unknown file, a deleted file, a function that moved to another file;
- only the file with the rules itself;
- an earlier commit that is gone, or a program that is not installed.

**3. Mistakes on purpose.** Leave a check out of one list, or make a typo in a
mark: that must give an error.

**4. Windows line endings.** Windows ends a line with two characters, which can
break a script that reads files. Try it in a copy, because the setting changes
every file:

```sh
git clone -c core.autocrlf=true . /tmp/crlf
cd /tmp/crlf
Rscript -e 'devtools::test()'
```

Shell scripts do not run in that copy, and that is not a mistake: in CI they run
on Linux.

**What this does not show:** whether the jobs themselves work on GitHub. That
needs a push to a `try/` branch, or a pull request.

### On main: skip checks that already passed

**Problem.** `main` usually gets exactly the files that just passed on the
branch, so the same checks would run twice.

**How it works.** `.github/scripts/passed_before_merge.sh` says `true` in two
cases:

- **From a `try/` branch:** CI passed on exactly this commit, on that branch.
- **From a pull request:** the push is one merge commit, `main` now has the same
  files as the merged branch, and `ci-ok` passed on that branch.

Then only pkgdown runs, because it publishes the website from `main`. In every
other case, also after a squash merge or when GitHub does not answer, the checks
run as usual.

**Keep a pull request up to date with `main`.** If `main` got other changes in
the meantime, the merge gives a combination that was never tested, so everything
runs again, as it should. With two pull requests open: merge the first, bring
`main` into the second, let CI pass there, and then merge it:

```sh
git fetch
git merge origin/main
git push
```

**In `ci.yaml`.** The `changes` job needs `actions: read`, `checks: read` and
`fetch-depth: 0`, and passes the answer on:

```yaml
      - id: merged
        name: Did these files already pass on the branch?
        if: github.event_name == 'push' && github.ref == 'refs/heads/main'
        env:
          GH_TOKEN: ${{ github.token }}
          BEFORE: ${{ github.event.before }}
        run: echo "passed=$(.github/scripts/passed_before_merge.sh "$BEFORE")" >> "$GITHUB_OUTPUT"
```

The other checks then start with
`if: needs.changes.outputs.passed != 'true' && ...`.

**Watch out:**

- **Keep the weekly runs**
  ([New versions of dependencies](ci-packages.md#new-versions-of-dependencies)).
  A second run can only find something outside the files, such as a new version
  of a dependency or a package that is missing on GitHub. That is rare, and the
  weekly runs are there for it.
- **Codecov gets no new report** from such a push to `main`. It compares with an
  earlier commit instead, and the weekly run on `main` brings the number up to
  date. To do that sooner: `gh workflow run test-coverage.yaml`.

### Stop older runs of a branch

**Problem.** After a new push to a pull request or a `try/` branch, the run of
the previous push goes on, although nobody needs its result any more.

**How it works.** GitHub runs one workflow run at a time per `group`. In
`ci.yaml`, above `jobs:`:

```yaml
concurrency:
  group: ci-${{ github.event.pull_request.number || (github.event_name == 'push' && startsWith(github.ref, 'refs/heads/try/') && github.ref) || github.run_id }}
  cancel-in-progress: true
```

- The runs of one pull request share a group, and so do the pushes to one `try/`
  branch. A new push stops the old run.
- Every other run (a push to `main`, a weekly run, one started by hand) has its
  own number as group, so nothing stops it.
- `wait-for-ci.sh` can keep waiting: it looks at the newest commit only.

**Watch out:** do not use `github.ref` as the group for everything. All pushes
to `main` then share one, and with three merges shortly after each other GitHub
cancels the run that waits in the middle, also with `cancel-in-progress: false`.

**Jobs that must take turns**, such as publishing a website, do need one group
for all of `main`. Give that job `queue: max`: up to 100 runs then wait for
their turn, and none is cancelled. GitHub does not allow it together with
`cancel-in-progress: true`. The website job has it, in `pkgdown.yaml`:

```yaml
    concurrency:
      group: pkgdown-${{ github.ref == 'refs/heads/main' || github.run_id }}
      queue: max
```

**What only `main` may do**, such as publishing the website, gets
`if: github.ref == 'refs/heads/main'`. Not
`github.event_name != 'pull_request'`: a push to a `try/` branch would publish
untested pages.

`actionlint` 1.7.12 does not know `queue` yet and calls it an unexpected key.
That is not a mistake.

Source: <https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency>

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
ruleset "Protect main". GitHub then refuses:

- a commit on which `ci-ok` did not pass, or is still busy;
- a force push, so also a commit that is not on top of the newest `main`;
- deleting `main`.

So work gets there from a [`try/` branch](try-branches.md), or with a pull
request that is green.

```sh
repo=<owner>/<name>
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

**Pull requests only.** Where every change has to go through one, also turn on
"Require a pull request before merging" there. GitHub then refuses `try/`
branches. A repo that has it and wants to use `try/` branches turns it off,
after the new CI files are on its `main`.

### Merge by itself once green

Allow it once per repo, then turn it on per pull request that may merge:

```sh
gh repo edit "$repo" --enable-auto-merge
gh pr merge <number> --auto --merge
```

GitHub then merges as soon as `ci-ok` is green, and waits while it is red. It
does not wait for checks outside `ci-ok`, such as `codecov/patch`: look at those
before turning it on. It needs the ruleset above: without a required check there
is nothing to wait for, and the pull request merges at once.

### Wait for the result without asking over and over

Asking GitHub every few seconds whether CI is done uses up the hourly call
limit. `gh event listen` keeps one connection open instead, and GitHub sends an
event when a CI run completes. [wait-for-ci.sh](wait-for-ci.sh) sleeps on that
and prints which checks passed or failed:

```bash
path/to/dmk/howto/wait-for-ci.sh https://github.com/<owner>/<repo>/pull/6
```

For a [`try/` branch](try-branches.md), or `main`, give the name in the folder
of the repo, or a link:

```bash
path/to/dmk/howto/wait-for-ci.sh try/slow-tests
path/to/dmk/howto/wait-for-ci.sh https://github.com/<owner>/<repo>/tree/main
```

GitHub sends no events for a branch. The script then looks once every 2 minutes.
That is a few questions for a run of 10 minutes, and a run that skips most
checks is reported soon after it is done.

The exit code is 0 when all passed, 1 when a check failed and 2 when CI was not
finished after 30 minutes: then look whether a job hangs or is only slow. Does
CI in your repo normally take longer? Give a longer time as second argument,
such as `90m`.

- Needs `jq` and a `gh` that has `gh event` (it is in 2.107.0). It is a preview,
  so it can change, and an account needs access to it.
- **Exit code 2 is not a failure**, although a program that runs the script can
  show it as one. The script then lists the checks that have not passed yet.
- It finishes only when every CI run of the pull request has. So it can also be
  started right after `gh run rerun --failed`, when the list of checks is not
  complete yet.
- Runs started by hand do not count.
- For a pull request, an event is lost when the connection drops at that moment.
  The longest wait is there for that: the checks are read one last time when it
  ends.

### A job that hangs while installing

**Problem.** Installing R and the packages takes about a minute, but sometimes
the server that Ubuntu's files come from stalls, and the step takes ten times as
long or more. Without a limit GitHub lets a job run for 6 hours, and `ci-ok`
waits for it.

**How it works.** Both setup steps have a limit. When it is reached, the check
fails:

```yaml
- uses: r-lib/actions/setup-r@v2
  timeout-minutes: 10  # a stalled download, normally 1 minute
- uses: r-lib/actions/setup-r-dependencies@v2
  timeout-minutes: 10
```

**What to do.** If the red step is a setup step, or one has been busy for many
times its normal time, nothing is wrong with the code. Run only the failed jobs
again. The number is in the link of the run, and a run that is still busy has to
be stopped first:

```sh
gh run cancel <run id>
gh run rerun <run id> --failed
```

**Watch out:**

- The limit is on the setup steps, not on the whole job, so tests that take long
  are not stopped.
- A package that compiles many dependencies can need more than 10 minutes the
  first time. Give it a higher limit.

## Special case: every check in a workflow of its own

Only tried on copies of two repos, not used in a real one yet.

With one `ci.yaml` for every check, one job answers for all of them. A repo with
a workflow per check can share the answer through a reusable workflow,
`.github/workflows/what-changed.yaml`. It installs R only when R files are all
that changed; anything else counts as code at once.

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
([Skip the slow tests](ci-packages.md#skip-the-slow-tests-when-no-code-changed))
must stay outside the `':!R/*.R' ':!tests/*.R'` patterns, so that it still
counts by file.

## Not this

- Requiring each check in branch protection: a skipped check then blocks the
  merge forever. Require `ci-ok` only.
- `paths:` or `paths-ignore:` on the workflow trigger: a workflow that does
  not start never reports, which has the same problem.
- `gh pr checks --watch`, `gh run watch` or a loop with a short `sleep` to wait
  for CI: they ask again every few seconds. Use `wait-for-ci.sh`.
