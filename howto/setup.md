# Setting up R on a new computer

What to install on a fresh machine. Topic-specific details live in the other
how-tos and are not repeated here: [packages.md](packages.md) (making a
package), [plotting.md](plotting.md), [parallel.md](parallel.md),
[simulation.md](simulation.md), [power.md](power.md), [quarto.md](quarto.md)
and [tables.md](tables.md).

## Find what you need

| I want to | Section |
|---|---|
| install R and the base tools | [Install](#install) |
| make packages | [Development](#development) |
| read and clean data | [Data](#data) |
| make figures | [Plots](#plots) |
| fit models | [Models](#models), [Bayesian](#bayesian) |
| analyse scales and questionnaires | [Psychometrics](#psychometrics) |
| use machine learning, or analyse text | [Machine learning](#machine-learning), [Text](#text) |
| analyse networks or literature | [Networks and bibliometrics](#networks-and-bibliometrics) |
| run simulations or use several cores | [Simulation and parallel](#simulation-and-parallel) |
| write papers and reports | [Reporting](#reporting) |
| work with other languages | [Interop](#interop) |
| install a package that is not on CRAN | [GitHub or R-universe](#packages-that-are-not-on-cran-from-github-or-from-r-universe) |

## Install

Base tools first:

- R, from <https://cran.r-project.org>.
- Quarto, from <https://quarto.org/docs/get-started/>. It ships its own Pandoc.
- pak, the package installer:

```r
install.packages("pak")
```

From here on, install with `pak::pkg_install()`, one block per area. Install
only the areas a machine needs.

## Set up

### Development

```r
pak::pkg_install(c(
  "usethis", "devtools", "testthat", "lintr", "pkgdown",
  "renv",         # project libraries
  "sessioninfo",
  "targets", "tarchetypes"   # pipelines
))
```

The rest of the package workflow (Air, roxygen2, spelling, CI) is in
[packages.md](packages.md).

### Data

```r
pak::pkg_install(c(
  "Matrix", "data.table", "dplyr", "tidyr", "tibble", "purrr", "forcats",
  "stringr", "readr",
  "skimr", "DataExplorer"   # quick summaries and exploration
))
```

### Plots

```r
pak::pkg_install(c(
  "ggplot2", "ggforce", "ggrepel", "ggdist", "ggridges", "GGally",
  "gganimate", "ggtext", "scales", "ggthemes", "patchwork", "cowplot",
  "ggpubr", "ggstats", "corrplot", "plotly"
))
```

Theme, colours and saving figures: [plotting.md](plotting.md).

### Models

```r
pak::pkg_install(c(
  "lme4", "MASS", "emmeans", "performance", "effectsize", "parameters",
  "broom", "broom.mixed",
  "lmtest", "sandwich",     # tests and robust covariance
  "extraDistr", "actuar",   # more distributions
  "marginaleffects", "fixest"
))
```

### Psychometrics

```r
pak::pkg_install(c(
  "lavaan", "psych", "psychonetrics", "mirt", "psychometric",
  "poLCA",     # latent class analysis
  "MBESS",     # effect sizes and confidence intervals
  "tidySEM"
))
```

### Bayesian

```r
pak::pkg_install(c(
  "brms", "rstanarm", "rstan", "bayestestR", "tidybayes", "bayesplot",
  "BayesFactor", "posterior", "loo"
))
```

cmdstanr is not on CRAN. Install it from the Stan r-universe, then install
CmdStan itself (needs a C++ toolchain, see
<https://mc-stan.org/cmdstanr/articles/cmdstanr.html>):

```r
options(repos = c(stan = "https://stan-dev.r-universe.dev", getOption("repos")))
pak::pkg_install("cmdstanr")
cmdstanr::check_cmdstan_toolchain(fix = TRUE)
cmdstanr::install_cmdstan(cores = 2)
```

Using them: [stan.md](stan.md).

### Machine learning

```r
pak::pkg_install(c(
  "tidymodels", "stacks", "themis", "textrecipes",
  "glmnet", "xgboost", "lightgbm", "gbm", "ranger", "randomForest", "h2o",
  "mclust", "cluster"   # clustering
))
```

### Text

```r
pak::pkg_install(c(
  "quanteda", "tidytext", "spacyr", "textclean", "textstem", "lexicon",
  "topicmodels", "stm", "wordcloud2", "embed"
))
```

`spacyr` also needs Python and spaCy: `spacyr::spacy_install()`.

### Networks and bibliometrics

```r
pak::pkg_install(c(
  "igraph", "tidygraph", "ggraph", "visNetwork",
  "bibliometrix", "bibliometrixData"
))
```

### Simulation and parallel

```r
pak::pkg_install(c(
  "simstudy", "fabricatr", "DeclareDesign",
  "future", "future.apply", "furrr", "mirai"
))
```

Seeds, streams and Monte Carlo error: [simulation.md](simulation.md),
[parallel.md](parallel.md), [power.md](power.md).

### Reporting

```r
pak::pkg_install(c(
  "rmarkdown", "bookdown", "quarto", "shiny", "shinydashboard",
  "tinytex"   # then tinytex::install_tinytex() if PDF output is needed
))
```

APA papers and tables: [quarto.md](quarto.md), [tables.md](tables.md).

### Interop

```r
pak::pkg_install(c(
  "reticulate",       # Python from R
  "languageserver",   # R support for editors that speak LSP
  "IRkernel", "IRdisplay"   # R in Jupyter (jupyter.md)
))
```

## Use

### Packages that are not on CRAN: from GitHub or from R-universe

| For | Install from | Why |
|---|---|---|
| developing, and CI | GitHub, the newest `main` | there right after a merge |
| a study or a paper | GitHub, one fixed commit in `renv.lock` | the same code next year |
| other people, a new computer | R-universe | already built, so no compiler is needed; an hour or so behind |

**The newest `main`.** Only safe when the repo merges nothing before its checks pass:

```r
pak::pak("dm-k1/cached")
```

A package that needs one of these asks for it with `Remotes`
([versioning.md](versioning.md#change-two-packages-when-one-needs-the-other)).

**One fixed commit.** `main` changes, so results made with "the newest" cannot be repeated.
renv writes the commit in `renv.lock`, and `renv::restore()` installs that one again:

```r
renv::install("dm-k1/cached")
renv::snapshot()
```

Update it on purpose, not halfway through a study.

**From R-universe:**

```r
install.packages("dmk", repos = c("https://dm-k1.r-universe.dev", getOption("repos")))
dmk::install_my_packages(universe = "https://<owner>.r-universe.dev") # everything in a universe
```

## Not this

- A long script that installs everything and describes each package: it repeats what the page of the
  package says, and goes out of date. Use the blocks above.
- Older packages, with what replaces them:
  - `styler`: Air formats the code ([packages.md](packages.md)).
  - `magrittr`: the native pipe `|>` does the same; dplyr and purrr load
    what they need.
  - `inspectdf`: archived on CRAN; use `skimr` or `DataExplorer`.
  - `userfriendlyscience`: archived on CRAN; use `psych`, `effectsize` and
    `MBESS` for the same analyses.
  - `caret`: in maintenance mode; `tidymodels` replaces it.
  - `doParallel` and `doFuture`: `foreach` is older and wordier; use
    `future.apply` or `mirai` ([parallel.md](parallel.md)).
  - `jupyterlab`: not an R package; install it with Python in a project
    venv when needed ([jupyter.md](jupyter.md)).
