# CI on GitHub Actions

How my repos run their checks: only the checks a change needs, one job
(`ci-ok`) that sums them up, and a protected `main` that needs `ci-ok` to be
green before a pull request can merge.

## Install

Nothing to install locally. The workflows use `dorny/paths-filter` (pinned to
a commit) and the r-lib actions. `gh` is needed for the ruleset below.

## Set up

Copy `.github/workflows/` from dmk:

- `ci.yaml`: the only workflow with triggers (pull requests and pushes to
  `main`). It runs `changes`, then the checks that are needed, then `ci-ok`.
- `R-CMD-check.yaml`, `test-coverage.yaml`, `lint.yaml`, `format-check.yaml`,
  `pkgdown.yaml`: reusable workflows (`on: workflow_call`) that `ci.yaml`
  calls. They do not run on their own.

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

### One check that sums them up: `ci-ok`

A skipped job never reports, so branch protection cannot require the
separate checks. `ci-ok` always runs and fails only when a needed check failed
or was cancelled; a skipped check counts as passed.

```yaml
  ci-ok:
    needs: [changes, R-CMD-check, test-coverage, format-check, lint, pkgdown]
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

### For a pipeline: test only the parts that changed

A package's tests take minutes, so the file filters above are enough. A
simulation pipeline whose smoke test runs every study is slower, and
flatcor-simulation-studies goes one step further (`ci/smoke_selection.sh`,
`ci/smoke_studies.R`):

- it compares the commit with the last commit on the branch that passed the
  Check workflow (`gh run list --status success`), not with the previous
  push, so what changed since the last green run is tested again even when a
  run in between failed;
- a changed study folder tests that study and the studies that use it; any
  other file in a project tests that project; a file outside the projects
  tests everything; docs and `.md` files test nothing;
- no passed run to compare with: test everything.

Use that idea when one part of a repo can be tested on its own and a full run
is slow. Keep the `ci-ok` job on top of it, so the same ruleset protects
`main`.

## Not this

- Requiring each check in branch protection: a skipped check then blocks the
  merge forever. Require `ci-ok` only.
- `paths:` or `paths-ignore:` on the workflow trigger: a workflow that does
  not start never reports, which has the same problem.
- Running the full check locally before every push: the pull request's CI is
  the check.
