test_that("universe_url() honours the option", {
  skip_if_not_installed("withr")
  withr::local_options(dmk.universe = "https://example.org")
  expect_equal(universe_url(), "https://example.org")
})

test_that("parse_universe() handles a data frame", {
  x <- data.frame(
    Package = c("a", "b"),
    Version = c("1.0", "2.0"),
    Title = c("A", "B"),
    RemoteUrl = c("https://github.com/x/a", NA)
  )
  out <- parse_universe(x)
  expect_named(out, c("package", "version", "title", "url"))
  expect_equal(out$package, c("a", "b"))
  expect_equal(out$url, c("https://github.com/x/a", NA))
})

test_that("parse_universe() handles missing RemoteUrl and lists", {
  x <- data.frame(Package = "a", Version = "1", Title = "A")
  expect_equal(parse_universe(x)$url, NA_character_)
  out <- parse_universe(list(list(Package = "z", Version = "0.1")))
  expect_equal(out$package, "z")
  expect_true(is.na(out$title))
})

test_that("parse_universe() handles empty input", {
  for (x in list(NULL, list(), data.frame())) {
    out <- parse_universe(x)
    expect_equal(nrow(out), 0)
    expect_named(out, c("package", "version", "title", "url"))
  }
})
