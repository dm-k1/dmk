# Parallel running

### Run iterations in parallel over mc.cores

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
failed <- vapply(results, inherits, NA, "error")
if (any(failed)) stop(results[[which(failed)[1]]]) # or drop them with a warning
results <- do.call(rbind, results)
```

Runs `one_run(i)` `n_iter` times over the cores in `getOption("mc.cores")`, stops on the first failed run, and stacks the results. Source: dmk's permute_groups() and parallel_analysis()

### Split a fixed amount of work over the cores

```r
cores <- getOption("mc.cores", 1L)
shares <- tabulate(rep_len(seq_len(cores), n_total), cores)
runs <- parallel::mclapply(shares[shares > 0], function(n) one_batch(n), mc.cores = cores)
```

For functions that run their own loop (such as `NetworkComparisonTest::NCT(it = n)`): each core runs one batch, and the batches add up to `n_total`. Pool the batches afterwards. Source: own NCT wrapper
