# How-tos

Short guides for work in R: what to install, how to set it up, the code to copy, and what not to use.
Some pages use scripts or files of dmk. For those, clone the repo and put its folder in place of
`path/to/dmk`:

```sh
git clone https://github.com/dm-k1/dmk
```

## Files

| File | Covers |
|---|---|
| [setup.md](setup.md) | Setting up R on a new computer: base tools, packages by area, CmdStan, packages that are not on CRAN |
| [code.md](code.md) | Writing functions, in a package or a script: using it yourself first, names, arguments, names from the user, what you save, what to return, when to split, near-copies, errors with `cli_abort()` or `stop()` |
| [packages.md](packages.md) | Making an R package: checklist of best practices, setup, badges, citation, AI statement, pkgdown, release |
| [versioning.md](versioning.md) | Version numbers of a package: which one comes next, development versions, releasing, deprecating |
| [parallel.md](parallel.md) | Running R code over several cores, reproducibly |
| [simulation.md](simulation.md) | Simulation studies: seeds, Monte Carlo error, how many datasets, running one dataset again |
| [power.md](power.md) | Power analysis: analytic, simulated, mediation, finding n |
| [stan.md](stan.md) | Stan and brms: fitting a model once, judging a fit, Bayes factors, thousands of fits without compiling again, cores, seeds, own priors, odd failures; which Bayesian package for what: BridgeStan, BayesFactor, SBC |
| [plotting.md](plotting.md) | ggplot2 setup, theme, colours, saving figures, paper figures, panels, notebook style and plot layers |
| [jupyter.md](jupyter.md) | Analyses as Jupyter notebooks with R: setup, first cells, `cached::cached()`, linting notebooks, outputs and participant data |
| [python.md](python.md) | Python environments with uv: one `.venv` per project, VS Code and Data Wrangler, after moving a project |
| [quarto.md](quarto.md) | APA papers with Quarto and apaquarto; `dmk::use_apa_paper()` |
| [tables.md](tables.md) | APA tables (apa7, flextable) and numbers in text |
| [ci.md](ci.md) | GitHub Actions in any repo: when a repo needs CI, only the checks a change needs, why a check ran, trying new rules, no repeat on `main`, the `ci-ok` job, protecting `main`, merging by itself, waiting for the result without polling, a job that hangs |
| [try-branches.md](try-branches.md) | Getting work on `main` without a pull request: CI on a branch `try/<name>`, tidy commits, ending with a merge, `branch-to-main.sh`, what stays visible |
| [ci-packages.md](ci-packages.md) | The checks of an R package: not testing a changed comment, Windows, Mac and other versions of R, R-devel, weekly runs with new versions, coverage, R-universe, a website build that fails |
| [ci-studies.md](ci-studies.md) | The checks of a simulation study or a paper: a small run from start to end, a known answer, the versions of the real run, missing citations, slow models and private data |
| [containers.md](containers.md) | Container images for a cluster or the cloud: when to use one, what goes in, which image made a result, cleaning up, archiving |
| [`ci-files/`](ci-files) | The files to copy for that: a package, a study, a paper, an image |
| [mise.md](mise.md) | Seeing before a push which checks GitHub will run, and why; the list of checks in `mise.toml`; running a check by name |
| [testing.md](testing.md) | Testing packages, scripts and simulations: what to test in a package and how, errors and snapshots, functions that do not exist, trying a script before a long run, small numbers in tests, tests that fail only on R-devel, slow tests only when a change can affect them, testing the tests with planted mistakes, a smoke test, testing only the parts of a pipeline that changed |
| [restructuring.md](restructuring.md) | Restructuring a project that got big: when, the same results before and after, which file uses which, where code belongs, what not to save |
| [git.md](git.md) | Git workflow (branches, pull requests, identity), updating local folders, private notes and a plan with their own history, and commands |
| [project-layout.md](project-layout.md) | One repo or several: what to use when, why submodules are for fixed code and not for grouping projects, turning a submodule into a normal repo without losing work |
| [shell.md](shell.md) | Shell commands, checking shell scripts with ShellCheck |
| [r-oneliners.md](r-oneliners.md) | Small R one-liners |

Unsorted code and notes go in [`../snippets/`](../snippets/) first (its README says when
something moves up); this
folder only holds sorted guides.

## Layout of a topic file

Anyone can read these pages, so write them for any reader: a general standard, also from what others do. No
personal notes, and no report of how one set of projects is now. Examples are made up or general.

Each topic file has up to four parts:

1. **Install**: the exact line to install what is needed.
2. **Set up**: options and once-per-project steps.
3. **Use**: the code to copy, or the dmk function that does it.
4. **Not this**: what to avoid, and what an existing package already does
   better than writing it myself.

A long page starts with a table, **Find what you need**: "I want to ..." with a
link to the section. A section that needs explaining says, in this order: the
problem, how it works, the code, and what to watch out for. Its heading has the
words you would search for. A page over about 500 lines is a sign to split it.

Single snippets use this format:

    ### Short title

    ```r
    code here
    ```

    One line on what it does. Source: <link>

## Promotion rule

When a snippet has been copied into 3 projects, it becomes a function in the
package. Before that, check the "Not this" part: if a maintained package
already does it, point to that package instead.
