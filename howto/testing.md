# Testing a package

How to write the tests of a package, and how to find out whether they would
notice a mistake. For a project of scripts, such as a simulation study, see
[testing-scripts.md](testing-scripts.md). How GitHub runs the tests is in
[ci-packages.md](ci-packages.md).

## Find what you need

| I want to find | How | Takes |
|---|---|---|
| a mistake that no test thought of | [Use it yourself](code.md#first-use-it-yourself), before the tests | by hand |
| what to test in a package, and how | [Write the tests of a package](#write-the-tests-of-a-package) | with the tests |
| a wrong or unclear error message | [Test errors](#test-errors-class-or-snapshot) | with the tests |
| why a test fails only in CI | [Tests that also pass on another computer](#tests-that-also-pass-on-another-computer) | with the tests |
| why a test fails only on R-devel | [Tests that also pass on R-devel](#tests-that-also-pass-on-r-devel) | every week |
| whether my tests would notice a mistake | [Test the tests](#test-the-tests-with-planted-mistakes) | minutes to an hour |
| a way to not run slow tests every time | [Slow tests](#slow-tests-run-them-only-when-a-change-can-affect-them) | minutes, less often |

## Use

### Write the tests of a package

**What to test**

- **Mainly what the user calls**, each behaviour once. The inside can then
  change without changing the tests.
- **An internal function when it is difficult or decides the results**, such as
  choosing which rows count. Through the whole package, such a test needs much
  set-up and does not show where the mistake is.
- **Every bug**, with a test that fails before the repair.
- **Input that is not neat:** a missing value in every column that is used, a
  group too many, a name that is not there, one row. For a limit, also the last
  value that is still allowed.
- **Something saved, a second time.** A formula made twice has another
  environment each time, as in a new session.

**Tests that would show a mistake**

- **Compare numbers with an answer found in another way:** a formula, an
  integral, another package. The same formula again in the test has the same
  mistake. First check that other way against an answer that you know.
- **Take a case where the alternatives differ.** With groups of the same size, a
  weighted and an ordinary mean are the same, so the test cannot tell which one
  is used. Take three predictors, groups of different sizes, a variance that is
  not 1.
- **Use awkward numbers too.** `0.1 + 0.2 == 0.3` is `FALSE`: code that is right
  for whole numbers can be wrong for decimals.
- **Test which rows, not only how many.** Give each group its own values, so the
  result shows where a row came from.
- **Chance:** set the seed, and say where the allowed distance comes from, such
  as four times the Monte Carlo error.
- **See each new test fail once,** by putting the mistake in that it is for. A
  test can pass for another reason than you think.

**How to write them**

- **One test file per file in `R/`**, with the same name: `R/read_plan.R` and
  `tests/testthat/test-read_plan.R`. `usethis::use_test()` makes it. Slow tests,
  and something that goes through many files, can have a file of their own.
- **Much set-up is a sign.** First try calling a smaller part. If that is
  awkward too, the function probably does several things: see
  [One function, one question](code.md#one-function-one-question).
- **Another R process uses the installed package**, not the code you are working
  on: `callr::r()`, and the workers of crew, mirai and future. So does an
  example script that starts with `library()`. Such a test can pass on the old
  code. Install to a temporary library first.
- **A test of another package fails after your change?** Run it with your old
  version too. If it also fails then, the cause is something else, such as a
  package that is not installed.
- **A helper in `tests/` can hide a function of the package** when it has the
  same name. The test then checks the helper.
- **Time:** give the function that calculates made-up times. `Sys.sleep()` makes
  a test slow, and a busy computer takes longer. A test that does measure time
  never expects an exact number, such as `0.2 secs`.
- **Generated code, such as Stan:** compare the text before and after a change.
- A package that the whole file needs gets one `skip_if_not_installed()` at the
  top.

**Which tests can go?** Fewer lines is not the goal: some repetition is fine
when a test can be read on its own. Look for:

- the same error tested twice, such as once by its text and once in a snapshot;
- a weak test next to a strong one: "power is between 0 and 1" says nothing more
  when another test knows the right power;
- a test that cannot fail: ask of each one which mistake would make it fail;
- two tests with the same set-up that each look at one half of the result: make
  it one;
- many `expect_true(file.exists())`: one `expect_setequal(list.files(), ...)`
  also sees a file too many.

Then [plant mistakes](#test-the-tests-with-planted-mistakes): the tests that are
left must still find them.

**Code from another package: use its own tests too**, as literally as possible,
with the version in a comment and your changes marked. Next to that,
`expect_identical()` between your function and the original, for the result with
the same seed and for the text of the errors. When the package changes, that
test shows it.

**Set-up that repeats** goes in a function in `tests/testthat/helper-<topic>.R`,
which testthat loads by itself. `local_*()` when it has to clean up, `fake_*()`
when it only makes something:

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

**Leave nothing behind:** `withr::local_seed(1)` instead of `set.seed(1)`,
`withr::local_options()` instead of `options()`, and files only in
`withr::local_tempdir()`. For another random generator, first
`withr::local_seed(1)` and on the next line
`withr::local_seed(1, .rng_kind = "L'Ecuyer-CMRG")`: without a seed to put back,
withr leaves that generator on.

Source: [R Packages: designing tests](https://r-pkgs.org/testing-design.html),
[test fixtures](https://testthat.r-lib.org/articles/test-fixtures.html).

### Test errors: class or snapshot

| The question | Test |
|---|---|
| is this the right error, and it has a class | `expect_error(f(), class = "file_changed")` |
| is this the right error, without a class | `expect_error(f(), "whole number")` |
| can someone understand the message | `expect_snapshot(f(), error = TRUE)` |

Never `expect_error(f())` alone: it also passes on a typo in the test.

A snapshot keeps the whole message in `tests/testthat/_snaps/`, in Git. When the
message changes, the test fails and shows the difference:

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
- Not for text that differs per computer, such as a path. A relative path after
  `withr::local_dir()` is the same everywhere; otherwise `transform =` can
  replace that part.
- Not for numbers: use `expect_equal()`, which allows for rounding.
- Run the tests once yourself and commit the files in `_snaps/`: on GitHub a
  snapshot that is not there yet fails. On CRAN these tests are skipped.

Source: [Snapshot tests](https://testthat.r-lib.org/articles/snapshotting.html)

### Tests that also pass on another computer

A test can pass on your computer and fail in CI. Causes that are easy to miss:

| Cause | What to do |
|---|---|
| A suggested package that CI does not install. On your computer it is there, so you do not see it | `skip_if_not_installed()` in each test that uses it, also when only a function that you call needs it. To find such tests, run them with a library that has only the packages under `Depends` and `Imports` |
| More than 2 processes at the same time: `R CMD check` stops them | use at most 2. To see it before CI does, run the tests with the environment variable `_R_CHECK_LIMIT_CORES_=TRUE` |
| A path on Windows: `tempfile()` gives `\`, and other functions give `/` | write both the same way before you compare them, with `normalizePath(path, winslash = "/")` |
| A measured time | see Time under [Write the tests of a package](#write-the-tests-of-a-package) |

### Tests that also pass on R-devel

A test that compares the full text of a version passes on your computer and
fails elsewhere:

- **R's version.** `R.version.string` is `R version 4.6.2 (2026-10-29)` for a
  release, but `R Under development (unstable) (2026-12-26 r91163)` for R-devel,
  without a number.
- **A package's version.** Installed from a commit, a package also has a
  `RemoteSha`. Code that prints it gives another line than for a package from
  CRAN.

So compare with what R itself says, or test only the part that matters:

```r
expect_match(lines, R.version.string, fixed = TRUE, all = FALSE)
expect_match(lines, "^dplyr 0\\.0\\.1", all = FALSE) # a commit may follow
```

How to check on R-devel every week:
[ci-packages.md](ci-packages.md#r-cmd-check-on-windows-mac-and-other-versions-of-r).

### Slow tests: run them only when a change can affect them

**Problem.** A few tests can take most of the time, and they run after every
change in code, also one that has nothing to do with them.

**First decide whether you need this.** Split tests off only when both are true:

1. They take minutes, such as tests that fit a Stan model.
2. Most changes cannot affect them, because they test something that stands on
   its own.

A package that is one whole does not need it: most changes then need all tests.
Do not choose among fast tests either. That wins seconds, and a wrong choice
means that a test silently does not run.

**How it works.** The slow test file has a mark at the top, on a line of its
own: the word `slow`, and the heavy packages that no fast test needs.

```r
# ci: slow, brms, bridgesampling, bridgestan, cmdstanr, posterior
```

- `slow_tests.R` finds out whether a change can affect the marked tests. It
  looks at which functions the test uses, which functions those use, and so on.
  There is no list to maintain.
- The marked files run in a check of their own, `slow-tests`, and only then are
  the heavy packages installed. The other checks leave them out. That saves most
  on R-devel, where packages are built from source.
- Every Monday everything runs, with the newest versions. That finds a new
  version of a package that breaks something.
- The mark counts for the whole file. Put fast tests of the same code in another
  file.

See what it finds, and whether the last commit can affect a slow test (nothing
printed: no):

```sh
Rscript .github/scripts/slow_tests.R list
Rscript .github/scripts/slow_tests.R affected HEAD~1
```

**To use it in another package,** copy `.github/scripts/slow_tests.R` and
`slow-tests.yaml` from dmk, and take from its other files:

- the steps that mention slow tests;
- `cache-version: light` in the checks without the heavy packages. Otherwise
  they get those back, because GitHub saved them for the slow tests;
- `flag_management` in `codecov.yml`: with that, Codecov remembers the last
  result of the tests that did not run.

Change the steps for CmdStan to what your tests need.

**Watch out:**

- **When in doubt, the tests run:** after a change in a dependency, a shared
  test helper, a file in `inst/`, or code outside a function.
- **It cannot see a function whose name is put together while the code runs**,
  such as `get(paste0("fit_", type))`. A name in quotes, as in
  `do.call("fit", x)`, it does see.
- **A forgotten mark does no harm.** The file runs with the fast tests. If its
  package is not installed there, the check fails and says so, instead of
  skipping the test.
- **A mistake in the mark is an error**, also a package that is not in
  `Suggests`.

### Test the tests with planted mistakes

**Problem.** Coverage says that a line ran during the tests, not that a test
would notice if the line were wrong.

**How it works.** Put one mistake in a copy of the package and run the tests
there. If no test failed, one is missing.
[`snippets/plant_mistakes.R`](../snippets/plant_mistakes.R) does that for a list
of mistakes, a few at the same time. Your own files stay as they are. Good
mistakes to plant:

- `<` instead of `<=`, or `+` instead of `-`;
- a condition that is always `TRUE`;
- a line left out, such as a check that should stop with an error;
- the first instead of the last, or one too many.

**Watch out:**

- It only tests the code that is there, not a case that nobody thought of. So
  [use it yourself](code.md#first-use-it-yourself) as well.
- First try the script: once without a mistake (nothing may fail), and once with
  one that the tests surely notice. A mistake that could not be planted, because
  the text is not there, is not "missed". The same for any script that checks
  something: first see it fail.
- One mistake at a time, or you do not know which one was noticed.
- Set a time limit: a mistake can make a loop run forever. That counts as
  noticed.
- Do this before a release or after a large change, not for every pull request.
- Some mistakes change nothing that matters. Those need no test.

The CRAN package [muttest](https://jakubsob.github.io/muttest/) plants the
mistakes by itself and gives a score (not tried here).

## Not this

- `library()` or `source()` in a test file: testthat loads the package and the
  helpers.
- 100% coverage as the goal: it says that a line ran, not that a test would
  notice a mistake.
