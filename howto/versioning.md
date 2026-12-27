# Versioning a package

Which version number a package gets, when it changes, and how to release one.
This is the tidyverse convention from
[R Packages: lifecycle](https://r-pkgs.org/lifecycle.html), which is a looser
form of [Semantic Versioning](https://semver.org) that fits how R compares
versions.

## Install

```r
pak::pak(c("usethis", "desc", "cffr", "lifecycle"))
```

## The number

`major.minor.patch`, always three numbers for a release: `0.5.0`, not `0.5`.
Between releases there is a fourth, `.9000`, which means "in development, after
this release".

| Change since the last release | Before 1.0.0 | From 1.0.0 |
| --- | --- | --- |
| Only bug fixes | patch: 0.4.0 → 0.4.1 | patch: 1.2.0 → 1.2.1 |
| New functions or arguments; old code still works | minor: 0.4.0 → 0.5.0 | minor: 1.2.0 → 1.3.0 |
| Breaking: old code can stop working | minor: 0.4.0 → 0.5.0 | major: 1.2.0 → 2.0.0 |

- The biggest change decides: one breaking change among ten fixes is breaking.
- The numbers to the right go back to 0: 1.2.3 → 1.3.0.
- **Breaking** is: removing or renaming a function or argument, accepting fewer
  kinds of input, or changing a default or what a function returns.
- **1.0.0** says that the interface is settled. Go there on purpose, together
  with the `stable` lifecycle badge, not because 0.9 came before it.
- Numbers are compared one by one, so 0.10.0 is newer than 0.9.0.

## Use

### After a release: go to the development version

First thing on the next branch that changes the package:

```r
usethis::use_dev_version()   # 0.4.0 -> 0.4.0.9000
```

Commit other changes first: it stops when there are uncommitted ones. It
changes `Version` in `DESCRIPTION` and adds a `(development version)` heading to
`NEWS.md`. Without it, `main` and the release are different code with the same
number. Leave it at `.9000` for every later change; go to `.9001` only when
another package needs to ask for that exact state. Source:
<https://usethis.r-lib.org/reference/use_version.html>

If the package has standalone files, put the new version in their headers too:

```sh
Rscript .github/scripts/standalone_headers.R --fix
```

### With every change: a line in NEWS

One bullet per change that users notice, under `(development version)`, in the
same pull request. Start it with `Breaking change:` when it is one. At release
time these bullets tell which number comes next.

### Release

1. On a branch, with the number chosen from the table:

   ```r
   usethis::use_version("minor")           # or "patch", "major"
   desc::desc_set("Date", format(Sys.Date()))  # the year citation() shows
   cffr::cff_write(dependencies = FALSE)   # version and date in CITATION.cff
   devtools::build_readme()                # the citation in the README
   ```

   ```sh
   Rscript .github/scripts/standalone_headers.R --fix   # version in standalone files
   ```

   `use_version()` also turns the `(development version)` heading in `NEWS.md`
   into the number. It offers to commit, but never pushes by default.

2. Open a pull request, and merge it when it is green
   ([git.md](git.md#workflow)).

3. On the updated `main`, before anything else is merged:

   ```sh
   git switch main && git pull
   ```

   ```r
   usethis::use_github_release()
   ```

   Makes the tag `vX.Y.Z` and a GitHub release with the text from `NEWS.md`. It
   works for packages that are not on CRAN: it then releases the current commit.
   It is public straight away, so ask first; `publish = FALSE` makes a draft.
   Source: <https://usethis.r-lib.org/reference/use_github_release.html>

4. When CI on `main` is green, attach the versions the release was tested with
   (ask first: it is public):

   ```sh
   run=$(gh run list -w CI -b main -c "$(git rev-parse HEAD)" -s success -L 1 --json databaseId -q '.[0].databaseId')
   gh run download "$run" -n versions
   gh release upload vX.Y.Z versions.txt && rm versions.txt
   ```

   To go back to them, use the date in that file:
   `options(repos = "https://packagemanager.posit.co/cran/YYYY-MM-DD")` has CRAN
   as it was that day. Install a GitHub package by the commit in the file:
   `pak::pak("owner/repo@commit")`.

A released version never changes. A mistake in 0.5.0 is fixed in 0.5.1, not by
moving the tag.

### Remove or rename something

Give a warning for at least one release before removing it:

```r
old_name <- function(x) {
  lifecycle::deprecate_warn("0.5.0", "old_name()", "new_name()")
  new_name(x)
}
```

The number is the release in which the warning starts. For something only I use,
removing it at once is fine before 1.0.0, with a `Breaking change:` bullet that
says what to use instead.

### Ask for or install a version

```r
usethis::use_package("cached", min_version = "0.1.0")  # in a package that needs it
pak::pak("dm-k1/dmk@v0.3.0")                           # install one release
```

An analysis project records its versions with renv instead.

### Standalone files

A standalone file has the package in its name and the version in its header:
`R/standalone-dmk-theme.R` with `# version: 0.5.0`. usethis saves it as
`import-standalone-dmk-theme.R` and keeps the header, so a copy shows where it
comes from and how old it is. The lint job fails when a name or version is wrong.

Copy from a release when there is one; the link at the top of the copy then has
the version too:

```r
usethis::use_standalone("dm-k1/dmk", "dmk-theme", ref = "v0.5.0")
```

A copy with a `.9000` version comes from `main` between releases; its
`last-updated` date says more.

Copies from before 0.5.0 have no `dmk` in the name. When updating one, delete
the old file and change the lines that `source()` it, or both are loaded.

### What R-universe serves

By default the latest `main`, so also development versions. That is why
`.9000` matters: it shows people that they do not have the release. To serve
only releases, add `"branch": "*release"` to the package in `packages.json`; it
then takes the latest GitHub release, so a tag alone is not enough. Source:
<https://docs.r-universe.dev/publish/set-up.html>

## Not this

- `1.0-beta`, `1.0.0-rc.1`: valid in Semantic Versioning, but R refuses letters
  in a version.
- A new number for every pull request: collect changes under `.9000` and
  release when there is something worth installing.
- The version in a file name (`standalone-dmk-theme-0.5.0.R`): every update
  breaks the lines that `source()` it, and leaves the old file next to the new
  one.
- Dates as versions (`2026.12.1`): they do not say whether old code still works.
- Editing `Version` by hand: `use_version()` keeps `NEWS.md` in step.
