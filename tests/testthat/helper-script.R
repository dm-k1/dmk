# The path of a temporary R file with these lines
script <- function(..., env = parent.frame()) {
  withr::local_tempfile(lines = c(...), fileext = ".R", .local_envir = env)
}
