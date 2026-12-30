# The slow tests of a package: which are they, and can a change affect them?
# How to decide whether a package needs this: howto/testing.md in dmk.
#
# A slow test file has this mark at the top, on a line of its own: the word
# `slow`, and the heavy packages (in Suggests) that only slow tests need. This
# is the one of dmk:
#   # ci: slow, brms, cmdstanr
#
#   Rscript .github/scripts/slow_tests.R list
#     the slow test files and their packages
#   Rscript .github/scripts/slow_tests.R affected <commit>
#     the files changed since that commit that can affect a slow test. Nothing:
#     skip them
#   Rscript .github/scripts/slow_tests.R leave-out     (only on GitHub)
#     takes the heavy packages out of DESCRIPTION, so that they are not
#     installed
#   Rscript .github/scripts/slow_tests.R keep fast     (only on GitHub)
#     removes the other test files; or: keep slow
#
# It looks at the names in the code: the functions that a test uses, the
# functions that those use, and so on. A name in quotes counts too, and so do
# the S3 methods of a function. It cannot see a name that is put together while
# the code runs. When in doubt it says that a file can affect the tests. Needs
# only base R and git.

args <- commandArgs(trailingOnly = TRUE)
tests <- "tests/testthat"

git <- function(...) {
  out <- suppressWarnings(
    system2("git", shQuote(c("-c", "core.quotePath=false", ...)), TRUE, FALSE)
  )
  if (is.null(attr(out, "status"))) enc2utf8(out)
}

# The mark -------------------------------------------------------------------

# The packages in the mark, character(0) for a mark without packages, NULL
# without a mark
read_mark <- function(lines, file) {
  marks <- grep("^\\s*#+\\s*ci:", lines)
  if (length(marks) == 0) {
    return(NULL)
  }
  code <- grep("^\\s*[^#[:space:]]", lines)
  if (length(marks) > 1 || any(code < marks[1])) {
    stop(
      file,
      ": the mark `# ci:` must be there once, above the code",
      call. = FALSE
    )
  }
  words <- trimws(strsplit(sub("^\\s*#+\\s*ci:", "", lines[marks]), ",")[[1]])
  if (length(words) == 0 || words[1] != "slow" || !all(nzchar(words))) {
    stop(
      file,
      ": write the mark as `# ci: slow, package, package`",
      call. = FALSE
    )
  }
  words[-1]
}

suggested <- function() {
  field <- read.dcf("DESCRIPTION", fields = "Suggests")[1]
  if (is.na(field)) character(0) else trimws(strsplit(field, ",")[[1]])
}
package_name <- function(x) sub("[[:space:](].*", "", x)

slow_files <- function() {
  files <- list.files(tests, "^test.*[.][rR]$", full.names = TRUE)
  marks <- Map(
    function(file) read_mark(readLines(file, warn = FALSE), file),
    files
  )
  marks <- Filter(Negate(is.null), marks)
  unknown <- setdiff(unlist(marks), package_name(suggested()))
  if (length(unknown) > 0) {
    stop(
      "In a mark `# ci: slow`, but not in Suggests: ",
      toString(unknown),
      call. = FALSE
    )
  }
  marks
}

# What the slow tests use ----------------------------------------------------

# The names in code, also the ones in quotes
names_in <- function(code) {
  if (is.character(code)) {
    return(code)
  }
  if (is.name(code)) {
    return(as.character(code))
  }
  if (is.pairlist(code) || is.expression(code) || is.call(code)) {
    return(unlist(lapply(as.list(code), names_in)))
  }
  NULL
}

# Every object that the files make, as it was at a commit: its file, and the
# names in it. `loose` has the files with other code, such as a call at the top:
# those can do anything
read_code <- function(commit) {
  files <- git("ls-tree", "-r", "--name-only", commit, "--", "R/")
  files <- grep("[.][rR]$", files, value = TRUE)
  made <- list()
  loose <- character(0)
  for (file in files) {
    code <- tryCatch(
      as.list(parse(
        text = git("show", paste0(commit, ":", file)),
        keep.source = FALSE
      )),
      error = function(e) NULL
    )
    if (is.null(code)) {
      loose <- c(loose, file)
    }
    for (part in code) {
      if (is.null(part) || is.character(part)) {
        next
      }
      assigns <- is.call(part) &&
        as.character(part[[1]])[1] %in% c("<-", "=") &&
        (is.name(part[[2]]) || is.character(part[[2]]))
      if (assigns) {
        name <- as.character(part[[2]])
        made[[length(made) + 1]] <- list(
          name = name,
          file = file,
          uses = names_in(part[[3]])
        )
      } else {
        loose <- c(loose, file)
      }
    }
  }
  list(made = made, loose = unique(loose))
}

# The files with something that a slow test uses, directly or through other
# functions, and the names of those things
used_by <- function(roots, code) {
  name <- vapply(code$made, `[[`, "", "name")
  file <- vapply(code$made, `[[`, "", "file")
  found <- rep(FALSE, length(name))
  todo <- unique(roots)
  while (length(todo) > 0) {
    # `print` also uses print.my_class()
    generic <- vapply(
      name,
      function(x) any(startsWith(x, paste0(todo, "."))),
      NA,
      USE.NAMES = FALSE
    )
    new <- !found & (name %in% todo | generic)
    found <- found | new
    todo <- setdiff(unlist(lapply(code$made[new], `[[`, "uses")), name[found])
    todo <- if (any(new)) unique(todo) else character(0)
  }
  # .onLoad() and the like run without being called
  hooks <- startsWith(name, ".on")
  list(
    files = unique(c(file[found | hooks], code$loose)),
    names = unique(name[found])
  )
}

test_names <- function(commit) {
  files <- git("ls-tree", "-r", "--name-only", commit, "--", paste0(tests, "/"))
  shared <- grep("/(helper|setup|teardown)[^/]*[.][rR]$", files, value = TRUE)
  test <- grep("/test[^/]*[.][rR]$", files, value = TRUE)
  lines <- lapply(c(test, shared), function(file) {
    git("show", paste0(commit, ":", file))
  })
  slow <- vapply(lines, function(x) any(grepl("^\\s*#+\\s*ci:", x)), NA)
  names <- lapply(lines[slow | c(test, shared) %in% shared], function(x) {
    tryCatch(
      names_in(parse(text = x, keep.source = FALSE)),
      error = function(e) NULL
    )
  })
  list(files = c(test, shared)[slow], names = unique(unlist(names)))
}

# What changed ---------------------------------------------------------------

# In NAMESPACE, a new export() only matters when it is a function that they use
namespace_matters <- function(base, used) {
  old <- git("show", paste0(base, ":NAMESPACE"))
  new <- git("show", "HEAD:NAMESPACE")
  changed <- c(setdiff(old, new), setdiff(new, old))
  changed <- changed[nzchar(changed) & !startsWith(changed, "#")]
  exports <- grepl("^export\\([^,]+\\)$", changed)
  any(!exports) || any(gsub("^export\\(|\\)$|\"", "", changed) %in% used)
}

affected <- function(base) {
  if (length(slow_files()) == 0) {
    return(character(0))
  }
  script <- file.path(dirname(this_file()), "changed_code.R")
  kinds <- system2(
    "Rscript",
    shQuote(c(script, base, "R", "tests", "DESCRIPTION")),
    TRUE
  )
  if (!is.null(attr(kinds, "status"))) {
    stop("changed_code.R failed", call. = FALSE)
  }
  files <- sub("^code\t", "", grep("^code\t", kinds, value = TRUE))
  known <- !is.null(git("cat-file", "-e", paste0(base, "^{commit}")))
  if (!known) {
    return(files) # nothing to compare with, so everything counts
  }
  # as it was and as it is, so a function that is gone counts too
  commits <- c(base, "HEAD")
  slow <- lapply(commits, test_names)
  used <- Map(
    function(commit, x) used_by(x$names, read_code(commit)),
    commits,
    slow
  )
  shared <- grepl("/(helper|setup|teardown)[^/]*$|^tests/testthat[.]R$", files)
  hit <- files[
    files == "DESCRIPTION" |
      shared |
      files %in% unlist(lapply(slow, `[[`, "files")) |
      files %in% unlist(lapply(used, `[[`, "files"))
  ]
  namespace <- length(git(
    "diff",
    "--name-only",
    base,
    "HEAD",
    "--",
    "NAMESPACE"
  )) >
    0 &&
    namespace_matters(base, unlist(lapply(used, `[[`, "names")))
  c(hit, if (namespace) "NAMESPACE")
}

this_file <- function() {
  sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[1])
}

# Only on GitHub -------------------------------------------------------------

only_on_github <- function() {
  if (Sys.getenv("GITHUB_ACTIONS") != "true") {
    stop("This changes files, so it only runs on GitHub", call. = FALSE)
  }
}

leave_out <- function() {
  heavy <- unlist(slow_files())
  fields <- read.dcf("DESCRIPTION", keep.white = "Authors@R")
  kept <- suggested()
  fields[, "Suggests"] <- toString(kept[!package_name(kept) %in% heavy])
  write.dcf(fields, "DESCRIPTION", keep.white = "Authors@R")
  message("Not installed: ", toString(unique(heavy)))
}

keep <- function(which) {
  slow <- names(slow_files())
  all <- list.files(tests, "^test.*[.][rR]$", full.names = TRUE)
  gone <- switch(
    which,
    fast = slow,
    slow = setdiff(all, slow),
    stop("keep fast, or keep slow", call. = FALSE)
  )
  unlink(gone)
  message("Tests that run: ", toString(basename(setdiff(all, gone))))
}

# Run ------------------------------------------------------------------------

switch(
  if (length(args) > 0) args[1] else "",
  list = {
    marks <- slow_files()
    writeLines(paste(names(marks), vapply(marks, toString, ""), sep = "\t"))
  },
  affected = writeLines(affected(args[2])),
  "leave-out" = {
    only_on_github()
    leave_out()
  },
  keep = {
    only_on_github()
    keep(args[2])
  },
  stop(
    "Use: list, affected <commit>, leave-out, keep fast or keep slow",
    call. = FALSE
  )
)
