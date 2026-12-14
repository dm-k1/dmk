# Making an R package

My standard for a package. dmk itself follows it, so when a file is mentioned
below, copy it from dmk rather than writing it again.

## Install

```r
pak::pak(c("usethis", "devtools", "roxygen2", "testthat", "lintr", "pkgdown", "spelling"))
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
usethis::use_pkgdown_github_pages()
usethis::use_github(private = TRUE)   # only when I say so; see Git below
```

Then copy from dmk:

- `.lintr`: keeps the linters that catch bugs (unused objects, `T`/`F`,
  `1:length(x)`, `== NA`, snake_case names) and switches off the pure layout
  ones, because Air does the layout.
- `.github/workflows/`: `ci.yaml` runs only the checks a change needs and ends
  in one `ci-ok` job that always reports; that job is the one branch protection
  requires. It calls `R-CMD-check.yaml`, `test-coverage.yaml`, `lint.yaml`,
  `format-check.yaml` and `pkgdown.yaml`.
- `.Rbuildignore` entries for `air.toml`, `.lintr`, `_pkgdown.yml`, `howto`, `.vscode`.

In `DESCRIPTION`:

- `Authors@R`: use `192165061+dm-k1@users.noreply.github.com`, never a
  personal address.
- `Imports`: as few as possible. A package needed by one function goes in
  `Suggests`, and that function starts with `rlang::check_installed("pkg")`.

## Write code

- One file in `R/` per topic. A file that fills a gap in another package is
  called `<pkg>_ext.R` (for example `dplyr_ext.R`).
- Tidyverse-style names: snake_case, a verb first for actions
  (`format_p()`, `save_figure()`), a shared prefix for families (`mcse_prop()`,
  `mcse_mean()`).
- Settings are visible arguments with defaults, never fixed inside a helper or
  read from global variables or environment variables.
- Check inputs at the top with the internal `check_*()` helpers
  (`standalone-checks.R`) and report errors with `cli::cli_abort()`.
- Every exported function has roxygen docs with `@family`, `@examples` and at
  least one test in `tests/testthat/test-<file>.R`.
- Deprecate with `lifecycle`, never by deleting a function outright.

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

- Commit as `192165061+dm-k1@users.noreply.github.com`.
- Never commit to `main`. Work on a branch, open a pull request, merge only when
  every check is green, then delete the branch. Turn on "Automatically delete
  head branches" in the repo settings.
- Ask before every push.
- No AI files in the repo: no `CLAUDE.md`, `.claude/`, `AGENTS.md`, `.cursor/`,
  and no Co-Authored-By lines. Ignore them in `.git/info/exclude`, never in
  `.gitignore` or `.Rbuildignore`.

### Protect main

Once the repo is on GitHub and `ci.yaml` has run at least once, add the
ruleset "Protect main" (as on dmk). It blocks direct pushes, force pushes and
deleting `main`, and a pull request merges only when the `ci-ok` check is
green. No review is required, because I am the only author. Rulesets on
private repos need GitHub Pro; on a free account they work on public repos
only.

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

## Share code between projects

- Small helpers that a project should copy instead of depending on dmk go in
  `R/standalone-<topic>.R` with the standard header (repo, file,
  last-updated, license, imports, changelog). A project copies one with
  `usethis::use_standalone("dm-k1/dmk", "<topic>")`.
- A project that is not a package needs a short `DESCRIPTION` first:
  `Type: project`, `Package`, `Title`, `Version`.

## Release

```r
usethis::use_version("minor")   # updates DESCRIPTION and NEWS.md
```

Then tag the merge commit on `main` (`vX.Y.Z`), after asking before pushing the
tag. To appear on <https://dm-k1.r-universe.dev>, add the package to
`packages.json` in the `dm-k1.r-universe.dev` repo.

## When work becomes its own package

Graduate, don't hoard: when a topic grows past a few helpers, has its own
method or paper, or needs heavy dependencies, it gets its own package, and dmk
links to it from the README shelf.

## Not this

- `styler`: Air replaces it.
- `devtools::check()` before every commit: let CI do it.
- Editing `README.md` or `man/*.Rd` by hand: both are generated.
- `library()` or `require()` inside package code: use `pkg::fun()`.
- AI ignore patterns in `.gitignore`.
