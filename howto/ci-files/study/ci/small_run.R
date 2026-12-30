# The whole study, small, with real fits. Does everything work together, and do
# the same seeds give the same numbers?
#
# run_study() stands for the function that runs the study and returns one row
# per dataset and method. Change the call and the names of the columns to those
# of the study.
source("R/study.R")
folder <- "cache/small-run"
dir.create(folder, recursive = TRUE, showWarnings = FALSE)

# Every method and every kind of data, 3 datasets each
results <- run_study(n_datasets = 3)
write.csv(results, file.path(folder, "results.csv"), row.names = FALSE)

# 1. Nothing is missing, and no fit failed without a message
stopifnot(
  "a dataset is missing" = all(table(results$scenario, results$method) == 3),
  "a fit failed" = !anyNA(results$estimate)
)

#    Are failed datasets replaced by new ones? Then nothing is missing: check
#    that the number of failures is 0 instead.

# 2. The scenario with a known answer: with an easy, large dataset the estimate
#    must be close to the truth
known <- run_study(n_datasets = 1, scenarios = "known", n = 1e5)
stopifnot(
  "far from the known answer" = abs(known$estimate - known$truth) < 0.05
)

# 3. The same seeds give the same numbers
stopifnot(
  "other numbers the second time" = identical(
    results,
    run_study(n_datasets = 3)
  )
)
