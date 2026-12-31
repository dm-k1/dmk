# Jupyter notebooks with R

An analysis as notebooks: the notebooks tell the story and show the results,
the code that does the work lives in `R/`, and slow steps are cached so a
restarted kernel is back in seconds.

## Find what you need

| I want to | Section |
|---|---|
| install Jupyter with the R kernel | [Install](#install) |
| know which file goes where | [Folder layout](#folder-layout) |
| keep data out of Git | [.gitignore](#gitignore), [Outputs](#outputs-and-participant-data) |
| start a new notebook | [The first cells](#the-first-cells) |
| not run slow steps again | [Cache the slow steps](#cache-the-slow-steps) |
| keep a notebook short | [Keep code out of the cells](#keep-code-out-of-the-cells) |
| make plots of the right size | [Plots](#plots) |
| check the code in notebooks | [Lint the notebooks](#lint-the-notebooks) |
| run a notebook from the shell | [Run it without opening it](#run-a-notebook-without-opening-it) |

## Install

JupyterLab is Python: install it in a virtual environment per project, so the
versions are recorded with the project. More on environments, VS Code and Data
Wrangler: [python.md](python.md).

```sh
uv venv --python 3.12
uv pip install jupyterlab
uv pip freeze > requirements-frozen.txt   # the versions, for later
source .venv/bin/activate
```

The R kernel, once per R version, from a shell where the venv is active (so
`jupyter` is found):

```sh
Rscript -e 'pak::pak(c("IRkernel", "IRdisplay"))'
Rscript -e 'IRkernel::installspec(displayname = "R 4.6")'
```

Start with `jupyter lab` from the project folder. Pick the R kernel for each
new notebook.

## Set up

### Folder layout

```
project/
├── DESCRIPTION            # Type: project; lets usethis add standalone files
├── .lintr
├── .gitignore
├── renv.lock              # R package versions
├── requirements-frozen.txt  # Python (Jupyter) versions
├── 01_clean.ipynb         # one notebook per analysis, run top to bottom
├── 02_efa.ipynb
├── R/
│   ├── clean.R            # this study's code
│   ├── helpers.R
│   ├── plots.R
│   └── import-standalone-*.R   # copied from dmk, never edited here
├── tools/lint.R
├── data/                  # raw data, never committed
└── cache/                 # cached() results, never committed
```

A minimal `DESCRIPTION`, so `usethis::use_standalone()` works and records the
packages the standalone files need:

```
Type: project
Package: myanalysis
Title: Reanalysis of ...
Version: 0.0.1
```

Then copy the dmk code the notebooks need:

```r
usethis::use_standalone("dm-k1/dmk", "dmk-plot-layers")   # brings standalone-dmk-theme.R
usethis::use_standalone("dm-k1/dmk", "dmk-parallel-analysis")
```

Rerun the same line to update a copy to dmk's newest version. It overwrites
the file, so a fix belongs in dmk, not in the copy.

`cached()`, for the slow steps, is not a copied file but a package of its own,
[cached](https://github.com/dm-k1/cached), from R-universe:

```r
install.packages(
  "cached",
  repos = c("https://dm-k1.r-universe.dev", "https://cloud.r-project.org")
)
```

### .gitignore

```
# Participant data and cached results (which hold row-level data)
data/
cache/

.venv/
.ipynb_checkpoints/
.Rhistory
.RData
.DS_Store
```

### The first cells

Every notebook starts the same way: packages, then the project's code, then
the settings that change results, then the plot style.

```r
# Packages used by this notebook and the files in R/ (versions in renv.lock).
# Installs any that are missing; renv::restore() installs the recorded ones.
packages <- c("cached", "ggplot2", "patchwork", "psych", "rlang")
installed <- vapply(packages, requireNamespace, logical(1), quietly = TRUE)
if (any(!installed)) {
  install.packages(
    packages[!installed],
    repos = c("https://dm-k1.r-universe.dev", "https://cloud.r-project.org")
  )
}
library(cached)
```

```r
# The project's code: this study's functions, then the dmk standalone files
for (file in list.files("R", pattern = "\\.R$", full.names = TRUE)) {
  source(file)
}

# Reproducible random numbers in parallel (see parallel.md). The results
# depend on the core count, so fix it here; each analysis sets its own seed.
RNGkind("L'Ecuyer-CMRG")
options(mc.cores = 7)

# Cached results of this notebook (holds row-level data: keep it private)
options(cached.dir = "cache/02_efa")
```

```r
library(ggplot2)
set_theme_dmk(geoms = TRUE)
options(repr.plot.width = 14, repr.plot.height = 6)   # plot size, inches
```

The order does not matter while the files only define functions. If a file
also runs code at the top level, `source()` the files it needs first, by name.

## Use

### Cache the slow steps

Wrap every step that takes more than a few seconds in `cached()`:

```r
pa <- cached("parallel_analysis_12_items", {
  set.seed(2026)
  lapply(item_groups, parallel_analysis, n_iter = 500)
})
```

In a notebook this does more than save time:

- **Restart and run all** takes seconds, so do it often: it is the only way
  to know the notebook still runs from top to bottom.
- **Cells run out of order** are caught. The cache key includes the values
  of the variables the code uses and the code of the functions it calls, so
  if an earlier cell changed `item_groups` or `parallel_analysis()`, the step
  reruns instead of silently showing an old result. A message names what
  changed.
- **Printed output comes back.** Output, messages and warnings are saved and
  shown again, so a loaded cell looks like a fresh run (output first, then
  messages and warnings).
- **The results are reproducible.** Set the seed inside the braces; the
  random number state after the step is saved and restored, so later cells
  get the same numbers whether the step ran or was loaded.
- **Each result records its setup.** `cached_info("name")` shows when a
  saved value was computed and with which R, platform and package versions,
  without rerunning it: useful when a number differs from an earlier run.

Rules:

- One `cached.dir` per notebook (`cache/<notebook>`), and a unique `name`
  per step within it.
- Plots are not cached: cache the numbers, draw the plot in the next cell.
  Changing a plot then never reruns the analysis.
- Column names used without quotes (`subset(d, age > 30)`) count as
  variables when a variable of that name exists. Leave them out with
  `skip = "age"`.
- An input the code does not show, such as a file: pass it as
  `extra = tools::md5sum("data/data.sav")`.
- `rerun = TRUE` forces one step; deleting `cache/<notebook>/` forces all.
- The core count (`mc.cores`) is part of the key: on a machine with fewer
  cores the steps rerun and give slightly different numbers.

### Keep code out of the cells

A cell holds calls and a short comment on why; functions go in `R/`. A
function defined in a cell cannot be reused by the next notebook, is not
linted with the rest, and is easy to leave in a stale version when cells run
out of order. Move a cell's code to `R/helpers.R` as soon as a second cell
or notebook needs it.

### Plots

See "Notebook style" in [plotting.md](plotting.md): `set_theme_dmk(geoms =
TRUE)`, the layers from `standalone-dmk-plot-layers.R`, and `wrap_panels()` for
panels side by side. Change the size for one plot by setting
`options(repr.plot.width = , repr.plot.height = )` at the top of its cell.

### Lint the notebooks

lintr reads `.R` files, not notebooks. `tools/lint.R` lints both, with the
rules in `.lintr`, and reports notebook lints per code cell. Run it with
`Rscript tools/lint.R` from the project folder.

```r
library(lintr)
rules <- eval(parse(text = read.dcf(".lintr")[, "linters"]))

n <- 0
for (folder in c("R", "tools")) {
  lints <- lint_dir(folder)
  print(lints)
  n <- n + length(lints)
}

for (nb in list.files(pattern = "\\.ipynb$")) {
  cells <- jsonlite::read_json(nb)$cells
  cells <- Filter(function(c) c$cell_type == "code", cells)
  for (i in seq_along(cells)) {
    code <- paste(unlist(cells[[i]]$source), collapse = "")
    if (!nzchar(trimws(code))) next
    for (x in lint(text = paste0(code, "\n"), linters = rules)) {
      cat(sprintf("%s, code cell %d, line %d: %s [%s]\n",
                  nb, i, x$line_number, x$message, x$linter))
      n <- n + 1
    }
  }
}
if (n > 0) quit(status = 1) else cat("No lints.\n")
```

with a `.lintr` that leaves out the virtual environment:

```
linters: linters_with_defaults(
    object_usage_linter = NULL
  )
exclusions: list(".venv")
encoding: "UTF-8"
```

### Run a notebook without opening it

```sh
jupyter nbconvert --to notebook --execute --inplace 02_efa.ipynb
```

runs every cell from the top, in order, and saves the outputs: the check that
the notebook works as a whole.

### Outputs and participant data

Outputs are the results, so keep them in the notebooks while the repository
is local or private. What matters is what they show:

- Outputs show only summaries: model results, aggregates, plots of summaries.
  Never raw rows: no `head(data)`, no table of individual answers. Remove a
  `head()` added while debugging before committing.
- Before a notebook goes anywhere public (a public repository, a
  supplement), check every output, or publish a cleared copy plus an HTML
  of the checked results:

  ```sh
  jupyter nbconvert --clear-output --to notebook --output 02_efa_clear.ipynb 02_efa.ipynb
  jupyter nbconvert --to html 02_efa.ipynb
  ```

- For a repository that is public from the start, strip outputs on every
  commit with `pip install nbstripout` and `nbstripout --install` (a git
  filter: the notebooks on disk keep their outputs, the commits do not).

## Not this

- Long functions defined in cells: they go in `R/` (see above).
- `setwd()` in a notebook: Jupyter starts in the notebook's folder, so paths
  relative to the project folder work as long as the notebooks sit at its top.
- Saving and loading `.rds` files by hand (`if (file.exists(...)) readRDS(...)
  else ...`): the file is never updated when the code or data change.
  `cached()` checks that.
- `xfun::cache_rds()` and `memoise`: they key on the code (or the arguments)
  only, not on the functions the code calls, so a changed helper in `R/`
  leaves an old result in place.
- Editing an `import-standalone-*.R` copy: the next update overwrites it. Fix
  it in dmk and update the copy.
- Jupyter installed in the system Python or with Homebrew: its version is
  then not recorded with the project. Use the venv.
- Committing outputs that contain participant data (see above).
