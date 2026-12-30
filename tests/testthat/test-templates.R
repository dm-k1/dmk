test_that("use_apa_paper() copies the template files", {
  dir <- withr::local_tempdir()
  path <- file.path(dir, "paper")

  out <- suppressMessages(use_apa_paper(path, add_extension = FALSE))
  expect_equal(out, path)
  expect_setequal(
    list.files(path, recursive = TRUE, all.files = TRUE),
    c(
      "_quarto.yml",
      "paper.qmd",
      "_setup.qmd",
      "references.bib",
      "chapters/01-introduction.qmd",
      ".gitignore"
    )
  )
})

test_that("use_apa_paper() lists files it would overwrite", {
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
  dir <- withr::local_tempdir()
  writeLines("mine", file.path(dir, "paper.qmd"))

  suppressMessages(use_apa_paper(dir, overwrite = TRUE, add_extension = FALSE))
  expect_false(identical(readLines(file.path(dir, "paper.qmd")), "mine"))
})

# A fake `quarto` on an otherwise empty PATH, exiting with `status`.
local_fake_quarto <- function(status, env = parent.frame()) {
  bin <- withr::local_tempdir(.local_envir = env)
  quarto <- file.path(bin, "quarto")
  writeLines(c("#!/bin/sh", paste("exit", status)), quarto)
  Sys.chmod(quarto, "0755")
  withr::local_envvar(PATH = bin, .local_envir = env)
  invisible(quarto)
}

test_that("use_apa_paper() stops when Quarto is missing", {
  dir <- withr::local_tempdir()
  withr::local_envvar(PATH = withr::local_tempdir())

  expect_error(use_apa_paper(dir), "Quarto")
  expect_length(list.files(dir), 0)
})

test_that("use_apa_paper() adds the apaquarto extension", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  local_fake_quarto(0)

  msgs <- capture_messages(use_apa_paper(dir))
  expect_match(msgs, "Added the apaquarto extension", all = FALSE)
  expect_true(file.exists(file.path(dir, "paper.qmd")))
})

test_that("use_apa_paper() warns when `quarto add` fails", {
  skip_on_os("windows")
  dir <- withr::local_tempdir()
  local_fake_quarto(1)
  wd <- getwd()

  expect_warning(
    suppressMessages(use_apa_paper(dir)),
    "quarto add wjschne/apaquarto"
  )
  expect_equal(getwd(), wd)
})
