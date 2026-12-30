# Would the tests of a package notice a mistake? Plants one mistake at a time in
# a copy of the package and runs the tests there. Your own files stay as they
# are.
#
#   source("path/to/dmk/snippets/plant_mistakes.R")
#   plant_mistakes(list(
#     c("R/checks.R", "checks", "x < 1", "x <= 1"),
#     c("R/power.R", "power", "set.seed(seed)", "NULL")
#   ))
#
# Each mistake: the file, which tests to run (as `filter` in devtools::test()),
# the text to replace (the first place where it is found), and the new text.
# `failed` is 0 when no test noticed it. NA: the tests did not finish, which
# counts as noticed. It first runs the same tests without a mistake, which must
# pass.
#
# Runs on Mac and Linux. Needs devtools and testthat.

plant_mistakes <- function(mistakes, package = ".", cores = 4, seconds = 60) {
  package <- normalizePath(package)
  stopifnot(
    "Each mistake needs a file, a filter, the old and the new text" = all(
      lengths(mistakes) == 4
    )
  )
  for (mistake in mistakes) {
    code <- readLines(file.path(package, mistake[1]))
    if (!grepl(mistake[3], paste(code, collapse = "\n"), fixed = TRUE)) {
      stop("Not in ", mistake[1], ": ", mistake[3])
    }
  }

  run <- function(mistake) {
    run_with_mistake(mistake, package, seconds)
  }
  in_parallel <- function(x) {
    unlist(parallel::mclapply(
      x,
      run,
      mc.cores = cores,
      mc.preschedule = FALSE
    ))
  }
  filters <- unique(vapply(mistakes, function(mistake) mistake[2], ""))
  without <- in_parallel(lapply(filters, function(filter) c(NA, filter)))
  if (!all(without %in% 0)) {
    wrong <- filters[!without %in% 0]
    stop("Without a mistake these tests fail too: ", toString(wrong))
  }

  table <- as.data.frame(do.call(rbind, mistakes))
  names(table) <- c("file", "tests", "old", "new")
  table$failed <- in_parallel(mistakes)
  table
}

# The number of failed tests in a copy with this mistake, NA if they did not
# finish
run_with_mistake <- function(mistake, package, seconds) {
  copy <- file.path(tempfile("planted-"), basename(package))
  dir.create(copy, recursive = TRUE)
  on.exit(unlink(dirname(copy), recursive = TRUE))
  parts <- c("DESCRIPTION", "NAMESPACE", "R", "inst", "src", "data", "tests")
  parts <- file.path(package, parts)
  file.copy(parts[file.exists(parts)], copy, recursive = TRUE)

  if (!is.na(mistake[1])) {
    file <- file.path(copy, mistake[1])
    code <- paste(readLines(file), collapse = "\n")
    writeLines(sub(mistake[3], mistake[4], code, fixed = TRUE), file)
  }
  code <- sprintf(
    "r <- as.data.frame(devtools::test(%s, filter = %s, reporter = 'silent', stop_on_failure = FALSE)); cat('\nFAILED', sum(r$failed) + sum(r$error))",
    deparse(copy),
    deparse(mistake[2])
  )
  # CI: a snapshot that is not there yet fails, and is not made
  out <- suppressWarnings(system2(
    "Rscript",
    c("-e", shQuote(code)),
    stdout = TRUE,
    stderr = FALSE,
    env = "CI=true",
    timeout = seconds
  ))
  failed <- grep("^FAILED", out, value = TRUE)
  if (length(failed) == 0) NA else as.numeric(sub("FAILED ", "", failed))
}
