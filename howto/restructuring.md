# Restructuring a project that got big

A small script is a list of steps. A bigger project needs parts that you can
trust without looking inside. This is how to go from the first to the second
without changing the results.

The idea: stop asking "what happens next?" and ask **"who is responsible for
this?"** It is known as *separation of concerns*: divide a program by the
decisions that each part keeps to itself, not by its steps.

## Find what you need

| I want to | Section |
|---|---|
| know if it is time to restructure | [When](#when) |
| be sure that the results stay the same | [Same results before and after](#same-results-before-and-after) |
| see which file uses which | [Which file uses which?](#which-file-uses-which) |
| list the internal functions and check their names | [Which functions does each file have?](#which-functions-does-each-file-have) |
| tidy the names of functions and files | [Rename once](#rename-once) |
| decide where a piece of code belongs | [Give every decision one owner](#give-every-decision-one-owner) |
| decide whether to save a number | [Save it or work it out again?](#save-it-or-work-it-out-again) |

## When

Not at the start: the first version shows where the parts are. It is time when

- the same question is asked in many places, such as "is this the special
  case?";
- a name fits everything, such as `utils` or `helpers`;
- you have to read three files to understand one;
- a small change breaks something far away;
- you cannot guess which file a function is in, or who uses it. Then maybe only
  the names and files need tidying: see [Rename once](#rename-once).

A script of a few hundred lines that you can still read from top to bottom needs
none of this.

## Use

### Same results before and after

**Problem.** Moving code around can change a result without an error.

**How it works.** Run a few small cases with the old code and save the results.
Run the same cases with the new code, and compare them exactly:

```r
# on main: a few small cases, each with a fixed seed
saveRDS(run_cases(), "~/before.rds")

# on the branch
identical(readRDS("~/before.rds"), run_cases())
```

`run_cases()` is your own function: it returns a list with the results of the
cases.

**Watch out:**

- **Change the structure or the behaviour, never both in one commit.** Otherwise
  you cannot see why a result changed.
- Work in small steps: one part at a time, with a commit and the tests after
  each. Names come last, when the parts are settled: see
  [Rename once](#rename-once).
- Leave times and file paths out of what you compare: those always differ.
- `identical()` is meant to be strict. If it is `FALSE`, `waldo::compare()`
  shows where.

### Which file uses which?

Draw every file as a box and every use as an arrow, also the ugly ones. This
lists the arrows:

```r
# Finds names only, so check what looks odd
functions_made <- function(folder = "R") {
  files <- list.files(folder, "[.]R$", full.names = TRUE)
  names(files) <- sub("[.]R$", "", basename(files))
  is_function <- function(x) {
    is.call(x) &&
      as.character(x[[1]])[1] %in% c("<-", "=") &&
      is.call(x[[3]]) &&
      identical(x[[3]][[1]], quote(`function`))
  }
  made <- lapply(files, function(file) {
    vapply(
      Filter(is_function, as.list(parse(file))),
      function(x) as.character(x[[2]])[1],
      ""
    )
  })
  stats::setNames(rep(names(made), lengths(made)), unlist(made))
}

file_uses <- function(folder = "R") {
  files <- list.files(folder, "[.]R$", full.names = TRUE)
  names(files) <- sub("[.]R$", "", basename(files))
  home <- functions_made(folder)
  uses <- lapply(names(files), function(file) {
    tokens <- utils::getParseData(parse(files[[file]], keep.source = TRUE))
    kinds <- c("SYMBOL_FUNCTION_CALL", "SYMBOL")
    called <- unique(tokens$text[tokens$token %in% kinds])
    called <- called[called %in% names(home) & home[called] != file]
    data.frame(
      file = rep(file, length(called)),
      uses = unname(home[called]),
      fun = called
    )
  })
  do.call(rbind, uses)
}
file_uses()
```

### Which functions does each file have?

**Problem.** In a package with many functions, a list made by hand is soon old.

**How it works.** This lists every internal function with its file and the other
files that use it. It also shows which names do not follow the rule in
[packages.md](packages.md#names-of-internal-functions): the family word if
another file uses the function, and no family word if not. Run it in the main
folder of the package, after the code above:

```r
internal_functions <- function(folder = "R") {
  known <- parseNamespaceFile(".", dirname(folder))
  methods <- paste(known$S3methods[, 1], known$S3methods[, 2], sep = ".")
  home <- functions_made(folder)
  home <- home[!names(home) %in% c(known$exports, methods)]
  home <- home[!startsWith(home, "standalone-")]
  uses <- file_uses(folder)
  used_by <- vapply(
    names(home),
    function(fun) toString(uses$file[uses$fun == fun]),
    ""
  )
  first_word <- function(x) sub("[_.-].*", "", x)
  has_family <- first_word(names(home)) == first_word(home)
  shared <- used_by != ""
  problem <- rep("", length(home))
  problem[shared & !has_family] <- "needs the family word"
  problem[!shared & has_family] <- "family word not needed"
  data.frame(
    fun = names(home),
    file = unname(home),
    used_by = unname(used_by),
    problem = problem
  )
}
internal_functions()
```

For a small made-up package it gives:

```text
          fun       file       used_by                problem
1 batch_split batch_make    study_plan
2  batch_size batch_make               family word not needed
3    save_all batch_save    worker_run  needs the family word
4     check_n study_plan
5   tool_read tool_files study_results
6  tool_write tool_files    batch_save
7  worker_run worker_run    study_plan
```

**Watch out:**

- It only finds names. A variable with the same name as a function counts as a
  use, and a name in quotes, as in `do.call("batch_split", ...)`, does not.
- It reads the exported functions from `NAMESPACE`, so run
  `devtools::document()` first. It leaves out `standalone-` files.

### Rename once

**Problem.** Renaming touches many files, and every round makes the history
harder to read. So do it once, when the code is settled. New functions get the
right name from the start.

**How it works.** The rules for names and files are in
[packages.md](packages.md#order-the-files). Then:

1. Make a table of old and new names first, for functions and files. Look at it
   as a whole: are there doubles, and can you guess what each one does?

   | Old | New | File |
   |---|---|---|
   | `save_all()` | `batch_save()` | `batch_save.R` |
   | `batch_size()` | `group_numbers()` | `batch_make.R` |

2. Rename the functions, also in the tests. Rename files with `git mv`, their
   tests too, and run `devtools::document()`: the help pages name their source
   file.
3. Put only renames in the commit, so that it is easy to check.
4. Check that the [results are the same](#same-results-before-and-after), and
   run the list of functions again.

**Watch out:**

- Search for the old names as text too: in quotes, comments, how-tos and saved
  settings. Nothing warns about those.
- An exported function is used by others: see
  [versioning.md](versioning.md#remove-or-rename-something).

### Give every decision one owner

Look for the arrow that feels weird. Do not ask where it should go, but **whose
decision is this?** Then describe each part with three questions:

1. Which one question does it answer? No answer in one sentence: probably two
   parts.
2. What does it get, and what does it give back?
3. What does it not need to know? This is the most useful one: what a part does
   not know, you can change without breaking it.

Name the files after what they are responsible for, so that the list of files
shows how the project is divided. At the end, write down the five to ten things
that must always be true, and which part takes care of each.

### Save it or work it out again?

A number that follows from other saved data can start to disagree with it, and
nobody notices. So work it out again, in one place.

Example: a simulation saves in a separate file how many datasets count. When
that file is missing or old, the results are read with too few datasets, and
nothing says so.

Save it only when working it out takes too long. Then make sure that a missing
or old copy gives an error.

## Not this

- Dividing the code before there is a first version: you guess the parts, and
  guess wrong.
- A part for every small thing: one that only passes something on makes the code
  harder to follow.
- A file `utils.R` that keeps growing: those functions have no owner yet.
- A drawing that hides the ugly arrows: it hides the problem too.
- For an analysis with steps that depend on each other, a home-made scheduler:
  look at [targets](https://docs.ropensci.org/targets/) first.

Source: Parnas, D. L. (1972). On the criteria to be used in decomposing systems
into modules. *Communications of the ACM, 15*(12), 1053-1058.
<https://doi.org/10.1145/361598.361623>
