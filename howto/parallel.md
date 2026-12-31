# Parallel running

Tried in December 2026 with R 4.6.2 on a Mac: only
[the quick route](#quick-run-iterations-over-mccores) and
[a killed worker](#a-killed-worker-gives-no-error).

## Install

```r
pak::pak(c("future.apply", "mirai", "crew"))   # only for the routes below that need them
```

`parallel` ships with R.

## Set up

```r
# Once per session or in the notebook's setup chunk; never inside a helper.
options(mc.cores = parallel::detectCores() - 1)
RNGkind("L'Ecuyer-CMRG")
set.seed(1)
```

- Why L'Ecuyer-CMRG: the default generator (Mersenne-Twister) cannot be split
  into independent streams, so workers may draw overlapping numbers. L'Ecuyer
  can (`parallel::nextRNGStream()`). On its own it gives one stream per
  *worker*; for the same results on any core count, give each *task* its own
  stream (see Use).
- Forking (`mclapply`) does not work on Windows: fall back to 1 core there.
- One thread per worker for linear algebra too. Otherwise every worker uses all
  cores and the computer gets overloaded. Set it before the workers start, so
  they inherit it:

  ```r
  Sys.setenv(OPENBLAS_NUM_THREADS = "1", OMP_NUM_THREADS = "1", MKL_NUM_THREADS = "1")
  ```

- Count what a task uses itself: a Stan fit with four parallel chains keeps
  four cores busy, so use (cores - 1) / 4 workers. With many fits waiting, one
  core per fit is often better: [stan.md](stan.md#cores-per-chain-or-per-fit).
- Inside a worker, set `options(mc.cores = 1L)`, or functions that fork
  themselves (such as `psych::polychoric`) start cores x cores processes.

## Use

Pick the route by what must stay reproducible:

| Need | Route |
|---|---|
| Quick, results may depend on core count | `mclapply` over `mc.cores` (first snippet) |
| Same results whatever the core count | one RNG stream per task (next snippet), or `future.apply` / `mirai` |
| The same, and only the start of a task is random | [draw first, then run in parallel](#draw-first-then-run-in-parallel) |
| Hours or days of work, where a worker may stop | `crew`, saving every batch (below) |
| Work across machines or a cluster | `mirai` daemons, or crew.remote for SSH hosts |

### Same results on any number of cores (base R)

```r
RNGkind("L'Ecuyer-CMRG")
set.seed(seed)
streams <- vector("list", n_tasks)
streams[[1]] <- .Random.seed
for (i in seq_len(n_tasks)[-1]) {
  streams[[i]] <- parallel::nextRNGStream(streams[[i - 1]])
}
results <- parallel::mclapply(
  seq_len(n_tasks),
  function(i) {
    assign(".Random.seed", streams[[i]], envir = globalenv())
    one_run(i)
  },
  mc.cores = cores
)
```

Each task gets its own stream, so task 7 draws the same numbers on 1 core and
on 16. `mclapply(mc.set.seed = TRUE)` gives one stream per *worker*, not per
task, so its results change with the core count.

### Draw first, then run in parallel

When only the start of a task is random, such as the shuffled labels of a
permutation, draw that for all tasks before the workers start:

```r
set.seed(1)
shuffles <- lapply(seq_len(n_perm), function(i) sample(labels))
results <- parallel::mclapply(shuffles, one_run, mc.cores = cores)
```

The numbers are then those of an ordinary loop, on any number of cores and with
any generator. It needs memory for all draws at once. `permute_groups()` and
`parallel_analysis()` in dmk work like this.

### Same results with future.apply

```r
future::plan(future::multisession, workers = cores)
results <- future.apply::future_lapply(seq_len(n_tasks), one_run, future.seed = seed)
future::plan(future::sequential)
```

Works on Windows too (separate sessions instead of forks).

### Same results with mirai

```r
mirai::daemons(cores, seed = seed)
results <- mirai::mirai_map(seq_len(n_tasks), one_run)[]
mirai::daemons(0)
```

`daemons(seed =)` gives reproducible per-task streams.

### Workers use the installed package, not `load_all()`

**Problem.** `devtools::load_all()` loads the new code in your own session only.
Workers are separate R processes and load the package that is installed. So they
can run old code, without a message, and a test can pass on code that you have
already replaced. This happened with `parallel`, `callr` and `future`.

**Solution.** While working on a package that uses workers, install it in a
temporary library and give that to the workers before they start:

```r
new_library <- tempfile("library-")
dir.create(new_library)
install.packages(".", lib = new_library, repos = NULL, type = "source")
Sys.setenv(R_LIBS = new_library)
.libPaths(c(new_library, .libPaths()))
```

Restart R and do this again after every change. CI does not have this problem,
because it installs the package before the tests.

### Long runs with crew

```r
controller <- crew::crew_controller_local(workers = 3, crashes_max = 100)
controller$start()
for (i in seq_len(n_batches)) {
  controller$push(one_batch(i), data = list(i = i, one_batch = one_batch), name = paste(i))
}
for (done in seq_len(n_batches)) {
  while (is.null(batch <- controller$pop())) {
    controller$wait(mode = "one", seconds_timeout = 60)
  }
  if (batch$status != "success") stop("Batch ", batch$name, ": ", batch$error)
  saveRDS(batch$result[[1]], paste0("batch_", batch$name, ".rds"))
}
controller$terminate()
```

Each worker is a separate R process that is started again when it stops. Batches
come back in any order, so give each its own seed
([simulation.md](simulation.md)). Saving every batch lets a run that stopped go
on where it was: skip the numbers that have a file. For a simulation study,
[SimScheduler](https://github.com/dm-k1/SimScheduler) does all of this, and also
runs lost batches again.

### Quick: run iterations over mc.cores

```r
# Set once per session, e.g. in the notebook's setup chunk:
# options(mc.cores = parallel::detectCores() - 1)
# RNGkind("L'Ecuyer-CMRG"); set.seed(1)   # reproducible in parallel

# mclapply cannot fork on Windows
cores <- if (.Platform$OS.type == "windows") 1L else getOption("mc.cores", 1L)
results <- parallel::mclapply(
  seq_len(n_iter),
  function(i) {
    # One core per worker: functions such as psych::polychoric would
    # otherwise fork again (cores x cores processes)
    old <- options(mc.cores = 1L)
    on.exit(options(old))
    tryCatch(one_run(i), error = function(e) e)
  },
  mc.cores = cores
)
failed <- which(vapply(results, inherits, NA, "error"))
if (length(failed) > 0) stop(results[[failed[1]]]) # or drop them with a warning
lost <- vapply(results, is.null, NA) # the worker was killed
if (any(lost)) stop(sum(lost), " of ", n_iter, " results are missing")
results <- do.call(rbind, results)
```

Runs `one_run(i)` `n_iter` times over the cores in `getOption("mc.cores")`,
stops on the first failed run or when a result is missing, and stacks the
results.

### A killed worker gives no error

**Problem.** The system can stop a worker, mostly because the memory is full.
`mclapply()` then gives `NULL` for its results, with at most a warning.
`tryCatch()` in the worker does not see it, and `do.call(rbind, results)` leaves
`NULL` out: the table has fewer rows, and nothing says so.

**Solution.** After every `mclapply()`, before the results are combined:

```r
lost <- vapply(results, is.null, NA)
if (any(lost)) stop(sum(lost), " results are missing: was a worker killed?")
```

This holds for every snippet on this page with `mclapply()`. A function that can
give `NULL` itself needs another value for that, such as an empty data frame.
To try it, let one task stop its own worker:
`tools::pskill(Sys.getpid(), tools::SIGKILL)`.

### Split a fixed amount of work over the cores

```r
cores <- getOption("mc.cores", 1L)
shares <- tabulate(rep_len(seq_len(cores), n_total), cores)
runs <- parallel::mclapply(shares[shares > 0], function(n) one_batch(n), mc.cores = cores)
```

For functions that run their own loop (such as
`NetworkComparisonTest::NCT(it = n)`): each core runs one batch, and the batches
add up to `n_total`. Pool the batches afterwards. Source: own NCT wrapper

## Not this

- `purrr::in_parallel()` (purrr >= 1.1): its seed handling is not documented;
  test that results repeat before relying on it.
- `mclapply` with Stan models on a Mac: R can crash (segfault). Use separate
  processes: `crew`, `mirai` or `future::multisession`.
- `foreach` + `doParallel`: older and wordier than future.apply or mirai.
- `set.seed()` inside each task with `i` as the seed: streams can overlap; use
  per-task L'Ecuyer streams instead.
- Remote or cluster runs: `crew.cluster` and mirai's `ssh_config()` already
  cover much of what crew.remote does; check them first.
