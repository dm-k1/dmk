# How-tos

Short guides for work in R: what to install, how to set it up, the code to copy,
and what not to use. Some pages use scripts or files of dmk. For those, clone
the repo and put its folder in place of `path/to/dmk`:

```sh
git clone https://github.com/dm-k1/dmk
```

## Files

**Start**

- [setup.md](setup.md): R on a new computer, with packages by area
- [git.md](git.md): branches, private notes and a plan, Git commands
- [project-layout.md](project-layout.md): one repo or several
- [python.md](python.md): one Python environment per project, with uv
- [shell.md](shell.md): shell commands, and checking shell scripts

**Write code**

- [code.md](code.md): functions and errors, in a package or a script
- [packages.md](packages.md): an R package, from checklist to release
- [versioning.md](versioning.md): version numbers and releases
- [parallel.md](parallel.md): several cores, with the same results each time
- [restructuring.md](restructuring.md): a project that got too big
- [r-oneliners.md](r-oneliners.md): small R one-liners

**Analyse**

- [jupyter.md](jupyter.md): an analysis in notebooks with R
- [plotting.md](plotting.md): figures with ggplot2, also for a paper
- [stan.md](stan.md): Bayesian models with Stan and brms, Bayes factors

**Simulate**

- [simulation.md](simulation.md): seeds, precision, how many datasets
- [power.md](power.md): power analysis, and finding the sample size
- [containers.md](containers.md): images for a cluster or the cloud

**Test and CI**

- [testing.md](testing.md): the tests of a package, and testing the tests
- [testing-scripts.md](testing-scripts.md): testing scripts and simulations
- [ci.md](ci.md): checks on GitHub, for any repo. **Start here for CI**
- [ci-packages.md](ci-packages.md): the checks of an R package
- [ci-studies.md](ci-studies.md): the checks of a simulation study or a paper
- [checks-without-ci.md](checks-without-ci.md): checks before a push, for a
  private repo
- [try-branches.md](try-branches.md): work on `main` without a pull request
- [mise.md](mise.md): see before a push which checks will run
- [`ci-files/`](ci-files): the workflow files to copy

**Publish**

- [quarto.md](quarto.md): APA papers with Quarto
- [tables.md](tables.md): APA tables, and numbers in text

Unsorted code and notes go in [`../snippets/`](../snippets/) first (its README
says when something moves up); this folder only holds sorted guides.

## Layout of a topic file

Anyone can read these pages, so write them for any reader: a general standard,
also from what others do. No personal notes, and no report of how one set of
projects is now. Examples are made up or general.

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

Where a version matters, such as with Stan, plots or a program, the page says
under its title what the code was tried with:

    Tried in December 2026 with R 4.6.2 and ggplot2 4.0.5.

- Name only what the code on the page needs. A full `sessionInfo()` lists dozens
  of other packages.
- Name only what really ran. Was it only a part of the page? Say which part.
- **Change it only when the code no longer works** with a newer version: repair
  the page, and put the new month and versions in the line. An older version in
  the line is fine as long as the code works.
- What holds for one snippet stays next to that snippet.
- No line means that nobody wrote down what it was tried with.

This is for how-tos. An analysis needs all its versions, in `renv.lock`.

Lines are at most 80 wide, as in code. Exceptions are rows of tables, long web
addresses, code that is clearer on one line, and files made by a program.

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
