skip_if_not_installed("callr")

# A project with `script.R`, and other files as list(name = lines)
project_with <- function(script, ..., env = parent.frame()) {
  folder <- withr::local_tempdir(.local_envir = env)
  files <- list(script.R = script, ...)
  for (name in names(files)) {
    dir.create(dirname(file.path(folder, name)), FALSE, TRUE)
    writeLines(files[[name]], file.path(folder, name))
  }
  folder
}
dry <- function(folder, ...) {
  suppressMessages(dry_run_script(
    file.path(folder, "script.R"),
    ...,
    project = folder
  ))
}

test_that("dry_run_script() replaces a function of the script, a file and a package", {
  folder <- project_with(
    c(
      "rm(list = ls())",
      "source('helpers.R')",
      "slow_here <- function() stop('the real one')",
      "x <- slow_here() + slow_there(1) + stats::sd(1:3)",
      "stopifnot(x == 111)"
    ),
    helpers.R = c(
      "slow_there <- function(x) stop('the real one')",
      "y <- slow_there(2)"
    )
  )
  replace <- list(slow_here = 1, slow_there = function(x) 10, sd = 100)
  expect_equal(dry(folder, replace), c(slow_here = 1, slow_there = 2, sd = 1))
})

test_that("dry_run_script() changes nothing in the project", {
  folder <- project_with("placeholder", data.csv = "x")
  dir.create(file.path(folder, "output"))
  writeLines(
    c(
      "writeLines('a', 'output/a.txt')",
      sprintf("writeLines('b', '%s/output/b.txt')", normalizePath(folder, "/")),
      "stopifnot(length(list.files('output')) == 2)",
      "unlink('data.csv')"
    ),
    file.path(folder, "script.R")
  )
  expect_no_error(dry(folder))
  expect_length(list.files(file.path(folder, "output")), 0)
  expect_true(file.exists(file.path(folder, "data.csv")))
})

test_that("dry_run_script() says where the script stops", {
  expect_error(
    dry(project_with(c("x <- 1", "", "log('a')"))),
    "script.R stops at line 3"
  )
  folder <- project_with("source('more.R')", more.R = c("x <- 1", "log('a')"))
  expect_error(dry(folder), "more.R stops at line 2")
  expect_error(dry(project_with("quit(status = 2)")), "status 2")
  expect_error(
    dry(project_with("Sys.sleep(30)"), seconds = 2),
    "still running after 2"
  )
  # a mistake that shows up only when the value is printed
  printed <- c(
    "print.bad <- function(x, ...) stop('cannot print')",
    "structure(1, class = 'bad')"
  )
  expect_error(dry(project_with(printed)), "cannot print")
})

test_that("dry_run_script() does not see the workspace", {
  assign("left_over", 1, envir = globalenv())
  withr::defer(rm("left_over", envir = globalenv()))
  expect_error(dry(project_with("left_over + 1")), "not found")
})

test_that("dry_run_script() stops well at quit()", {
  expect_no_error(dry(project_with(c("quit()", "stop('not reached')"))))
})

test_that("dry_run_script() leaves a variable alone that has the name of a tool", {
  script <- c("q <- 0.5", "f <- 2", "stopifnot(q == 0.5, f == 2)")
  expect_no_error(dry(project_with(script), list(f = 1)))
})

test_that("dry_run_script() warns about a column that is not there", {
  fit <- "fit <- slow_fit()"
  folder <- project_with(c(
    "slow_fit <- function() 1",
    fit,
    "x <- fit$estimate"
  ))
  expect_warning(
    dry(folder, list(slow_fit = data.frame(est = 1))),
    "line 3: no column `estimate`"
  )
  expect_no_warning(dry(folder, list(slow_fit = data.frame(estimate = 1))))
  # these are no mistakes
  fine <- c(
    "d <- data.frame(a = 1)",
    "if (is.null(d$b)) d$b <- 2",
    "l <- list(a = 1)",
    "l$b",
    "e <- new.env()",
    "e$x <- 1",
    "m <- lm(d$a ~ d$b)"
  )
  expect_no_warning(dry(project_with(fine)))
})

test_that("dry_run_script() tells which stand-ins were not used", {
  folder <- project_with("x <- 1")
  expect_message(
    dry_run_script(
      file.path(folder, "script.R"),
      list(typo = 1),
      project = folder
    ),
    "Never called"
  )
})

test_that("dry_run_script() names paths outside the project", {
  elsewhere <- normalizePath(withr::local_tempdir(), "/")
  folder <- project_with(sprintf("file.exists('%s/a.txt')", elsewhere))
  expect_message(
    dry_run_script(file.path(folder, "script.R"), project = folder),
    "outside the project"
  )
})

test_that("a folder that starts with the name of the project is outside it", {
  place <- normalizePath(withr::local_tempdir(), "/")
  project <- file.path(place, "proj")
  beside <- file.path(place, "proj_old")
  dir.create(project)
  dir.create(beside)
  text <- c(
    project,
    file.path(project, "a.csv"),
    beside,
    file.path(beside, "a.csv"),
    "/", # no path that a script writes to
    file.path(place, "no such folder", "a.csv"),
    "just text"
  )
  expect_equal(
    dry_run_outside(text, project),
    c(beside, file.path(beside, "a.csv"))
  )
})

test_that("dry_run_text() reads the files that a script sources", {
  folder <- project_with(
    c("source('more.R')", "x <- 'first'"),
    more.R = c("source('script.R')", "f <- function(x = 'second') x"),
    other.R = "'not used'"
  )
  text <- dry_run_text(folder, "script.R", list.files(folder))
  expect_setequal(text, c("more.R", "first", "script.R", "second"))
})

test_that("dry_run_files() gives the files that a script may need", {
  folder <- project_with(
    "1",
    "data/a.csv" = "1",
    "data/deep/b.csv" = "1",
    "big/c.csv" = "1",
    ".git/config" = "1"
  )
  found <- dry_run_files(folder, leave_out = c("./big/", "data/deep/b.csv"))
  expect_setequal(found$files, c("script.R", "data/a.csv"))
  expect_setequal(found$folders, c("data", "data/deep"))
})

test_that("dry_run_script() does not copy what is left out", {
  folder <- project_with(
    "stopifnot(!file.exists('big/a.csv'), file.exists('b.csv'))",
    "big/a.csv" = "1",
    b.csv = "1"
  )
  expect_no_error(dry(folder, leave_out = "big/"))
  expect_error(dry(folder), "stops at line 1")
})

test_that("dry_run_script() does not copy other working copies of the repo", {
  folder <- project_with(
    "stopifnot(!dir.exists('.trees/other'), file.exists('.trees/keep.txt'))",
    `.trees/other/big.txt` = "big",
    `.trees/keep.txt` = "small"
  )
  writeLines(
    "gitdir: /somewhere/repo/.git/worktrees/other",
    file.path(folder, ".trees/other/.git")
  )
  expect_no_error(dry(folder))
})

test_that("dry_run_script() checks its arguments", {
  folder <- project_with("x <- 1")
  script <- file.path(folder, "script.R")
  expect_error(dry_run_script(file.path(folder, "no.R")), "path of one R file")
  expect_error(dry_run_script(script, list(1), folder), "named list")
  expect_error(
    dry_run_script(script, project = withr::local_tempdir()),
    "must be in the folder"
  )
})
