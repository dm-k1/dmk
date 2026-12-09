test_that("install_snippets() installs and backs up changed files", {
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  withr::local_envvar(DMK_SNIPPETS_DIR = dir)

  path <- suppressMessages(install_snippets())
  expect_equal(path, file.path(dir, "r.snippets"))
  expect_true(file.exists(path))
  expect_false(file.exists(paste0(path, ".bak")))

  writeLines("snippet x", path)
  msgs <- testthat::capture_messages(install_snippets())
  expect_match(msgs[[1]], "backed up")
  expect_true(file.exists(paste0(path, ".bak")))
  expect_equal(readLines(paste0(path, ".bak")), "snippet x")
})

test_that("rstudio_snippets_dir() respects the env var", {
  skip_if_not_installed("withr")
  withr::local_envvar(DMK_SNIPPETS_DIR = "/some/dir")
  expect_equal(rstudio_snippets_dir(), "/some/dir")
})
