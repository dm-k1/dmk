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
| decide where a piece of code belongs | [Give every decision one owner](#give-every-decision-one-owner) |
| decide whether to save a number | [Save it or work it out again?](#save-it-or-work-it-out-again) |

## When

Not at the start: the first version shows where the parts are. It is time when

- the same question is asked in many places, such as "is this the special
  case?";
- a name fits everything, such as `utils` or `helpers`;
- you have to read three files to understand one;
- a small change breaks something far away.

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
- Work in small steps: names first, then one part at a time, with a commit and
  the tests after each.
- Leave times and file paths out of what you compare: those always differ.
- `identical()` is meant to be strict. If it is `FALSE`, `waldo::compare()`
  shows where.

### Which file uses which?

Draw every file as a box and every use as an arrow, also the ugly ones. This
lists the arrows:

```r
# Finds names only, so check what looks odd
file_uses <- function(folder = "R") {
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
  home <- stats::setNames(rep(names(made), lengths(made)), unlist(made))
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
