# How-tos

Short notes on how I like to do things: what to install, how to set it up,
the code to copy, and what not to use. Read the matching file before starting
on one of these topics, so nothing has to be looked up or explained again.

## Files

| File | Covers |
|---|---|
| [setup.md](setup.md) | Setting up R on a new computer: base tools, packages by area, CmdStan, my own packages |
| [packages.md](packages.md) | Making an R package: checklist of best practices, setup, badges, citation, AI statement, pkgdown, release |
| [versioning.md](versioning.md) | Version numbers of a package: which one comes next, development versions, releasing, deprecating |
| [parallel.md](parallel.md) | Running R code over several cores, reproducibly |
| [simulation.md](simulation.md) | Simulation studies: seeds, Monte Carlo error, how many datasets, running one dataset again |
| [power.md](power.md) | Power analysis: analytic, simulated, mediation, finding n |
| [plotting.md](plotting.md) | ggplot2 setup, theme, colours, saving figures, paper figures, panels, notebook style and plot layers |
| [jupyter.md](jupyter.md) | Analyses as Jupyter notebooks with R: setup, first cells, `cached::cached()`, linting notebooks, outputs and participant data |
| [python.md](python.md) | Python environments with uv: one `.venv` per project, VS Code and Data Wrangler, after moving a project |
| [quarto.md](quarto.md) | APA papers with Quarto and apaquarto; `dmk::use_apa_paper()` |
| [tables.md](tables.md) | APA tables (apa7, flextable) and numbers in text |
| [ci.md](ci.md) | GitHub Actions: only the checks a change needs, the `ci-ok` job, protecting `main`, finding functions that do not exist in scripts, tests outside a package, a smoke test for simulations, testing only the parts of a pipeline that changed, waiting for the result without polling |
| [git.md](git.md) | Git workflow (branches, pull requests, identity) and commands |
| [shell.md](shell.md) | Shell commands, checking shell scripts with ShellCheck |
| [r-oneliners.md](r-oneliners.md) | Small R one-liners |

Unsorted code and notes go in [`../snippets/`](../snippets/) first; this
folder only holds sorted guides.

## Layout of a topic file

Each topic file has up to four parts:

1. **Install**: the exact line to install what is needed.
2. **Set up**: options and once-per-project steps.
3. **Use**: the code to copy, or the dmk function that does it.
4. **Not this**: what to avoid, and what an existing package already does
   better than writing it myself.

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
