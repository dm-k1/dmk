# CI for simulation studies and papers

What GitHub checks in a repo that is not a package: a simulation study, or a
paper with its analysis. Choosing checks, `ci-ok` and waiting work as in every
repo: [ci.md](ci.md). So does getting work on `main`, with a
[`try/` branch](try-branches.md) or a pull request.

A package is tested on many systems, because others use it. A study or a paper
has to give **the same results again**: one system, fixed versions, and a small
run from start to end.

**Is the repo private**, such as a paper that is not published yet? Then CI is
not recommended, because every run costs Actions minutes, also the monthly one.
Run the quick checks on your own computer
([checks-without-ci.md](checks-without-ci.md)), and set this up when the repo
becomes public.

## Find what you need

| I want to | Section |
|---|---|
| give a study or a paper its checks | [Set up](#set-up) |
| know what to check in a study, and why | [Simulation study](#simulation-study-what-to-check) |
| test a study that takes days | [The small run](#the-small-run) |
| test with exactly the software of the real run | [Same versions](#test-with-the-versions-of-the-real-run) |
| know what to check in a paper | [Paper](#paper-what-to-check) |
| keep slow or private work out of CI | [Paper](#paper-slow-models-and-private-data) |

## Set up

1. Record the package versions: `renv::init()`, or `renv::snapshot()` when the
   project has renv. Then look whether ragg is in `renv.lock`:
   [renv can miss it](plotting.md#the-same-figure-on-another-computer).
2. Copy the files, from the folder of the project. `-n` keeps files that are
   already there:

   ```sh
   cp -Rn path/to/dmk/howto/ci-files/study/. .   # a simulation study
   cp -Rn path/to/dmk/howto/ci-files/paper/. .   # a paper
   ```

3. Change what depends on the project:
   - study: the folders in `ci.yaml` (filter `study`) and `ci/static_check.R`,
     and the function and columns in `ci/small_run.R`. Then get the function
     that `static_check.R` uses:
     `usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")`.
   - paper: the version of Quarto and the format in `ci.yaml`. Commit
     `_extensions/` too.
4. Do the rest of [Set up in ci.md](ci.md#set-up). In a repo with a study and a
   paper, put the jobs in one `ci.yaml`, with one `ci-ok`.

## Use

### Simulation study: what to check

| Check | Finds | Job |
|---|---|---|
| layout, lint, workflow files, shell scripts | likely mistakes | `code` |
| functions that do not exist | a script that stops halfway ([testing-scripts.md](testing-scripts.md#find-mistakes-in-scripts-without-running-them)) | `tests` |
| tests of the study's own functions | wrong data, a wrong formula ([testing-scripts.md](testing-scripts.md#tests-outside-a-package-use-edition-3)) | `tests` |
| a small run of everything | parts that do not work together | `small-run` |
| the same once a month | old package versions that no longer install | all |

The first two jobs always run, because they are quick. The small run only when
one of its files changed. That list names what does start it: add a new folder
there, or it is never tested. With [mise](mise.md#a-simulation-study) a file on
no list is an error.

**Not needed:** Windows, Mac and other versions of R, or the newest packages. A
study runs on one system with fixed versions. Code that several studies use does
need that: put it in a package, with [the checks of a package](ci-packages.md).

### The small run

The whole study with real fits, but few datasets. White and others (2024) advise
about three repetitions to check the code. `ci/small_run.R` then looks at:

| Look at | Why |
|---|---|
| **nothing is missing:** every scenario and method has its datasets | a loop that skips something gives no error |
| **failed fits** | save them with the reason and count them. Left out silently, they change the results. When a failed dataset is replaced by a new one, nothing is missing: then check the number of failures itself |
| **a scenario with a known answer:** easy, with one very large dataset | the only check that the numbers are right, and not just there |
| **the same seeds give the same numbers** | then any single dataset can be [made again](simulation.md#any-single-dataset-again) |

- **Do not test the results themselves** with 3 datasets, such as bias or
  coverage: those differ by chance. That is for the real run, with its
  [Monte Carlo error](simulation.md#monte-carlo-standard-error-mcse).
- **A test on random numbers needs room.** Compare with a tolerance and fix the
  seed, or it fails now and then without a mistake.
- **Start it by hand before the real run:** Actions → CI → Run workflow.
- Running several workers, a study in batches, or a small run of an hour:
  [testing-scripts.md](testing-scripts.md#smoke-test-one-small-run-of-a-whole-simulation).
- A pipeline made with targets has its own way: `targets::tar_github_actions()`
  runs it on GitHub after every push, and keeps the results of what did not
  change. Only for work that fits on GitHub's computers.

### Test with the versions of the real run

**Problem.** A test with newer packages than the real run says little about that
run.

**On your own computer:** `renv.lock` is enough. `ci.yaml` installs those
versions, and the version of R that is in it. Not in `renv.lock`: CmdStan.
Install a fixed version of that ([stan.md](stan.md)).

**On a cluster or in the cloud:** use an image with everything in it, also
CmdStan and the system's own files. How to make one:
[containers.md](containers.md).

1. One workflow builds the image from `renv.lock` and publishes it.
2. The name of the image has a fingerprint of the files that decide what is in
   it. A changed `renv.lock` gives another image, so an old one is never used by
   mistake.
3. The tests and the real run use that same image:

   ```yaml
      - name: Is every function there?
        run: docker run --rm -v "$PWD":/project -w /project "$IMAGE" Rscript ci/static_check.R
   ```

**When a change makes a new image**, the tests have to wait for it.
`ci/wait_for_image.sh`, one of the files to copy, asks whether the image is
there, and stops when its build failed. In the job that tests, with
`actions: read` (an image that is not public also needs a `docker login` first):

```yaml
      - name: Wait for the image, if it is still being built
        env:
          GH_TOKEN: ${{ github.token }}
          BRANCH: ${{ github.head_ref || github.ref_name }}
          COMMIT: ${{ github.event.pull_request.head.sha || github.sha }}
        run: ci/wait_for_image.sh "$IMAGE" "$BRANCH" "$COMMIT"
```

- The workflow that builds the image must also start on pushes to `try/**`, or a
  [`try/` branch](try-branches.md) with a new `renv.lock` waits for an image
  that never comes.
- In a pull request `github.sha` is a temporary merge with `main`, for which no
  image is built. So take the last commit of the branch.
- A push while an earlier one is still building has no build of its own. So the
  script waits for every build of the branch, not only that of the last commit.
- Give the job a `timeout-minutes` longer than a build takes.

### Paper: what to check

| Check | Finds | Job |
|---|---|---|
| the paper builds, with the versions in `renv.lock` | a file that is only on your computer, a changed package | `render` |
| every citation and cross-reference is there | a `?` in the text. Quarto only warns, and calls the build a success | `render` |
| the same once a month | versions that no longer install | `render` |
| dead links, every month | a page that moved. Not needed for a merge: another website can be down | `links.yaml` |

The paper is also built again on `main`, because the runs of a
[`try/` branch](try-branches.md) are deleted with their files. The built paper
is on the page of the run, under Artifacts: what a reviewer or co-author would
get.

**Numbers come from the results, never typed.** Then a build with new results
changes the text too ([quarto.md](quarto.md#statistics-in-the-text)). CI cannot
see a typed number that is out of date.

### Paper: slow models and private data

CI builds the paper from what is in the repo, so choose what that is:

| Situation | In the repo | On GitHub |
|---|---|---|
| quick analysis, data may be public | data and code | runs everything |
| slow models or a simulation | also the saved results | reads the results, does not fit again |
| private data | code, and results without data of persons | the same: reads the results |

- For the last two, the analysis and the paper are separate steps: a script
  writes the results, the paper only reads them.
- Quarto's `freeze: auto` does something similar for a whole project: it keeps
  the output of the code in `_freeze/`. It does not notice when the data
  changed, only the document.
- Never upload private data as a secret or an artifact. An artifact of a public
  repo can be downloaded by anyone who is logged in to GitHub.

## Not this

- R CMD check for a repo without a `DESCRIPTION`: it is not a package.
- The whole simulation on GitHub: a job stops after 6 hours. The small run is
  the test.
- A pull request that waits for links to other websites.

Sources:
[White and others (2024), How to check a simulation study](https://doi.org/10.1093/ije/dyad134);
[Beaulieu-Jones and Greene (2017), Continuous analysis](https://doi.org/10.1038/nbt.3780);
[The Turing Way, continuous integration](https://book.the-turing-way.org/reproducible-research/ci);
[Quarto, freeze](https://quarto.org/docs/projects/code-execution.html#freeze);
[`tar_github_actions()`](https://docs.ropensci.org/targets/reference/tar_github_actions.html)
