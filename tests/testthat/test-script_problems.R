problems <- function(...) script_problems(script(...))$problem

test_that("script_problems() finds what is used before it is made", {
  file <- script(
    "y <- f(1)",
    "f <- function(x) x",
    "z <- mean(d$y)",
    "d <- mtcars"
  )
  expect_equal(
    script_problems(file),
    data.frame(
      file = file,
      line = c(1L, 3L),
      problem = c(
        "`f` is used here, but made on line 2",
        "`d` is used here, but made on line 4"
      )
    )
  )
  expect_length(problems("x <- x + 1"), 1)
  expect_length(problems("names(x) <- 'a'", "x <- 1"), 1)
  expect_length(
    problems("dplyr::mutate(mtcars, a = f(cyl))", "f <- function(x) x"),
    1
  )
  expect_length(problems("stats::sd(x)", "x <- 1"), 1)
})

test_that("script_problems() accepts the right order", {
  expect_length(problems("f <- function(x) x", "x <- 1", "x <- f(x) + x"), 0)
  # a function is run later than it is made
  expect_length(
    problems("f <- function() g(limit)", "g <- identity", "limit <- 1"),
    0
  )
  expect_length(problems("for (i in 1:3) x <- i", "print(x)", "x <- 1"), 0)
  expect_length(problems("if (TRUE) {", "a <- 1", "a + 1", "}"), 0)
  expect_length(problems("out <- capture.output({", "a <- 1", "a + 1", "})"), 0)
})

test_that("script_problems() does not take a column for a variable", {
  expect_length(
    problems("library(dplyr)", "filter(mtcars, cyl > 4)", "cyl <- 1"),
    0
  )
  expect_length(problems("with(mtcars, mean(cyl))", "cyl <- 1"), 0)
  expect_length(problems("d <- mtcars", "d[cyl > 4]", "cyl <- 1"), 0)
  expect_length(problems("lm(mpg ~ wt, mtcars)", "wt <- 1"), 0)
  expect_length(problems("t.test(mpg, data = mtcars)", "mpg <- 1"), 0)
})

test_that("script_problems() is silent when the name can come from elsewhere", {
  expect_length(problems("mean(mtcars$cyl)", "mtcars <- 1"), 0)
  expect_length(problems("data(climate)", "mean(climate)", "climate <- 1"), 0)
  expect_length(problems("assign('x', 1)", "mean(x)", "x <- 1"), 0)
  expect_length(problems("load('a.rda')", "mean(x)", "x <- 1"), 0)
  expect_length(problems("source('other.R')", "mean(x)", "x <- 1"), 0)
  expect_length(problems("if (exists('x')) mean(x)", "x <- 1"), 0)
  expect_length(problems("targets::tar_target(a, f())", "f <- function() 1"), 0)
  helpers <- script("limit <- 1")
  main <- script("mean(limit)", "limit <- 2")
  expect_equal(nrow(script_problems(main)), 1)
  expect_equal(nrow(script_problems(c(helpers, main))), 0)
})

test_that("script_problems() knows a source() of a file that is given", {
  helpers <- script("f <- function(x) x")
  main <- script(
    sprintf("source('%s')", basename(helpers)),
    "mean(x)",
    "x <- 1"
  )
  expect_equal(script_problems(c(helpers, main))$line, 2)
})

test_that("script_problems() finds wrong and lacking arguments", {
  f <- "f <- function(x, by) x * by"
  expect_match(
    problems(f, "f(1, times = 2)"),
    "f(): unused argument",
    fixed = TRUE
  )
  expect_equal(problems(f, "f(1)"), "f(): no value for `by`")
  expect_equal(problems(f, "f(1, )"), "f(): no value for `by`")
  expect_equal(problems(f, "f()"), "f(): no value for `x`, `by`")
  expect_equal(
    problems(f, "sapply(1:3, function(i) f(i))"),
    "f(): no value for `by`"
  )
  # the first of R's messages is enough, also for a call in another file
  main <- script("g <- function() {", "  1", "  f(1)", "}")
  expect_equal(script_problems(c(script(f), main))$line, 3)
})

test_that("script_problems() accepts arguments that are right", {
  f <- "f <- function(x, by) x * by"
  expect_length(problems(f, "f(1, 2)", "f(b = 1, 2)"), 0)
  expect_length(problems(f, "g <- function(...) f(...)"), 0)
  expect_length(problems(f, "rlang::inject(f(!!!list(1, 2)))"), 0)
  expect_length(
    problems("f <- function(x, by) if (missing(by)) x else x * by", "f(1)"),
    0
  )
  expect_length(problems("f <- function(x, unused) x", "f(1)"), 0)
  expect_length(problems("f <- function(x) NULL", "f(1)"), 0)
})

test_that("script_problems() understands pipes", {
  f <- "f <- function(x, by) x * by"
  expect_length(
    problems(f, "1 |> f(2)", "1 %>% f(2)", "1 %>% f(2) %>% f(3)"),
    0
  )
  expect_equal(problems(f, "1 |> f()"), "f(): no value for `by`")
  expect_equal(problems(f, "sum(f(1)) %>% f(2)"), "f(): no value for `by`")
  expect_equal(problems(f, "f(1) %in% 2"), "f(): no value for `by`")
})

test_that("script_problems() leaves calls alone that it cannot judge", {
  f <- "f <- function(x, by) x * by"
  expect_length(problems(f, "expect_error(f(1))", "quote(f(1))"), 0)
  # made twice, or the name of an argument
  expect_length(problems(f, "f <- function(x) x", "f(1)"), 0)
  expect_length(problems(f, "g <- function(f) f(1)"), 0)
})

test_that("script_names_used() gives only what is certainly a variable", {
  used <- function(code) {
    script_names_used(str2lang(code), script_plain_functions())
  }
  expect_setequal(used("sum(a, b[c])"), c("a", "b"))
  expect_equal(used("names(a) <- b"), c("a", "b"))
  expect_equal(used("stats::sd(a)"), "a")
  expect_null(used("dplyr::sd(a)"))
  expect_null(used("filter(d, a > 1)"))
  expect_null(used("function(x) a"))
})

test_that("script_needed_arguments() gives the arguments that need a value", {
  fn <- function(used, unused, default = 1, tested, ...) {
    if (missing(tested)) used + default else used + tested
  }
  expect_equal(script_needed_arguments(fn), "used")
})

test_that("script_problems() works on empty files, and checks its argument", {
  expect_equal(
    script_problems(script("")),
    data.frame(file = character(), line = integer(), problem = character())
  )
  expect_error(script_problems(character()), "one or more R files")
})
