# Making an R package

What a good R package has, and how to set it up. dmk itself is made like this,
so a file that is mentioned below can be copied from it.

## Find what you need

| I want to | Section |
|---|---|
| check what a good package has | [Checklist](#checklist) |
| start a new package | [Set up](#set-up-a-new-package) |
| write functions and errors | [code.md](code.md) |
| divide the code into files in `R/` | [Order the files](#order-the-files) |
| name an internal function | [Names of internal functions](#names-of-internal-functions) |
| know what to run while I work | [Daily loop](#daily-loop) |
| accept a word that the spelling check does not know | [Spelling](#spelling) |
| write the README, and in which order | [README](#readme) |
| add badges to the README | [Badges](#badges) |
| let others cite it | [Citation](#citation) |
| say what AI did | [AI statement](#ai-statement) |
| make a website | [pkgdown site](#pkgdown-site) |
| use a function in a project without depending on the package | [Share code](#share-code-between-projects) |
| release a version | [Release](#release) |
| know when code deserves a package of its own | [Its own package](#when-work-becomes-its-own-package) |

## Checklist

The links say how and why.

| What | How | Why and more |
| --- | --- | --- |
| `DESCRIPTION` with Title, Description, `URL` (repo and site), `BugReports`, your public contact address | below | [R Packages: DESCRIPTION](https://r-pkgs.org/description.html) |
| Licence | `usethis::use_mit_license()` | [R Packages: licensing](https://r-pkgs.org/license.html) |
| `README.Rmd` with the same parts in every package | `usethis::use_readme_rmd()` | [README](#readme) |
| Badges at the top of the README: CI, coverage, R-universe, lifecycle | [Badges](#badges) | [usethis badges](https://usethis.r-lib.org/reference/badges.html) |
| Citation: `CITATION.cff`, `Date` in `DESCRIPTION`, a Citation section in the README | [Citation](#citation) | [cffr](https://docs.ropensci.org/cffr/), [GitHub citation files](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-citation-files) |
| AI statement in the README | [AI statement](#ai-statement) | |
| `NEWS.md`, one entry per change that users notice | `usethis::use_news_md()` | [R Packages: NEWS](https://r-pkgs.org/other-markdown.html#sec-news) |
| Version numbers: `.9000` between releases, a tag and GitHub release for each one | `usethis::use_version()` | [versioning.md](versioning.md) |
| Tests (testthat 3rd edition), one test file per `R/` file | `usethis::use_testthat(3)` | [R Packages: testing](https://r-pkgs.org/testing-basics.html) |
| Coverage on Codecov, with or without a token | `test-coverage.yaml` | [ci-packages.md](ci-packages.md#coverage-with-or-without-a-codecov-token) |
| Lint with lintr, format with Air, spell check | `.lintr`, `use_air()`, `lint.yaml` ([Spelling](#spelling)) | [lintr](https://lintr.r-lib.org), [Air](https://posit-dev.github.io/air/) |
| Docs with roxygen markdown; every export has `@family`, `@examples` | `usethis::use_roxygen_md()` | [R Packages: function docs](https://r-pkgs.org/man.html) |
| pkgdown site on GitHub Pages | [pkgdown site](#pkgdown-site) | [pkgdown](https://pkgdown.r-lib.org) |
| CI that runs only the checks a change needs, summed up by `ci-ok` | copy the workflows | [ci-packages.md](ci-packages.md) |
| Dependencies tested weekly with their newest versions; the versions listed with each release | `R-CMD-check.yaml` | [ci-packages.md](ci-packages.md#new-versions-of-dependencies), [versioning.md](versioning.md#release) |
| `main` only takes what is green, from a `try/` branch or a pull request; branches deleted afterwards | the ruleset | [ci.md](ci.md#protect-main), [try-branches.md](try-branches.md) |
| A pull request can merge by itself once CI is green | `gh repo edit --enable-auto-merge` | [ci.md](ci.md#merge-by-itself-once-green) |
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
usethis::create_package("path/to/<name>", rstudio = FALSE)
usethis::use_git()
usethis::use_mit_license()        # or use_gpl_license() when code is adapted from GPL code
usethis::use_roxygen_md()
usethis::use_testthat(3)
usethis::use_readme_rmd()
usethis::use_news_md()
usethis::use_air()                # adds air.toml and editor settings
usethis::use_lifecycle_badge("experimental")
usethis::use_github(private = TRUE)   # makes the repo on GitHub; see Git below
usethis::use_pkgdown_github_pages()   # needs the GitHub repo
cffr::cff_write(dependencies = FALSE) # after the URL is in DESCRIPTION
```

Then write the [README](#readme), and copy the files in
[`ci-files/package`](ci-packages.md#set-up):

- `.lintr`: keeps the linters that catch bugs (unused objects, `T`/`F`,
  `1:length(x)`, `== NA`, snake_case names) and switches off the pure layout
  ones, because Air does the layout.
- `air.toml`: empty on purpose. Air then uses a line width of 80, its default
  and that of the tidyverse style. Do not set another `line-width`, so code
  looks the same in every repo. Air does not wrap comments or Markdown: keep
  those at 80 yourself.
- `.github/workflows/`: `ci.yaml` runs only the checks a change needs and ends
  in one `ci-ok` job that always reports; that job is the one branch protection
  requires (see [ci-packages.md](ci-packages.md)). It calls `R-CMD-check.yaml`,
  `test-coverage.yaml`, `lint.yaml`, `format-check.yaml` and `pkgdown.yaml`.
- `.gitignore` entries for `*.Rproj` and `.Rproj.user`. These are two different
  things: the project file of RStudio and its folder with temporary files. A
  line for one does not cover the other. `create_package()` makes the project
  file when it runs in RStudio, unless `rstudio = FALSE`. Also
  `tests/testthat/_problems/` and `tests/testthat/testthat-problems.rds`, which
  testthat leaves after a failed test.
- `.Rbuildignore` entries for the same files, and for `air.toml`, `.lintr`,
  `_pkgdown.yml`, `howto`, `.vscode`, `notes` (see
  [git.md](git.md#notes-folder)).

In `DESCRIPTION`:

- `Authors@R`: your public contact address, the same one in every package.
  Commits keep the noreply address (see [git.md](git.md#workflow)).
- `Imports`: as few as possible. A package needed by one function goes in
  `Suggests`, and that function starts with `rlang::check_installed("pkg")`.
  When only slow tests need a heavy one, see
  [slow tests](testing.md#slow-tests-run-them-only-when-a-change-can-affect-them).
- `Language: en-GB`: the language of the [spelling check](#spelling). Without
  this line it checks American English.
- Minimum versions: only with a reason, such as a function that is new in that
  version (see its NEWS) or an old version that gave an error:
  `usethis::use_package("brms", min_version = "2.21.0")`. Old versions are not
  tested, so no minimum does not mean that every version works.

## Write code

How to write the functions themselves, and their errors, is the same in a
package and a script: [code.md](code.md). Only for a package:

- Files in `R/` by part, and internal functions that show their part in their
  name: see [Order the files](#order-the-files). A file that fills a gap in
  another package is called `<pkg>_ext.R` (for example `dplyr_ext.R`).
- Every exported function has roxygen docs with `@family`, `@examples` and at
  least one test in `tests/testthat/test-<file>.R`.
- Remove or rename a function at once, or deprecate it first: that depends on
  how settled the package is. See
  [versioning.md](versioning.md#remove-or-rename-something).

## Order the files

**Problem.** In a big package you cannot guess which file a function is in, or
whether another file uses it.

**How it works.** R does not read subfolders of `R/`, so the names do that work.
There are three kinds of files, each one or a few:

1. **What users call**: the exported functions.
2. **The inside**: one or a few files per part, such as the part that makes the
   work, or the part that follows it.
3. **General tools**: small functions that every part can use.

Each name starts with the word of its part, its *family word*, so the files of
one part are next to each other:

```text
R/
  study_plan.R          what users call: make and read a plan
  study_results.R       what users call: read the results
  batch_make.R          inside: dividing the work
  batch_save.R          inside: saving it
  worker_run.R          inside: doing it
  tool_files.R          general tools: reading and writing files
  <name>-package.R
```

### Names of internal functions

The name of an internal function shows where it is and who uses it:

| Internal function | Name | Example |
|---|---|---|
| Other files use it | starts with the family word of its file | `batch_split()` in `batch_make.R` |
| Only its own file uses it | no family word | `check_size()`, below `batch_split()` |

- This also holds for general tools: `tool_write()` in `tool_files.R`.
- When another file starts to use a helper, it gets the family word. If it does
  not belong to that family, it moves to the file where it does.
- **Exported functions are free**: choose their names for who calls them, such
  as `create_plan()` and `read_results()`. A shared first word is possible, not
  needed.
- No dot before internal names: `NAMESPACE` already says what is internal.

A script can list all internal functions and show which names do not fit:
[restructuring.md](restructuring.md#which-functions-does-each-file-have).

### Inside a file

Exported and internal functions may share a file. A line with dashes up to 80
wide divides it into sections, one for each main function and its helpers:

```r
# Split the work ---------------------------------------------------------------

batch_split <- function(n, size) {
  check_size(size)
  split(seq_len(n), ceiling(seq_len(n) / size))
}

check_size <- function(size) {
  stopifnot(size >= 1)
}

# Count the batches ------------------------------------------------------------

batch_count <- function(n, size) {
  length(batch_split(n, size))
}
```

- Exported functions come first, internal ones below. In a section, the main
  function comes first and its helpers stand below it.
- RStudio and VS Code show these lines in the outline of the file.

### How many files?

- **Do not aim for a number.** A file is one part, or one topic of a big part:
  not one function per file, and not everything in one. It is wrong when you
  cannot guess which file a function is in.
- A file over about 500 lines is a sign to split it, along a section.
- Do not join functions, or make a second package, only to have fewer files.
- Only worth it from about five files. A package with three needs no parts and
  no family words.

### Watch out

- No numbers or letters for the order (`1a_`, `2b_`): a new file in between
  means renaming all the ones after it.
- Tests have the same names: `tests/testthat/test-batch_make.R`.
- Fixed names stay as they are: `<name>-package.R` and
  `standalone-<name>-<topic>.R`.
- Names that no longer fit: see
  [Rename once](restructuring.md#rename-once).
- The names are for whoever reads the code. Users see the order of the reference
  page, from `_pkgdown.yml`.
- R loads the files in alphabetical order, which only matters for code that runs
  while the package is built.

For a big example, see [targets](https://github.com/ropensci/targets/tree/main/R):
almost 300 files, nearly all starting with `tar_`, `class_` or `utils_`.

Sources: [R Packages](https://r-pkgs.org/code.html) and the tidyverse style
guide on [files in a package](https://style.tidyverse.org/package-files.html).

## Daily loop

```r
devtools::load_all()
devtools::document()
devtools::test()
lintr::lint_package()
spelling::spell_check_package()
devtools::build_readme()   # after editing README.Rmd; never edit README.md
```

```sh
air format .
```

Do not run `devtools::check()` every time: CI on the branch is the check.
Run it locally only before a release or when it is not clear why CI fails.

## Spelling

`lint.yaml` checks the spelling of the help pages, `DESCRIPTION`, the README,
NEWS and the vignettes. A mistake fails the check. It is not one of the tests,
because those do not run when only the README or NEWS changed.

A correct word that it does not know goes in `inst/WORDLIST`:

```r
spelling::spell_check_package()   # what does it find?
spelling::update_wordlist()       # after fixing the real mistakes: accept the rest
```

`usethis::use_spell_check()` is not needed: it puts the check in the tests.

Choose one English for all your packages. Here it is British: colour,
behaviour, analyse, normalise. With `en-GB` the check rejects "color", but it
accepts both "normalise" and "normalize", so look for the last kind yourself.

Not everything can follow it. Names of functions, arguments and fields stay as
they are, such as `palette.colors()` or `License:` in `DESCRIPTION`, and so do
titles of publications.

## Git

Branches, pull requests and commit identity:
see [git.md](git.md#workflow). Protect `main` with the ruleset in
[ci.md](ci.md#protect-main) once the repo is on GitHub.

## README

A reader wants to know what the package does, whether it helps them, and how to
get it. Use the same parts, names and order in every package:

| Part | What goes in it |
|---|---|
| name and [badges](#badges) | |
| the opening, without a heading | one or two sentences: what it does, for whom, and why use it. No terms that only an expert knows |
| Installation | code to copy: R-universe or CRAN if it is there, then `pak::pak("<owner>/<name>")` |
| Example | the smallest useful one, that runs, with its output |
| What it does not do | limits that a user would otherwise find out too late |
| Related work | similar packages, and when to use those instead |
| [Citation](#citation) | the output of `citation()` |
| [AI statement](#ai-statement) | what AI did, and who checked it |

- Leave out a part that has nothing to say. Extra parts, such as a main feature
  that needs explaining, go after Example.
- A warning, such as "experimental", comes after the opening: first say what it
  is.
- No part on the licence: it is in `DESCRIPTION` and GitHub shows it. Add
  "Licence" only when it needs explaining, such as files with different ones.
- What is only for people who work on the package, such as running the tests,
  does not go here.
- No output that differs per computer or per run, such as the path of a
  temporary folder.
- Details go in the help pages or an article. The README links to them.

A repo that is not a package, such as a study or a paper, has the same opening,
Citation and AI statement. In place of Installation and Example it says how to
run it, and what is where. It needs a `CITATION.cff` too, written by hand.

Sources: [R Packages](https://r-pkgs.org/other-markdown.html#sec-readme), the
template of `usethis::use_readme_rmd()`, and the
[rOpenSci guide](https://devguide.ropensci.org/pkg_building.html#readme). They
differ on whether the example or the installation comes first. This follows
usethis and rOpenSci. The AI statement is an addition, in none of the three.

## Badges

Between the `badges: start` and `badges: end` lines of `README.Rmd`:

```markdown
[![CI](https://github.com/<owner>/<name>/actions/workflows/ci.yaml/badge.svg)](https://github.com/<owner>/<name>/actions/workflows/ci.yaml)
[![Full check](https://github.com/<owner>/<name>/actions/workflows/R-CMD-check.yaml/badge.svg?branch=main)](https://github.com/<owner>/<name>/actions/workflows/R-CMD-check.yaml)
[![Codecov test coverage](https://codecov.io/gh/<owner>/<name>/graph/badge.svg)](https://app.codecov.io/gh/<owner>/<name>)
[![R-universe version](https://<owner>.r-universe.dev/<name>/badges/version)](https://<owner>.r-universe.dev/<name>)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
```

- CI: the `ci.yaml` badge, because `ci-ok` sums up every check.
- Full check: did the last full check on `main` pass, also on R-devel? It runs
  every Monday with the newest dependencies. The checks of a normal push belong
  to the CI badge, so this one says "no status" until the first Monday. To see
  it sooner, start it once by hand: `gh workflow run R-CMD-check.yaml`. Leave
  out `?event=schedule` in the link: then runs by hand do not count
  ([ci-packages.md](ci-packages.md#new-versions-of-dependencies)).
- Coverage: shows a number once a report has arrived, usually with a
  `CODECOV_TOKEN`
  ([ci-packages.md](ci-packages.md#coverage-with-or-without-a-codecov-token)).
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

The last section of `README.Rmd` says what AI did and who checked it. For
example:

```markdown
## AI statement

I used Claude (Claude Code) to help write, test and review the code and the
documentation. I checked and tested every change before it was merged.
```

## pkgdown site

`usethis::use_pkgdown_github_pages()` sets up `_pkgdown.yml`, the `gh-pages`
branch and the site URL in `DESCRIPTION`. Then:

- `pkgdown.yaml` (called by `ci.yaml`) builds the site for every branch that
  changes it, and publishes it only from `main`.
- If the build fails because a server refuses a download, see
  [ci-packages.md](ci-packages.md#when-the-website-build-cannot-download-a-file).
- GitHub Pages serves private repos only on a paid plan: a private package
  gets its site once it is public.
- In `_pkgdown.yml`: `template: bootstrap: 5`, a link to your R-universe in the
  navbar if you have one, and a `reference:` section per
  `@family`, so the reference index is grouped by topic (copy from dmk).
- Preview locally with `pkgdown::build_site()` only when changing the layout.

## Share code between projects

- Small helpers that a project should copy instead of depending on your package
  go in `R/standalone-<package>-<topic>.R` with the standard header (repo, file,
  version, last-updated, license, imports, changelog). A project copies one with
  `usethis::use_standalone("<owner>/<package>", "<package>-<topic>")`. The
  package is in the name, so a copy shows where it comes from; the version is in
  the header ([versioning.md](versioning.md#standalone-files)).
- A project that is not a package needs a short `DESCRIPTION` first:
  `Type: project`, `Package`, `Title`, `Version`.

## Release

Which number comes next and the steps to release it: see
[versioning.md](versioning.md#release).

For [R-universe](https://docs.r-universe.dev), add the package to
`packages.json` in your repo `<owner>.r-universe.dev`. For a DOI, switch the
repo on in [Zenodo](https://zenodo.org/account/settings/github/) before
releasing; each GitHub release then gets one.

## When work becomes its own package

Graduate, don't hoard: when a topic grows past a few helpers, has its own method
or paper, or needs heavy dependencies, it gets its own package. The old one
links to it from its README.

## Not this

- `renv.lock` in a package: a package has to work with the versions its users
  have. renv is for analysis projects, which need the same versions each time.
- `styler`: Air replaces it.
- `devtools::check()` before every commit: let CI do it.
- Editing `README.md` or `man/*.Rd` by hand: both are generated.
- `library()` or `require()` inside package code: use `pkg::fun()`.
- AI ignore patterns in `.gitignore`.
- A hand-written `CITATION.cff` in a package: `cffr` writes it from
  `DESCRIPTION`.
