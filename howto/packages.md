# Making an R package

My standard for a package. dmk itself follows it, so when a file is mentioned
below, copy it from dmk rather than writing it again.

## Checklist

Every package of mine has all of these. The links say how and why.

| What | How | Why and more |
| --- | --- | --- |
| `DESCRIPTION` with Title, Description, `URL` (repo and site), `BugReports`, noreply address | below | [R Packages: DESCRIPTION](https://r-pkgs.org/description.html) |
| Licence | `usethis::use_mit_license()` | [R Packages: licensing](https://r-pkgs.org/license.html) |
| `README.Rmd` with install, example and the sections below | `usethis::use_readme_rmd()` | [R Packages: README](https://r-pkgs.org/other-markdown.html#sec-readme) |
| Badges at the top of the README: CI, coverage, R-universe, lifecycle | [Badges](#badges) | [usethis badges](https://usethis.r-lib.org/reference/badges.html) |
| Citation: `CITATION.cff`, `Date` in `DESCRIPTION`, a Citation section in the README | [Citation](#citation) | [cffr](https://docs.ropensci.org/cffr/), [GitHub citation files](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-citation-files) |
| AI statement in the README | [AI statement](#ai-statement) | |
| `NEWS.md`, one entry per change that users notice | `usethis::use_news_md()` | [R Packages: NEWS](https://r-pkgs.org/other-markdown.html#sec-news) |
| Version numbers: `.9000` between releases, a tag and GitHub release for each one | `usethis::use_version()` | [versioning.md](versioning.md) |
| Tests (testthat 3rd edition), one test file per `R/` file | `usethis::use_testthat(3)` | [R Packages: testing](https://r-pkgs.org/testing-basics.html) |
| Coverage on Codecov, with or without a token | `test-coverage.yaml` | [ci.md](ci.md#set-up) |
| Lint with lintr, format with Air, spell check | `.lintr`, `use_air()`, `use_spell_check()` | [lintr](https://lintr.r-lib.org), [Air](https://posit-dev.github.io/air/) |
| Docs with roxygen markdown; every export has `@family`, `@examples` | `usethis::use_roxygen_md()` | [R Packages: function docs](https://r-pkgs.org/man.html) |
| pkgdown site on GitHub Pages | [pkgdown site](#pkgdown-site) | [pkgdown](https://pkgdown.r-lib.org) |
| CI that runs only the checks a change needs, summed up by `ci-ok` | copy the workflows | [ci.md](ci.md) |
| Dependencies tested weekly with their newest versions; the versions listed with each release | `R-CMD-check.yaml` | [ci.md](ci.md#new-versions-of-dependencies), [versioning.md](versioning.md#release) |
| `main` protected; branches deleted after merge | the ruleset | [ci.md](ci.md#protect-main), [git.md](git.md#workflow) |
| On R-universe | `packages.json` | [Release](#release) |

## Install

```r
pak::pak(c(
  "usethis", "devtools", "roxygen2", "testthat", "lintr", "pkgdown", "spelling",
  "cffr", "lifecycle"
))
```

```sh
brew install air   # formatter; also install the Air extension in the editor
```

## Set up a new package

```r
usethis::create_package("~/github/packages/<name>")
usethis::use_git()
usethis::use_mit_license()        # or use_gpl_license() when code is adapted from GPL code
usethis::use_roxygen_md()
usethis::use_testthat(3)
usethis::use_readme_rmd()
usethis::use_news_md()
usethis::use_spell_check()
usethis::use_air()                # adds air.toml and editor settings
usethis::use_lifecycle_badge("experimental")
usethis::use_github(private = TRUE)   # only when I say so; see Git below
usethis::use_pkgdown_github_pages()   # needs the GitHub repo
cffr::cff_write(dependencies = FALSE) # after the URL is in DESCRIPTION
```

Then add the other [badges](#badges), the [citation](#citation) and
[AI statement](#ai-statement) sections to `README.Rmd`, and copy from dmk:

- `.lintr`: keeps the linters that catch bugs (unused objects, `T`/`F`,
  `1:length(x)`, `== NA`, snake_case names) and switches off the pure layout
  ones, because Air does the layout.
- `.github/workflows/`: `ci.yaml` runs only the checks a change needs and ends
  in one `ci-ok` job that always reports; that job is the one branch protection
  requires (see [ci.md](ci.md)). It calls `R-CMD-check.yaml`, `test-coverage.yaml`, `lint.yaml`,
  `format-check.yaml` and `pkgdown.yaml`.
- `.Rbuildignore` entries for `air.toml`, `.lintr`, `_pkgdown.yml`, `howto`, `.vscode`,
  `notes` (see [git.md](git.md#notes-folder)).

In `DESCRIPTION`:

- `Authors@R`: use `dm.kloppenburg@outlook.com`, the public contact address,
  never a personal one. Commits keep the noreply address (see `git.md`).
- `Imports`: as few as possible. A package needed by one function goes in
  `Suggests`, and that function starts with `rlang::check_installed("pkg")`.
- Minimum versions: only with a reason, such as a function that is new in that
  version (see its NEWS) or an old version that gave an error:
  `usethis::use_package("brms", min_version = "2.21.0")`. Old versions are not
  tested, so no minimum does not mean that every version works.

## Write code

- One file in `R/` per topic, in a fixed order: see [Order the files](#order-the-files). A file that fills a gap in another package is
  called `<pkg>_ext.R` (for example `dplyr_ext.R`).
- Tidyverse-style names: snake_case, a verb first for actions
  (`format_p()`, `save_figure()`), a shared prefix for families (`mcse_prop()`,
  `mcse_mean()`).
- Settings are visible arguments with defaults, never fixed inside a helper or
  read from global variables or environment variables.
- Check inputs at the top with the internal `check_*()` helpers
  (`standalone-dmk-checks.R`) and report errors with `cli::cli_abort()`.
- Every exported function has roxygen docs with `@family`, `@examples` and at
  least one test in `tests/testthat/test-<file>.R`.
- Deprecate with `lifecycle`, never by deleting a function outright.

## Order the files

R does not read subfolders of `R/`, so the order is in the file names: a number for
the group and a letter for the place in it.

| Group | What is in it | Order within it |
| --- | --- | --- |
| `1` | Interface: the functions people call | the order they use them in |
| `2` | Engine: internal functions | the order a call goes through them |
| `3` | Examples: example data and studies | |

```text
R/
  1a_create_plan.R
  1b_read_study.R
  1c_run_plans.R
  2a_plan_files.R
  2b_tasks.R
  2c_check_code.R
  3a_example_study.R
  SimScheduler-package.R
```

- Exported and internal functions are never in the same file. A small helper that
  only one exported function uses may stay below it.
- The most general function of a file comes first, its helpers below it.
- Tests have the same names: `tests/testthat/test-1c_run_plans.R`.
- Fixed names stay as they are: `<name>-package.R` and
  `standalone-<name>-<topic>.R`.
- To insert a file, rename the ones after it with `git mv`, tests too, and run
  `devtools::document()`: the help pages name their source file.
- Only worth it from about five files. A package with three needs no numbers.
- The numbers are for whoever reads the code. Users see the order of the reference
  page, from `_pkgdown.yml`.

[SimScheduler](https://github.com/dm-k1/SimScheduler) is an example. R loads the files
in alphabetical order, which only matters for code that runs while the package is
built.

## Daily loop

```r
devtools::load_all()
devtools::document()
devtools::test()
lintr::lint_package()
devtools::build_readme()   # after editing README.Rmd; never edit README.md
```

```sh
air format .
```

Do not run `devtools::check()` every time: CI on the pull request is the check.
Run it locally only before a release or when CI fails in a way I cannot read.

## Git

Branches, pull requests and commit identity:
see [git.md](git.md#workflow). Protect `main` with the ruleset in
[ci.md](ci.md#protect-main) once the repo is on GitHub.

## Badges

Between the `badges: start` and `badges: end` lines of `README.Rmd`:

```markdown
[![CI](https://github.com/dm-k1/<name>/actions/workflows/ci.yaml/badge.svg)](https://github.com/dm-k1/<name>/actions/workflows/ci.yaml)
[![Weekly check](https://github.com/dm-k1/<name>/actions/workflows/R-CMD-check.yaml/badge.svg?event=schedule)](https://github.com/dm-k1/<name>/actions/workflows/R-CMD-check.yaml?query=event%3Aschedule)
[![Codecov test coverage](https://codecov.io/gh/dm-k1/<name>/graph/badge.svg)](https://app.codecov.io/gh/dm-k1/<name>)
[![R-universe version](https://dm-k1.r-universe.dev/<name>/badges/version)](https://dm-k1.r-universe.dev/<name>)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
```

- CI: the `ci.yaml` badge, because `ci-ok` sums up every check.
- Weekly check: did the last weekly run, with the newest dependencies, pass?
  Shows "no status" until the first one ([ci.md](ci.md#new-versions-of-dependencies)).
- Coverage: shows a number only when the repo has a `CODECOV_TOKEN`
  ([ci.md](ci.md#set-up)).
- R-universe: shows a version once the package is in `packages.json`.
- Lifecycle: `usethis::use_lifecycle_badge("experimental")` writes it;
  `stable` once the interface is settled.

## Citation

```r
cffr::cff_write(dependencies = FALSE)   # CITATION.cff from DESCRIPTION, adds it to .Rbuildignore
```

`dependencies = FALSE` leaves out the list of every package used. GitHub then
shows "Cite this repository". Put a `Date: YYYY-MM-DD` line under `Version` in
`DESCRIPTION`: without it `citation()` has no year when the README is built
locally. Run it again after changing the
version or the authors (see [Release](#release)). `citation("<name>")` works
without an `inst/CITATION` file: R builds it from `DESCRIPTION`.

In `README.Rmd`:

````markdown
## Citation

```{r, comment = ""}
citation("<name>")
```
````

## AI statement

The last section of `README.Rmd`, saying what AI did and that I checked it:

```markdown
## AI statement

I used Claude (Claude Code) to help write, test and review the code and the
documentation. I checked and tested every change before it was merged.
```

## pkgdown site

`usethis::use_pkgdown_github_pages()` sets up `_pkgdown.yml`, the `gh-pages`
branch and the site URL in `DESCRIPTION`. Then:

- `pkgdown.yaml` (called by `ci.yaml`) builds the site on pull requests and
  deploys it on pushes to `main`.
- If the build fails because a server refuses a download, see
  [ci.md](ci.md#when-the-website-build-cannot-download-a-file).
- GitHub Pages serves private repos only on a paid plan: a private package
  gets its site once it is public.
- In `_pkgdown.yml`: `template: bootstrap: 5`, the shelf link to
  <https://dm-k1.r-universe.dev> in the navbar, and a `reference:` section per
  `@family`, so the reference index is grouped by topic (copy from dmk).
- Preview locally with `pkgdown::build_site()` only when changing the layout.

## Share code between projects

- Small helpers that a project should copy instead of depending on dmk go in
  `R/standalone-dmk-<topic>.R` with the standard header (repo, file, version,
  last-updated, license, imports, changelog). A project copies one with
  `usethis::use_standalone("dm-k1/dmk", "dmk-<topic>")`. The package is in the
  name, so a copy shows where it comes from; the version is in the header
  ([versioning.md](versioning.md#standalone-files)).
- A project that is not a package needs a short `DESCRIPTION` first:
  `Type: project`, `Package`, `Title`, `Version`.

## Release

Which number comes next and the steps to release it: see
[versioning.md](versioning.md#release).

To appear on <https://dm-k1.r-universe.dev>, add the package to
`packages.json` in the `dm-k1.r-universe.dev` repo. For a DOI, switch the repo
on in [Zenodo](https://zenodo.org/account/settings/github/) before releasing;
each GitHub release then gets one.

## When work becomes its own package

Graduate, don't hoard: when a topic grows past a few helpers, has its own
method or paper, or needs heavy dependencies, it gets its own package, and dmk
links to it from the README shelf.

## Not this

- `renv.lock` in a package: a package has to work with the versions its users
  have. renv is for analysis projects, which need the same versions each time.
- `styler`: Air replaces it.
- `devtools::check()` before every commit: let CI do it.
- Editing `README.md` or `man/*.Rd` by hand: both are generated.
- `library()` or `require()` inside package code: use `pkg::fun()`.
- AI ignore patterns in `.gitignore`.
- A hand-written `CITATION.cff`: `cffr` writes it from `DESCRIPTION`.
