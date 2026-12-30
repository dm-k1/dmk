# Testing packages, scripts and simulations

First how to write the tests of a package. Then the ways to find mistakes in a project of scripts, such as a
simulation study, which has no `R CMD check` or testthat by itself: from seconds to an hour. How GitHub runs them is in
[ci-studies.md](ci-studies.md) for a study and [ci-packages.md](ci-packages.md) for a package.

## Find what you need

| I want to find | How | Takes |
|---|---|---|
| a mistake that no test thought of | [Use it yourself](code.md#first-use-it-yourself), before the tests | by hand |
| what to test in a package, and how | [Write the tests of a package](#write-the-tests-of-a-package) | with the tests |
| a wrong or unclear error message | [Test errors](#test-errors-class-or-snapshot) | with the tests |
| a function that does not exist, a wrong order or a wrong argument | [Find mistakes in scripts without running them](#find-mistakes-in-scripts-without-running-them) | seconds |
| a wrong column name, before a long run | `dry_run_script()`, in the same section | seconds |
| a mistake in a shell script | [ShellCheck](shell.md#check-a-script-for-mistakes-shellcheck) | seconds |
| a wrong small number | [Edition 3 of testthat](#tests-outside-a-package-use-edition-3) | with the tests |
| why a test fails only in CI | [Tests that also pass on another computer](#tests-that-also-pass-on-another-computer) | with the tests |
| why a test fails only on R-devel | [Tests that also pass on R-devel](#tests-that-also-pass-on-r-devel) | every week |
| whether my tests would notice a mistake | [Test the tests](#test-the-tests-with-planted-mistakes) | minutes to an hour |
| a way to not run slow tests every time | [Slow tests](#slow-tests-run-them-only-when-a-change-can-affect-them) | minutes, less often |
| whether everything works together | [Smoke test](#smoke-test-one-small-run-of-a-whole-simulation) | about an hour |
| the same, when that takes too long | [Test only the parts that changed](#slow-pipeline-test-only-the-parts-that-changed) | depends on the change |

## Use

### Write the tests of a package

**What to test**

- **Mainly what the user calls**, each behaviour once. The inside can then change without changing the tests.
- **An internal function when it is difficult or decides the results**, such as choosing which rows count. Through the
  whole package, such a test needs much set-up and does not show where the mistake is.
- **Every bug**, with a test that fails before the repair.
- **Input that is not neat:** a missing value in every column that is used, a group too many, a name that is not there,
  one row. For a limit, also the last value that is still allowed.
- **Something saved, a second time.** A formula made twice has another environment each time, as in a new session.

**Tests that would show a mistake**

- **Compare numbers with an answer found in another way:** a formula, an integral, another package. The same formula again
  in the test has the same mistake. First check that other way against an answer that you know.
- **Take a case where the alternatives differ.** With groups of the same size, a weighted and an ordinary mean are the
  same, so the test cannot tell which one is used. Take three predictors, groups of different sizes, a variance that is not 1.
- **Use awkward numbers too.** `0.1 + 0.2 == 0.3` is `FALSE`: code that is right for whole numbers can be wrong for
  decimals.
- **Test which rows, not only how many.** Give each group its own values, so the result shows where a row came from.
- **Chance:** set the seed, and say where the allowed distance comes from, such as four times the Monte Carlo error.
- **See each new test fail once,** by putting the mistake in that it is for. A test can pass for another reason than you
  think.

**How to write them**

- **One test file per file in `R/`**, with the same name: `R/read_plan.R` and `tests/testthat/test-read_plan.R`.
  `usethis::use_test()` makes it. Slow tests, and something that goes through many files, can have a file of their own.
- **Much set-up is a sign.** First try calling a smaller part. If that is awkward too, the function
  probably does several things: see [One function, one question](code.md#one-function-one-question).
- **Another R process uses the installed package**, not the code you are working on: `callr::r()`, and the workers of crew,
  mirai and future. So does an example script that starts with `library()`. Such a test can pass on the old code.
  Install to a temporary library first.
- **A test of another package fails after your change?** Run it with your old version too. If it also fails then, the
  cause is something else, such as a package that is not installed.
- **A helper in `tests/` can hide a function of the package** when it has the same name. The test then checks the helper.
- **Time:** give the function that calculates made-up times. `Sys.sleep()` makes a test slow, and a busy computer takes
  longer. A test that does measure time never expects an exact number, such as `0.2 secs`.
- **Generated code, such as Stan:** compare the text before and after a change.
- A package that the whole file needs gets one `skip_if_not_installed()` at the top.

**Which tests can go?** Fewer lines is not the goal: some repetition is fine when a test can be read on its own. Look for:

- the same error tested twice, such as once by its text and once in a snapshot;
- a weak test next to a strong one: "power is between 0 and 1" says nothing more when another test knows the right power;
- a test that cannot fail: ask of each one which mistake would make it fail;
- two tests with the same set-up that each look at one half of the result: make it one;
- many `expect_true(file.exists())`: one `expect_setequal(list.files(), ...)` also sees a file too many.

Then [plant mistakes](#test-the-tests-with-planted-mistakes): the tests that are left must still find them.

**Code from another package: use its own tests too**, as literally as possible, with the version in a comment and
your changes marked. Next to that, `expect_identical()` between your function and the original, for the result with the
same seed and for the text of the errors. When the package changes, that test shows it.

**Set-up that repeats** goes in a function in `tests/testthat/helper-<topic>.R`, which testthat loads by itself.
`local_*()` when it has to clean up, `fake_*()` when it only makes something:

```r
local_project <- function(env = parent.frame()) {
  folder <- withr::local_tempdir(.local_envir = env) # gone when the test ends
  writeLines("n\n10", file.path(folder, "plan.csv"))
  folder
}

test_that("read_plan() reads every row", {
  folder <- local_project()
  expect_equal(nrow(read_plan(folder)), 1)
})
```

**Leave nothing behind:** `withr::local_seed(1)` instead of `set.seed(1)`, `withr::local_options()`
instead of `options()`, and files only in `withr::local_tempdir()`. For another random generator, first
`withr::local_seed(1)` and on the next line `withr::local_seed(1, .rng_kind = "L'Ecuyer-CMRG")`: without a seed to put
back, withr leaves that generator on.

Source: [R Packages: designing tests](https://r-pkgs.org/testing-design.html),
[test fixtures](https://testthat.r-lib.org/articles/test-fixtures.html).

### Test errors: class or snapshot

| The question | Test |
|---|---|
| is this the right error, and it has a class | `expect_error(f(), class = "file_changed")` |
| is this the right error, without a class | `expect_error(f(), "whole number")` |
| can someone understand the message | `expect_snapshot(f(), error = TRUE)` |

Never `expect_error(f())` alone: it also passes on a typo in the test.

A snapshot keeps the whole message in `tests/testthat/_snaps/`, in Git. When the message changes, the
test fails and shows the difference:

```r
test_that("simulate_data() explains a wrong n", {
  expect_snapshot(simulate_data(2.5), error = TRUE)
})
```

```r
testthat::snapshot_review() # look at the difference
testthat::snapshot_accept() # the new message is right
```

- Only for messages that matter: every change in the wording needs a look.
- It also shows the function in "Error in `f()`", so it tests `call` as well.
- Not for text that differs per computer, such as a path. A relative path after `withr::local_dir()` is the
  same everywhere; otherwise `transform =` can replace that part.
- Not for numbers: use `expect_equal()`, which allows for rounding.
- Run the tests once yourself and commit the files in `_snaps/`: on GitHub a snapshot that is not there
  yet fails. On CRAN these tests are skipped.

Source: [Snapshot tests](https://testthat.r-lib.org/articles/snapshotting.html)

### Find mistakes in scripts without running them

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
- It looks in the packages themselves, so they must be installed where it runs.
- It does not see a variable that does not exist: that looks the same as a
  column name. The tests find those.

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

### Tests that also pass on another computer

A test can pass on your computer and fail in CI. Causes that are easy to miss:

| Cause | What to do |
|---|---|
| A suggested package that CI does not install. On your computer it is there, so you do not see it | `skip_if_not_installed()` in each test that uses it, also when only a function that you call needs it. To find such tests, run them with a library that has only the packages under `Depends` and `Imports` |
| More than 2 processes at the same time: `R CMD check` stops them | use at most 2. To see it before CI does, run the tests with the environment variable `_R_CHECK_LIMIT_CORES_=TRUE` |
| A path on Windows: `tempfile()` gives `\`, and other functions give `/` | write both the same way before you compare them, with `normalizePath(path, winslash = "/")` |
| A measured time | see Time under [Write the tests of a package](#write-the-tests-of-a-package) |

### Tests that also pass on R-devel

A test that compares the full text of a version passes on your computer and fails
elsewhere:

- **R's version.** `R.version.string` is `R version 4.6.2 (2026-10-29)` for a release, but
  `R Under development (unstable) (2026-12-26 r91163)` for R-devel, without a number.
- **A package's version.** Installed from a commit, a package also has a `RemoteSha`. Code
  that prints it gives another line than for a package from CRAN.

So compare with what R itself says, or test only the part that matters:

```r
expect_match(lines, R.version.string, fixed = TRUE, all = FALSE)
expect_match(lines, "^dplyr 0\\.0\\.1", all = FALSE) # a commit may follow
```

How to check on R-devel every week: [ci-packages.md](ci-packages.md#r-cmd-check-on-windows-mac-and-other-versions-of-r).

### Slow tests: run them only when a change can affect them

**Problem.** A few tests can take most of the time, and they run after every change in code, also one that has
nothing to do with them.

**First decide whether you need this.** Split tests off only when both are true:

1. They take minutes, such as tests that fit a Stan model.
2. Most changes cannot affect them, because they test something that stands on its own.

A package that is one whole does not need it: most changes then need all tests. Do not choose among fast tests
either. That wins seconds, and a wrong choice means that a test silently does not run.

**How it works.** The slow test file has a mark at the top, on a line of its own: the word
`slow`, and the heavy packages that no fast test needs.

```r
# ci: slow, brms, bridgesampling, bridgestan, cmdstanr, posterior
```

- `slow_tests.R` finds out whether a change can affect the marked tests. It looks at which
  functions the test uses, which functions those use, and so on. There is no list to maintain.
- The marked files run in a check of their own, `slow-tests`, and only then are the heavy packages
  installed. The other checks leave them out. That saves most on R-devel, where packages are built from source.
- Every Monday everything runs, with the newest versions. That finds a new version of a
  package that breaks something.
- The mark counts for the whole file. Put fast tests of the same code in another file.

See what it finds, and whether the last commit can affect a slow test (nothing printed: no):

```sh
Rscript .github/scripts/slow_tests.R list
Rscript .github/scripts/slow_tests.R affected HEAD~1
```

**To use it in another package,** copy `.github/scripts/slow_tests.R` and `slow-tests.yaml` from
dmk, and take from its other files:

- the steps that mention slow tests;
- `cache-version: light` in the checks without the heavy packages. Otherwise they get those back,
  because GitHub saved them for the slow tests;
- `flag_management` in `codecov.yml`: with that, Codecov remembers the last result of the tests
  that did not run.

Change the steps for CmdStan to what your tests need.

**Watch out:**

- **When in doubt, the tests run:** after a change in a dependency, a shared test helper, a
  file in `inst/`, or code outside a function.
- **It cannot see a function whose name is put together while the code runs**, such as
  `get(paste0("fit_", type))`. A name in quotes, as in `do.call("fit", x)`, it does see.
- **A forgotten mark does no harm.** The file runs with the fast tests. If its package is not
  installed there, the check fails and says so, instead of skipping the test.
- **A mistake in the mark is an error**, also a package that is not in `Suggests`.

### Test the tests with planted mistakes

**Problem.** Coverage says that a line ran during the tests, not that a test would notice if
the line were wrong.

**How it works.** Put one mistake in a copy of the package and run the tests there. If no test
failed, one is missing. [`snippets/plant_mistakes.R`](../snippets/plant_mistakes.R) does that for a list of mistakes, a
few at the same time. Your own files stay as they are. Good mistakes to plant:

- `<` instead of `<=`, or `+` instead of `-`;
- a condition that is always `TRUE`;
- a line left out, such as a check that should stop with an error;
- the first instead of the last, or one too many.

**Watch out:**

- It only tests the code that is there, not a case that nobody thought of. So
  [use it yourself](code.md#first-use-it-yourself) as well.
- First try the script: once without a mistake (nothing may fail), and once with one that the tests surely
  notice. A mistake that could not be planted, because the text is not there, is not "missed". The same for
  any script that checks something: first see it fail.
- One mistake at a time, or you do not know which one was noticed.
- Set a time limit: a mistake can make a loop run forever. That counts as noticed.
- Do this before a release or after a large change, not for every pull request.
- Some mistakes change nothing that matters. Those need no test.

The CRAN package [muttest](https://jakubsob.github.io/muttest/) plants the mistakes by itself
and gives a score (not tried here).

### Smoke test: one small run of a whole simulation

The tests of a package do not show whether a long pipeline still works from
start to end. A smoke test does: the real script, on a design so small that
everything runs once with real fits. That can still take most of an hour, so run it on GitHub, not on your
own computer. For example, as `ci/smoke_test.R`:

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
`parallelly::availableCores()` also asks the system itself (`nproc`), and takes the
smallest answer. Then one worker runs, and nothing says so.

It is slow, so skip it when only text, comments or tests differ from `main`:
the tests have a step of their own, and the smoke test does not use them. This
needs `fetch-depth: 0` at the checkout, R, and
[`changed_code.R`](ci-packages.md#skip-the-slow-tests-when-no-code-changed) in `ci/`:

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

### Slow pipeline: test only the parts that changed

When a small run of everything still takes an hour, test only the parts that
changed. It is much more work to maintain than one small run. The template below is for a repo with one folder per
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

## Not this

- `library()` or `source()` in a test file: testthat loads the package and the helpers.
- 100% coverage as the goal: it says that a line ran, not that a test would notice a mistake.
- The full simulation as a test: a smoke test shows whether it works, not what the
  results are.
- A smoke test on your own computer: it takes an hour or more. Run it on GitHub.
