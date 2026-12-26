script <- function(..., env = parent.frame()) {
  withr::local_tempfile(lines = c(...), fileext = ".R", .local_envir = env)
}

test_that("missing_functions() finds typos and functions that are gone", {
  file <- script(
    "clean <- function(d) subst(d, x > 1)",
    "clean(mtcars)",
    "gone(1)"
  )
  expect_equal(
    missing_functions(file),
    data.frame(file = file, missing = c("gone", "subst"))
  )
})

test_that("missing_functions() finds what a package does not have", {
  file <- script(
    "stats::medain(1)",
    "stats::median(1)",
    "stats:::no_such_thing(1)",
    "stats:::Pillai",
    "nosuchpackage::f(1)",
    "datasets::mtcars"
  )
  expect_equal(
    missing_functions(file)$missing,
    c("stats::medain", "stats:::no_such_thing", "nosuchpackage::f")
  )
})

test_that("missing_functions() returns no rows when all is well", {
  helpers <- script("helper <- function(x, f = mean) f(x)")
  main <- script(
    "local_one <- function(d) {",
    "  inside <- function(x) helper(x)",
    "  inside(d[1, ]) %in% sd(d[[1]])",
    "}",
    "model <- y ~ not_a_function(x)",
    "head(mtcars)"
  )
  found <- missing_functions(c(helpers, main))
  expect_equal(nrow(found), 0)
  expect_named(found, c("file", "missing"))
  expect_equal(
    missing_functions(main),
    data.frame(file = main, missing = "helper")
  )
})

test_that("missing_functions() knows the attached packages only", {
  without <- script("local_seed(1)")
  expect_equal(missing_functions(without)$missing, "local_seed")
  expect_equal(nrow(missing_functions(without, packages = "withr")), 0)
  inside_function <- script(
    "f <- function() {",
    "library(withr)",
    "local_seed(1)",
    "}"
  )
  expect_equal(nrow(missing_functions(inside_function)), 0)
})

test_that("missing_functions() ignores what is in the workspace", {
  assign("left_over_function", function() 1, envir = globalenv())
  withr::defer(rm("left_over_function", envir = globalenv()))
  expect_equal(
    missing_functions(script("left_over_function()"))$missing,
    "left_over_function"
  )
})

test_that("missing_functions() works on an empty file", {
  expect_equal(nrow(missing_functions(script(""))), 0)
})

test_that("missing_functions() checks its arguments", {
  expect_error(missing_functions(character()), "one or more R files")
  expect_error(
    missing_functions(script("1"), packages = "nosuchpackage"),
    "Not installed"
  )
})
