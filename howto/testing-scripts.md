# Testing scripts and simulations

A project of scripts, such as a simulation study, has no `R CMD check` or
testthat by itself. These are the ways to find mistakes in it, from seconds to
an hour. How to write a good test is the same as in a package:
[testing.md](testing.md). How GitHub runs them is in
[ci-studies.md](ci-studies.md).

## Find what you need

| I want to find | How | Takes |
|---|---|---|
| a function that does not exist, a wrong order or a wrong argument | [Find mistakes in scripts without running them](#find-mistakes-in-scripts-without-running-them) | seconds |
| a wrong column name, before a long run | `dry_run_script()`, in the same section | seconds |
| a mistake in a shell script | [ShellCheck](shell.md#check-a-script-for-mistakes-shellcheck) | seconds |
| a wrong small number | [Edition 3 of testthat](#tests-outside-a-package-use-edition-3) | with the tests |
| whether everything works together | [Smoke test](#smoke-test-one-small-run-of-a-whole-simulation) | about an hour |
| the same, when that takes too long | [Test only the parts that changed](#slow-pipeline-test-only-the-parts-that-changed) | depends on the change |
| whether my tests would notice a mistake | [Test the tests](testing.md#test-the-tests-with-planted-mistakes) | minutes to an hour |

## Use

### Find mistakes in scripts without running them

A script with a typo such as `mutat()`, or with a function that was renamed
elsewhere, only fails when that line runs. `missing_functions()` finds these in
seconds, without running anything. For a package `R CMD check` does this; for a
project of scripts, copy the function into it:

```r
usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")
```

or download `R/standalone-dmk-missing-functions.R` to `ci/`. Then
`ci/static_check.R`:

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
- It looks in the packages themselves, so they must be installed where it runs.
- It does not see a variable that does not exist: that looks the same as a
  column name. The tests find those.

`script_problems(files)` does the same for the order and the arguments:
something that is used before the line that makes it, or a call to one of your
own functions with a wrong or lacking argument. Copy it with
`usethis::use_standalone("dm-k1/dmk", "dmk-script-problems")`, and add it to
`ci/static_check.R` in the same way.

What these two cannot see, such as a wrong column name, `dry_run_script()` finds
by running the script with quick stand-ins for its slow functions:

```r
dmk::dry_run_script("analysis.R", replace = list(slow_fit = readRDS("small_fit.rds")))
```

Do this on your own computer, before you start a long run.

For shell scripts, use ShellCheck: see
[shell.md](shell.md#check-a-script-for-mistakes-shellcheck).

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

### Smoke test: one small run of a whole simulation

The tests of a package do not show whether a long pipeline still works from
start to end. A smoke test does: the real script, on a design so small that
everything runs once with real fits. That can still take most of an hour, so run
it on GitHub, not on your own computer. For example, as `ci/smoke_test.R`:

1. Copy the code to `cache/smoke/`, so the test never touches real results.
2. Make the plans there small: the smallest rows that together have every
   method, every kind of data and every item. Take 3 datasets per task, as a
   batch of 2 and a batch of 1: then a task has several batches, and one batch
   goes from one dataset to the next, as in a real run. When the real run has
   one dataset per batch, 2 datasets are enough, or 3 when the kurtosis is
   needed. The time goes up almost as fast as the number of datasets.
3. Run the real script (`run.R`), then check three things: every study is
   finished and makes its tables, a second run has nothing left to do, and one
   dataset per study gives the same numbers again. Take the last dataset of the
   first batch for that, and run it on its own: the same numbers show that the
   dataset before it changed nothing.

Run it with several workers, as in a real run: clashes over shared files only
show then. GitHub's machine for a public repo has 4 cores, so with one core per
worker there are 3 workers, which is enough. **Look in the log how many workers
really ran.** Pretending to have more cores with
`R_PARALLELLY_AVAILABLECORES_SYSTEM` works on a Mac but not on Linux: there
`parallelly::availableCores()` also asks the system itself (`nproc`), and takes
the smallest answer. Then one worker runs, and nothing says so.

It is slow, so run it only when a file that it uses changed, and not only in its
comments. Name the files that **do** start it, not those that do not: otherwise
every new text file, such as `CITATION.cff`, costs a whole run. The tests are not
in the list: they have a step of their own. This needs
`fetch-depth: 0` at the checkout, R, and
[`changed_code.R`](ci-packages.md#skip-the-slow-tests-when-no-code-changed) in
`ci/`:

```yaml
      - name: Does the smoke test need to run?
        id: smoke
        run: |
          base=$(git merge-base origin/main HEAD)
          # the files that the smoke test uses
          uses=(run.R R studies ci/smoke_test.R)
          files=$(git diff --name-only "$base" HEAD -- \
            "${uses[@]}" renv.lock .github/workflows/ci.yaml ':!*.R' ':!*.md')
          code=$(Rscript ci/changed_code.R "$base" "${uses[@]}" | sed -n '/^code/p')
          if [ -n "$files$code" ]; then echo "run=true" >> "$GITHUB_OUTPUT"; fi
      - name: Smoke test
        if: steps.smoke.outputs.run == 'true'
        run: Rscript ci/smoke_test.R
```

**Watch out:** a new folder that is not in the list is never tested, and nothing
says so. With mise in place of this step, a file on no list is an error, and you
see the choice before a push: [mise.md](mise.md#a-simulation-study).

Start here. The next section is only for when even the small run takes too long.

### Slow pipeline: test only the parts that changed

When a small run of everything still takes an hour, test only the parts that
changed. It is much more work to maintain than one small run. The template below
is for a repo with one folder per part (`studies/<part>/`).

Three things make it safe:

- **Compare with the last passed run, not the last push.** If run 2 fails and
  run 3 fixes something else, comparing run 3 with run 2 would skip what run
  2 changed. Comparing with the last commit on the branch that passed the
  workflow tests everything changed since the branch last passed.
- **When unsure, test everything:** no passed run yet, that commit no longer
  in the history (after a rebase), or a part folder that is gone. A new branch
  has no passed run yet, so its first run tests everything.
- **Name every file.** A file belongs to one part, to all parts (shared code,
  the lockfile, the CI itself), or to none (text, settings of the editor). A
  file that is on no list stops the test, with its name. Otherwise a new text
  file would test everything, or a new folder nothing at all.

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
# Stops with an error when no list in part_of() knows a changed file.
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

# What a changed file sets off: one part, "all", or nothing. The first line that
# fits counts, and * also matches a /. Change the lists to the files of the repo
part_of() {
  case "$1" in
    # none: no test reads these
    *.md | docs/* | .vscode/* | .gitignore | .lintr | air.toml | CITATION.cff) ;;
    # one part
    studies/*/*)
      part=${1#studies/}
      part=${part%%/*}
      if [ -d "studies/$part" ]; then echo "$part"; else echo all; fi
      ;;
    # all parts
    R/* | ci/* | run_tests.R | renv.lock | .github/workflows/check.yml) echo all ;;
    # on no list: an error, or everything when the file is gone
    *) if [ -e "$1" ]; then echo "unknown $1"; else echo all; fi ;;
  esac
}

files=$(git diff --name-only --no-renames "$base" HEAD -- . ':!*.R')
# of the .R files, only those with changed code
r_files=$(Rscript ci/changed_code.R "$base" .)
r_files=$(printf '%s\n' "$r_files" | sed -n "s/^code$(printf '\t')//p")
parts=$(
  printf '%s\n' "$files" "$r_files" | sed '/^$/d' |
    while read -r file; do part_of "$file"; done | sort -u
)
unknown=$(echo "$parts" | sed -n 's/^unknown //p')
if [ -n "$unknown" ]; then
  echo "::error::On no list in ci/changed_parts.sh: $(echo "$unknown" | tr '\n' ' ')" >&2
  exit 1
fi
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

Extensions, when needed:

- a part that other parts use: after the list, add the parts that depend on
  a changed one;
- several projects with parts each: print `project part part` per line.

## Not this

- The full simulation as a test: a smoke test shows whether it works, not what
  the results are.
- A smoke test on your own computer: it takes an hour or more. Run it on GitHub.
