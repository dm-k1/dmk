# Checks the header of every R/standalone-*.R file: the name has the package in
# it, `file` is the file's own name, and `version` is the version in
# DESCRIPTION. People see these in their copies, so they must be right.
#
#   Rscript .github/scripts/standalone_headers.R         # check; run by lint.yaml
#   Rscript .github/scripts/standalone_headers.R --fix   # write file and version
#
# Not a test: tests run on the installed package, which has no R/ files.
fix <- "--fix" %in% commandArgs(trailingOnly = TRUE)
desc <- read.dcf("DESCRIPTION", fields = c("Package", "Version"))
package <- desc[[1, "Package"]]
version <- desc[[1, "Version"]]

problems <- character()
for (path in Sys.glob("R/standalone-*.R")) {
  name <- basename(path)
  if (!startsWith(name, paste0("standalone-", package, "-"))) {
    problems <- c(problems, sprintf(
      "%s: name it standalone-%s-<topic>.R", path, package
    ))
  }
  lines <- readLines(path, encoding = "UTF-8")
  dividers <- which(lines == "# ---")
  if (length(dividers) != 2) {
    problems <- c(problems, sprintf("%s: no header between two `# ---`", path))
    next
  }
  header <- seq(dividers[1], dividers[2])
  file_at <- header[startsWith(lines[header], "# file:")]
  version_at <- header[startsWith(lines[header], "# version:")]
  want_file <- paste("# file:", name)
  want_version <- paste("# version:", version)
  if (
    identical(lines[file_at], want_file) &&
      identical(lines[version_at], want_version)
  ) {
    next
  }
  if (!fix) {
    problems <- c(problems, sprintf(
      "%s: the header needs `%s` and `%s`", path, want_file, want_version
    ))
    next
  }
  if (length(file_at) != 1) {
    problems <- c(problems, sprintf("%s: needs one `# file:` line", path))
    next
  }
  lines[file_at] <- paste0(want_file, "\n", want_version)
  if (length(version_at) > 0) {
    lines <- lines[-version_at]
  }
  writeLines(lines, path, useBytes = TRUE)
  message("Updated ", path)
}

if (length(problems) > 0) {
  message(paste(problems, collapse = "\n"))
  message("To fix versions: Rscript .github/scripts/standalone_headers.R --fix")
  quit(status = 1)
}
message("Standalone headers are right (", version, ")")
