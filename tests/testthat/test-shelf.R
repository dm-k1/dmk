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

test_that("install_my_packages() installs from the universe first", {
  skip_if_not_installed("withr")
  calls <- list()
  local_mocked_bindings(
    install.packages = function(pkgs, repos, ...) {
      calls[[length(calls) + 1]] <<- list(pkgs = pkgs, repos = repos)
    },
    .package = "utils"
  )
  local_mocked_bindings(
    my_packages = function(universe) data.frame(package = c("a", "b"))
  )
  withr::local_options(repos = c(CRAN = "https://cran.example.org"))

  expect_null(install_my_packages("x", universe = "https://u.example.org"))
  expect_equal(calls[[1]]$pkgs, "x")
  expect_equal(
    unname(calls[[1]]$repos),
    c("https://u.example.org", "https://cran.example.org")
  )

  install_my_packages(universe = "https://u.example.org")
  expect_equal(calls[[2]]$pkgs, c("a", "b"))
})
