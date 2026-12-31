# CI for an R package

Which checks an R package needs on GitHub, and what is special about them. How
the checks are chosen, `ci-ok`, merging and waiting for the result work the same
in every repo: see [ci.md](ci.md). Making the package itself is in
[packages.md](packages.md).

## Find what you need

| I want to | Section |
|---|---|
| give a package these checks | [Set up](#set-up) |
| not run slow tests for a comment or a new version number | [Skip the slow tests](#skip-the-slow-tests-when-no-code-changed) |
| run slow tests only when a change can affect them | [testing.md](testing.md#slow-tests-run-them-only-when-a-change-can-affect-them) |
| test on Windows, Mac and other versions of R | [R CMD check](#r-cmd-check-on-windows-mac-and-other-versions-of-r) |
| know if my package works on the next version of R | [R CMD check](#r-cmd-check-on-windows-mac-and-other-versions-of-r) |
| notice that a new version of a package breaks mine | [New versions of dependencies](#new-versions-of-dependencies) |
| see which code the tests do not run | [Coverage](#coverage-with-or-without-a-codecov-token) |
| add a Codecov token (`CODECOV_TOKEN`) | [Coverage](#coverage-with-or-without-a-codecov-token) |
| see if R-universe has built my package | [R-universe](#r-universe-see-if-the-new-build-is-there) |
| fix a website build that cannot download a file | [Website build](#when-the-website-build-cannot-download-a-file) |
| accept a correct word that the spelling check does not know | [packages.md](packages.md#spelling) |

## Set up

Copy the files, from the folder of the package. `-n` keeps files that are
already there:

```sh
cp -Rn path/to/dmk/howto/ci-files/package/. .
```

With several packages, keep one copy as the standard: change it there first,
then in the packages. What differs in a package that has the files already:

```sh
diff -ru path/to/dmk/howto/ci-files/package . | grep -v '^Only in \.'
```

What is in it, besides the settings for Air, lintr, Codecov and VS Code:

- `ci.yaml`: the only workflow that starts on a push (pull requests, `main` and
  [`try/` branches](try-branches.md)). It runs `changes` and `r-code`, then the
  checks that are needed, then `ci-ok`.
- `changed_code.R` (in `scripts/`): tells a changed comment from changed code.
- `compare_with.sh` (in `scripts/`): says with which commit to compare the
  changed files.
- `passed_before_merge.sh` (in `scripts/`): says whether what is on `main` now
  already passed on the branch.
- `is_release.sh` (in `scripts/`): says whether this version is a new release.
- `versions_from_branch.sh` (in `scripts/`): keeps the list of package versions
  of a release on `main`.
- `R-CMD-check.yaml`, `test-coverage.yaml`, `lint.yaml`, `format-check.yaml`,
  `pkgdown.yaml`: reusable workflows (`on: workflow_call`) that `ci.yaml`
  calls. `R-CMD-check.yaml` and `test-coverage.yaml` also run every week
  ([New versions of dependencies](#new-versions-of-dependencies)).

A package can leave a check out or have its own. Take a check that is not there
out of `ci.yaml` too: its filter, output and job, and its name in `ci-ok`. Often
one of these:

- no website: no `pkgdown.yaml`;
- tests that need Stan or another heavy program: a workflow of their own, on
  Linux only;
- a README made from `README.Rmd`: a check that it is up to date.

dmk's own `.github/` is not the one to copy. It also has
[slow tests](testing.md#slow-tests-run-them-only-when-a-change-can-affect-them)
apart, the list for [mise](mise.md), and `standalone_headers.R` for its
[standalone files](versioning.md#standalone-files).

Then do the rest of [Set up in ci.md](ci.md#set-up).

## Use

### Skip the slow tests when no code changed

**Problem.** The filters in `ci.yaml`
([ci.md](ci.md#run-only-the-checks-a-change-needs)) see which files changed, not
what changed inside them. One changed comment would run every test.

**How it works.** The `r-code` job looks inside the `.R` files in `R/` and
`tests/`, and inside `DESCRIPTION`, with `.github/scripts/changed_code.R`:

| Changed | lint, format | R CMD check, pkgdown | test coverage |
|---|---|---|---|
| R code | yes | yes (pkgdown: only for `R/`) | yes |
| roxygen comments (`#'`) | yes | yes: they make the help pages | no |
| other comments, layout | yes | no | no |
| `DESCRIPTION`: version, date, title, description, authors, links | only lint | yes | no |
| `DESCRIPTION`: any other line, such as a dependency | only lint | yes | yes |

The script parses an R file before and after, and compares the code without
comments, so a `#` inside a string still counts as code. When unsure (a new or
deleted file, one that does not parse, an unknown earlier commit) it says
`code`. It prints `code`, `docs` or `comments` for each changed file. Try it on
the last commit:

```sh
Rscript .github/scripts/changed_code.R HEAD~1 R tests DESCRIPTION
```

**In `ci.yaml`.** The checks' own filters list the other files only:
`'R/**/!(*.R)'` instead of `'R/**'`. A check runs when its filter or `r-code`
says so:

```yaml
  test-coverage:
    needs: [changes, r-code]
    if: >-
      needs.changes.outputs.coverage == 'true' ||
      needs.r-code.outputs.code == 'true'
```

- `r-code` is a separate job because installing R takes about half a minute;
  lint and format do not wait for it.
- Its steps have the `if`, not the job: a skipped job also skips the jobs that
  need it.
- It is in the `needs` of `ci-ok`, so if it fails, `ci-ok` does too.
- It compares with the commit that `compare_with.sh` gives
  ([ci.md](ci.md#run-only-the-checks-a-change-needs)).

**Watch out**, before using this in another repo:

- **Files in `inst/` must start the tests**, except the word list. Apps, Stan
  models and examples there are often what the tests use.
- **A file that is read as text must count by file**, because its comments
  matter then, such as an example in `inst/` that the README shows, or a test
  that reads the source of an app. Search the tests for `readLines`, `readChar`
  or `parse` on source files, and leave those files out of the comment rule.
- **A test that reads the version** or another line of `DESCRIPTION` needs that
  line: take it out of `not_tested` in the script.

### R CMD check on Windows, Mac and other versions of R

**Problem.** A package can pass on Linux with the current R, and fail on
Windows, on a Mac or with another version of R. R-universe tests those too, but
only after the merge, and its answer can take more than an hour.

**How it works.** `R-CMD-check.yaml` runs these at the same time, so you wait
for the slowest one. Together they are the machines of
`usethis::use_github_action("check-standard")`.

| Machine | R | When | Takes, for a small package |
|---|---|---|---|
| Linux, Windows, Mac | current | every `try/` branch and pull request | 3 to 4 minutes |
| Linux | previous (`oldrel-1`) | the same | 4 minutes |
| Linux | next (`devel`) | a new release, every Monday, or by hand | 8 minutes |

It is one check in the list of files, and `ci-ok` needs every machine that ran.
A repo without a `DESCRIPTION`, such as a simulation study, is not a package and
does not need it.

**R-devel does not run for every change**, because there are no ready-made
packages for it on Linux: it has to build them itself. With heavy ones such as
brms that can take 20 minutes. It runs before a [release](versioning.md#release)
gets on `main`: when the version in `DESCRIPTION` has three numbers and no tag
yet. So go on with `.9000` after a release, or every push gets the long check.
R-universe also tests on R-devel after every merge. By hand:

```sh
gh workflow run R-CMD-check.yaml
```

**When R-devel is red:**

| The reason | What to do |
|---|---|
| your code or your test | fix it soon: the next version of R will have the same problem. Often a test is [too strict](testing.md#tests-that-also-pass-on-r-devel) |
| R-devel itself, or another package | wait, and look again next Monday. For a release: wait too, nothing else is held up |

**Watch out:**

- **Heavy packages that only slow tests need are not installed here** when the
  package has
  [slow tests](testing.md#slow-tests-run-them-only-when-a-change-can-affect-them)
  apart.
- **A suggested package that is not on CRAN**, such as cmdstanr, can stop the
  install on Windows and Mac only, with `Can't find package called cmdstanr`.
  There the install step looks up every suggested package to see whether pandoc
  is needed. When no vignette needs it, add `install-pandoc: false` to
  `setup-r-dependencies`. Otherwise give `setup-r` the place it comes from:
  `extra-repositories: https://stan-dev.r-universe.dev`.
- **Slow fits do not belong in this check**, because it would run them on every
  machine. Put `skip_on_cran()` in those tests and set `NOT_CRAN: false` at
  `check-r-package`. The test coverage check then runs them once.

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
- Branches use a fixed CmdStan, the weekly run the newest (see
  `slow-tests.yaml`). When a new one passes, raise the fixed number.
- Schedules run only from `main`, so a new one starts after the merge.

Source: <https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule>

### Coverage: with or without a Codecov token

The tests always run and must pass. The token is only for sending the result to
Codecov, which shows the number and the lines that no test runs.

**Add a token:**

1. Get it at [codecov.io](https://about.codecov.io): log in with GitHub and add
   the repo.
2. Give it to the repo. This works from any folder and asks for the token; paste
   it there:

   ```sh
   gh secret set CODECOV_TOKEN --repo <owner>/<name>
   ```

3. Check that it is there. This shows the name, never the token:

   ```sh
   gh secret list --repo <owner>/<name>
   ```

4. Send a first report:
   `gh workflow run test-coverage.yaml --repo <owner>/<name>`.

| | Public repo | Private repo |
|---|---|---|
| **with a token** | reports arrive; a failed upload makes the check red | the same |
| **without** | depends on "Global Upload Token" in the settings on Codecov: "Not required" lets reports in, "Required" refuses them ("Token required") | no reports |

Without a token a failed upload does not make the check red, so a missing report
can go unnoticed.

**Put the upload last.** When it fails, the steps after it do not run. So a
check of your own, such as running the README's examples, goes before it.

### R-universe: see if the new build is there

R-universe builds and checks a package after every merge. Nothing has to wait
for that: CI tests the same systems before the merge, and packages that need
each other can take each other
[from GitHub](versioning.md#change-two-packages-when-one-needs-the-other). Look
there before telling others to install the new version, or when a build failed:

```sh
owner=<owner>
package=<name>
curl -s "https://$owner.r-universe.dev/api/packages/$package" |
  jq -r '"commit \(._commit.id[0:7])", (._jobs[] | "\(.check)\t\(.r)\t\(.config)")'
git ls-remote "https://github.com/$owner/$package" refs/heads/main | cut -c1-7
```

**Compare the first and the last line.** If the commits differ, the new build is
not there yet and you see the old result.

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

**The same for R itself.** `setup-r` asks an outside server (`api.r-hub.io`) for
the newest version, and that server can be down for some minutes. `pkgdown.yaml`
then waits 10 minutes and tries once more. Only this job does that, because it
also runs on `main`, where a red result cannot be avoided by testing first.

- A real mistake in the website still fails, at once in "Build site". Only a
  `_pkgdown.yml` that cannot be read fails a minute later, after the 3 tries.
- It does not help when a server is down for longer. Run the failed check again
  later.
- Tried with pkgdown 2.2.1.

## Not this

- Dependabot or Renovate for new versions of R packages: neither supports R.
- Finding changed comments with `grep '^#'` on the diff: a line that starts
  with `#` inside a string is code. Let R parse the file.
- Running the full check locally before every push: CI on the branch is the
  check.
