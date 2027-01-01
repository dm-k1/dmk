# Writing functions

How to write R functions that are easy to use, read and test, in a package, a
study or a script. It follows the tidyverse
[style guide](https://style.tidyverse.org) and
[design guide](https://design.tidyverse.org), but only in the way of writing:
base R is fine, and a small package does not need the tidyverse as a dependency.

## Find what you need

| I want to | Section |
|---|---|
| know where to begin | [First use it yourself](#first-use-it-yourself) |
| change code that comes from a package | [Code from another package](#code-from-another-package) |
| choose a name | [Names](#names) |
| choose the arguments and their order | [Arguments](#arguments) |
| work with names that the user chose | [Names from the user](#names-from-the-user) |
| save something that is used again later | [What you save](#what-you-save) |
| know what a function should give back | [What it returns](#what-it-returns) |
| decide whether to split a function | [One function, one question](#one-function-one-question) |
| know when a function may change something | [Changing things in place](#changing-things-in-place) |
| write it yourself or use a package | [Own code or a package](#own-code-or-a-package) |
| write an error | [Errors](#errors-cli_abort-or-stop) |
| divide a whole project | [restructuring.md](restructuring.md) |
| test all this | [testing.md](testing.md#write-the-tests-of-a-package) |

## Use

### First use it yourself

Tidy functions can still be hard to use, or silently wrong. So before you split
or rename anything, use the code as somebody who does not know the inside: from
an empty folder, with only the README and the help pages.

1. **Can you follow the steps?** The names of the functions, read in order, tell
   what you do: read, check, run, summarise.
2. **What does it accept without a word?** Give it what is wrong but looks
   right, and see what does *not* stop: a group too many, a column with the same
   name, a model it was not made for.
3. **What happens a week later?** Change a function or a data file, stop a run
   halfway, start a new session. Do you get the old answer without being told?
4. **Are the examples right in meaning?** An example that runs can still show a
   bad idea, such as leaving out a check exactly where it matters. Readers copy
   it.

Tests rarely find these mistakes, because they only try what the author thought
of.

### Code from another package

This goes before all the rules below. Code adapted from another package keeps
the style of that package: its names, order and layout. Mark every change, and
say at the top which package and version it comes from:

```r
# From ggplot2 4.0.0, geom_violin()
# new: the argument `side`
```

Then it can be put next to a newer version, to see what they changed and what
you changed. Check the licence too: it goes with the code.

If you take only a part and write it again, the two cannot be compared line by
line any more. That code follows your own style. Say at the top what is
different, keep the names in the result, and let a test compare the two.

### Readable over clever

- One step per line, one argument per line in a long call.
- Named steps in between instead of calls inside calls.
- A comment says why, not what. The names already say what.
- `return()` only to stop early.
- A formatter such as [Air](https://posit-dev.github.io/air/) does the layout.

### Names

- snake_case. A verb for what does something: `read_plan()`, `save_figure()`. A
  noun for what makes a thing that you pass on, such as `ggplot2::expansion()`.
- A family shares its start: `str_detect()`, `str_replace()`. That goes before
  the verb, because you find the family by typing the start.
- In a package, the first word of an internal function can also show its file:
  see [Names of internal functions](packages.md#names-of-internal-functions).
- Say exactly what it is: `log_p_total`, not `s`. `helpers`, `process()` and
  `data2` say nothing.
- One word for one thing. If `study` is a file in one function, it is not a name
  in another.

### Arguments

- The data first, then what is required, then what is optional. Only an optional
  argument has a default.
- A function that follows one of another package keeps its order and words. For
  a function around `lm()` that is `formula, data`.
- The same argument has the same name, meaning and default in every function,
  such as `cores` and `seed`.
- A setting is an argument that you can see, never a global variable that the
  function reads by itself. An option may be the default:
  `cores = getOption("mc.cores", 1L)`.
- A choice between a few words is a vector, the default first, checked with
  `rlang::arg_match()` or `match.arg()`: `type = c("mean", "median")`.
- For a limit, `0` means nothing and `NULL` means no limit. Never give `0`, `-1`
  or another number a special meaning. Test the limit at exactly 0.
- Check what would go wrong without an error, not everything. `set.seed(7.5)`
  silently uses 7, so check for a whole number.

### Names from the user

Names from the user (columns, variables, results) can meet names of the function
itself. One then replaces the other without an error. In this function a column
called `total` is lost:

```r
add_total <- function(data) {
  data$total <- rowSums(data)
  data
}
```

- **Stop at a name that is there twice**, and say which one. Do not choose one
  silently.
- **Or keep the two apart**, such as in two lists.
- **`x[["n"]]` instead of `x$n`** in a list with names from the user: `$` also
  accepts the start of a name, so `x$n` can give you `x$n_draws`.
- **Your own arguments after `...`** when `...` goes on to a function of the
  user. Before it, `n = 50` can end up in your argument `n_draws`.

### What you save

- **Say when it is no longer true.** Save with a result what it depends on, such
  as the code and the settings. When that has changed, tell the user, also in
  functions that only read. A file cannot warn by itself, so do it in what
  writes it and in what reads it.
- **What is saved is used by people too.** Before you change the format, or how
  a file is found, compare old and new on many kinds of values, and say in NEWS
  what no longer works. Old is the version that people have, not your last
  commit.
- **A CSV forgets the type:** the text "01" comes back as the number 1. Read it
  back after writing, and compare.
- **A formula, function or environment is different in each session**, so a hash
  of it is too.

### What it returns

- Always the same kind of thing, whatever the values are: not a vector for one
  row and a matrix for two. So `vapply()` instead of `sapply()`, and
  `drop = FALSE`.
- Something unknown stays unknown: missing in, missing out. If missing values
  are left out, the help page says so.
- Several results: a data frame when they have the same length, otherwise a list
  with names.
- A function that you call for what it does, such as saving, returns its input
  or the path with `invisible()`.

### One function, one question

A function answers one question. Look again when

- you need "and" to say what it does;
- a test needs a lot of set-up to reach one part of it;
- it has comments as headings: each heading is often the name of a function;
- it is over about 50 lines. That is a reason to look, not a rule.

Then take out **the part that calculates**, so it has values in and a value out:
no files, no messages. What reads, saves and tells stays in the function around
it.

**Example.** This function reads, decides and saves, so the rule for leaving
people out can only be tested with files:

```r
clean_file <- function(path) {
  data <- read.csv(path)
  keep <- !is.na(data$score) & data$seconds > 60
  write.csv(data[keep, ], "clean.csv", row.names = FALSE)
}
```

With the decision in a function of its own, a test needs only a small data
frame:

```r
is_valid_answer <- function(data) {
  !is.na(data$score) & data$seconds > 60
}
```

- Leave a function alone when it is long but simple, such as a list of checks. A
  helper that only passes something on makes the code harder to follow.
- Two functions that are almost the same: turn the difference into an argument.
  Not when they look alike by accident and change for different reasons.
- Go in small steps: first a commit that only moves code, then one split per
  commit, each compared with
  [results from before](restructuring.md#same-results-before-and-after).

### Changing things in place

A function normally leaves everything outside it as it was, and gives back
something new. Exceptions:

- **It is the task**, such as saving a file. The name says so.
- **For a moment**, such as an option or the seed. Put it back, also after an
  error: `withr::local_options()` or `on.exit()`.
- **An environment shared by several functions**, such as the state of a long
  run. Functions that find or decide something do not change it: they get values
  and return their answer.

`<<-` and `assign()` outside these are a sign that a function should return
something.

**Example.** A search simulates until it finds the smallest sample size with
enough power. One function only decides what comes next, so the search can be
tested with made-up powers, without simulating:

```r
repeat {
  step <- next_step(sizes, known, target) # decides: values in, a decision out
  if (step$done) break
  known <- rbind(known, simulate_power(step$n)) # does it
}
```

### Own code or a package

- Look first whether a maintained package does it. No numerical software of your
  own: samplers, integrals and distributions come from known packages.
- A few lines of your own are better than a heavy package for one small thing.
- **A function around another package checks what that package accepts without a
  word.** If your function sets something up for a normal outcome, and the
  package also takes a binary one, the user gets an answer to another question.
  Give it every kind of input that the package takes, and see what does not
  stop.
  - Also what goes on through `...`. A look at `names(list(...))` misses a short
    name, such as `meth = "spearman"` for `method` in `cor()`, and an argument
    without a name. `match.call()` on the function of the package finds both:

    ```r
    pearson <- function(x, y, ...) {
      call <- quote(cor(x, y, ...))
      passed <- match.call(cor, call, envir = environment())
      if ("method" %in% names(passed)) stop("Only Pearson.")
      cor(x, y, ...)
    }
    ```

  - Also what can be done with the result later. `update()` of the package skips
    your checks, and an argument that reads a saved result can give back one
    that was made with other settings.

### Errors: `cli_abort()` or `stop()`

Both stop with an error. This is the same check in both:

```r
cli::cli_abort("{.arg n} must be a whole number, not {.val {n}}.")
```

```r
stop("`n` must be a whole number, not ", n, ".", call. = FALSE)
```

| | `cli::cli_abort()` | `stop()` |
|---|---|---|
| Needs | cli, which itself needs only utils | nothing |
| Values in the text | `{n}`, with plurals and lists written out | pasted together by hand |
| Hints | extra lines: `c("...", i = "...")` | `\n` in the text |
| Shows which function failed | yes, and a helper can name the function that you called | not with `call. = FALSE` |

**How to choose:**

- **`cli_abort()`** in a package when users will see its errors, or when cli is
  already installed through another package. dplyr, ggplot2, testthat and
  targets use cli.
- **`stop()`** in scripts, and in a small package with few errors. brms, lme4,
  survival and data.table do without cli.
- **One of the two per repo.** Warnings and messages go along: `cli_warn()` and
  `cli_inform()`, or `warning()` and `message()`. Copied files stay as they are.
- **To switch a repo,** change all errors at once on a branch of its own, and
  nothing else. Not during a long run that uses the code.

**Say what is wrong and what to do.** "`n` must be a whole number, not 2.5." is
better than "invalid n".

**A hint goes inside `c()`.** Outside it, the hint is never shown, without a
warning:

```r
cli::cli_abort("Not two groups.", i = "Choose two with `levels`.")    # the hint is not shown
cli::cli_abort(c("Not two groups.", i = "Choose two with `levels`.")) # it is
```

**A helper names the function that you called.** Without `call`, the error seems
to come from `check_whole()`:

```r
check_whole <- function(x, arg, call = rlang::caller_env()) {
  if (!rlang::is_integerish(x, n = 1, finite = TRUE)) {
    cli::cli_abort("{.arg {arg}} must be a whole number, not {.val {x}}.", call = call)
  }
}
```

When the check is several functions deep, each one in between has to pass `call`
on.

**Text that is not yours goes in as a value.** `cli_abort(x)` runs what is
between { } in `x` as code. `cli_abort("{x}")` is safe, also in a list of lines:
`c("The model failed:", x = "{x}")`. A text of several lines becomes one line,
so split it first if that matters.

**To save the text of an error, or show it in another one,** read it in one
piece. Otherwise it is cut at the width of the console, and can have colour
codes. The same goes for a message with code that the reader should copy:

```r
withr::with_options(
  list(cli.condition_width = Inf, cli.num_colors = 1L),
  conditionMessage(error)
)
```

**A class** is only needed when code or a test must tell this error from others,
such as `class = "file_changed"`. Then `tryCatch(..., file_changed = )` catches
that one only.

How to test errors: [testing.md](testing.md#test-errors-class-or-snapshot).

## Not this

- `tryCatch()` around something that cannot fail, or that hides an error: errors
  must be loud.
- The name of a study, package or project in code that several projects share.
- `T` and `F`, `1:length(x)`, `x == NA`: lintr finds these.
- Changing the structure and the results in one commit: see
  [restructuring.md](restructuring.md#same-results-before-and-after).
