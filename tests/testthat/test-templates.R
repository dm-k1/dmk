test_that("use_apa_paper() copies the template files", {
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  path <- file.path(dir, "paper")

  out <- suppressMessages(use_apa_paper(path, add_extension = FALSE))
  expect_equal(out, path)
  expect_true(file.exists(file.path(path, "_quarto.yml")))
  expect_true(file.exists(file.path(path, "paper.qmd")))
  expect_true(file.exists(file.path(path, "_setup.qmd")))
  expect_true(file.exists(file.path(path, "references.bib")))
  expect_true(file.exists(file.path(path, "chapters", "01-introduction.qmd")))
  expect_true(file.exists(file.path(path, ".gitignore")))
  expect_false(file.exists(file.path(path, "dot-gitignore")))
})

test_that("use_apa_paper() lists files it would overwrite", {
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  writeLines("mine", file.path(dir, "paper.qmd"))

  expect_error(
    use_apa_paper(dir, add_extension = FALSE),
    "paper.qmd"
  )
  expect_equal(readLines(file.path(dir, "paper.qmd")), "mine")
  expect_false(file.exists(file.path(dir, "_quarto.yml")))
})

test_that("use_apa_paper(overwrite = TRUE) replaces files", {
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  writeLines("mine", file.path(dir, "paper.qmd"))

  suppressMessages(use_apa_paper(dir, overwrite = TRUE, add_extension = FALSE))
  expect_false(identical(readLines(file.path(dir, "paper.qmd")), "mine"))
})
