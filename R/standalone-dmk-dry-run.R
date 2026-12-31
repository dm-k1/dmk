# ---
# repo: dm-k1/dmk
# file: standalone-dmk-dry-run.R
# version: 0.8.0.9000
# last-updated: 2026-12-29
# license: https://opensource.org/license/mit
# imports: [callr, cli]
# ---
#
# Copyright (c) 2026 D.M. Kloppenburg. MIT licence: keep this notice in copies.
#
# Copy into a project with
# usethis::use_standalone("dm-k1/dmk", "dmk-dry-run"), or download the file into
# a script folder and source() it.
#
# ## Changelog
#
# 2026-12-29:
# * Names a path in a folder next to the project whose name starts the same,
#   such as proj_old next to proj.
#
# 2026-12-27:
# * First release: dry_run_script().
#
# nocov start

dry_run_script <- function(
  file,
  replace = list(),
  project = ".",
  leave_out = character(),
  seconds = 300,
  show = FALSE
) {
  if (!requireNamespace("callr", quietly = TRUE)) {
    cli::cli_abort("Package {.pkg callr} is needed for a dry run.")
  }
  if (!is.character(file) || length(file) != 1 || !file.exists(file)) {
    cli::cli_abort("{.arg file} must be the path of one R file.")
  }
  named <- !is.null(names(replace)) && all(nzchar(names(replace)))
  if (!is.list(replace) || length(replace) > 0 && !named) {
    cli::cli_abort(
      "{.arg replace} must be a named list: the names of functions, and what replaces them."
    )
  }
  given <- path.expand(project)
  project <- normalizePath(project, "/", mustWork = TRUE)
  script <- normalizePath(file, "/")
  if (!startsWith(script, paste0(project, "/"))) {
    cli::cli_abort(
      "{.arg file} must be in the folder {.arg project}, {.path {project}}."
    )
  }
  script <- substring(script, nchar(project) + 2)

  found <- dry_run_files(project, leave_out)
  size <- sum(file.size(file.path(project, found$files)), na.rm = TRUE)
  if (size > 1e9) {
    cli::cli_abort(c(
      "The project has {round(size / 1e9, 1)} GB to copy.",
      i = "Name folders that the script does not need in {.arg leave_out}."
    ))
  }
  outside <- dry_run_outside(
    dry_run_text(project, script, found$files),
    folders = c(project, normalizePath(given, "/"))
  )
  if (length(outside) > 0) {
    cli::cli_inform(c(
      "!" = "The script names {length(outside)} path{?s} outside the project: {.path {outside}}.",
      i = "What it writes there is really written."
    ))
  }

  copy <- tempfile("dry-run-")
  dir.create(copy)
  on.exit(unlink(copy, recursive = TRUE))
  copy <- normalizePath(copy, "/")
  for (folder in found$folders) {
    dir.create(file.path(copy, folder))
  }
  file.copy(
    file.path(project, found$files),
    file.path(copy, found$files),
    copy.date = TRUE
  )
  # the step that runs, for when R itself is stopped
  now <- tempfile("dry-run-step-")
  on.exit(unlink(now), add = TRUE)
  outcome <- tryCatch(
    callr::r(
      dry_run_steps(),
      list(script, replace, unique(c(project, given)), copy, now),
      wd = copy,
      timeout = seconds,
      show = show,
      user_profile = FALSE
    ),
    error = function(error) {
      step <- if (file.exists(now)) readRDS(now)
      if (is.null(step)) {
        stop(error)
      }
      step$problem <- if (inherits(error, "callr_timeout_error")) {
        paste(
          "still running after",
          seconds,
          "seconds. Does it need a stand-in?"
        )
      } else {
        paste("R stopped:", conditionMessage(error))
      }
      step
    }
  )
  if (!is.null(outcome$problem)) {
    cli::cli_abort(c(
      "{outcome$file} stops at line {outcome$line}: {outcome$code}",
      x = "{outcome$problem}"
    ))
  }
  unused <- names(outcome$calls)[outcome$calls == 0]
  cli::cli_inform(c(
    v = "{script} runs to its end.",
    "!" = if (length(unused) > 0) {
      "Never called, so not replaced: {.fn {unused}}."
    }
  ))
  if (length(outcome$no_column) > 0) {
    cli::cli_warn(c(
      "The script reads columns that are not there, which gives {.code NULL}:",
      stats::setNames(
        gsub("([{}])", "\\1\\1", outcome$no_column),
        rep("*", length(outcome$no_column))
      )
    ))
  }
  invisible(outcome$calls)
}

# The files and folders of a project that a script may need, as paths in it
dry_run_files <- function(project, leave_out = character(), folder = "") {
  # not used by a script, and often large
  never <- c(
    ".git",
    ".Rproj.user",
    "renv",
    "node_modules",
    ".Rprofile",
    ".RData"
  )
  leave_out <- sub("/+$", "", sub("^[.]/", "", leave_out))
  # an extra working copy of a repo, made with `git worktree`
  is_worktree <- function(folder) {
    git <- file.path(project, folder, ".git")
    file.exists(git) &&
      !dir.exists(git) &&
      any(grepl("/worktrees/", readLines(git, warn = FALSE), fixed = TRUE))
  }
  inside <- list.files(
    file.path(project, folder),
    all.files = TRUE,
    no.. = TRUE
  )
  inside <- setdiff(inside, never)
  if (nzchar(folder)) {
    inside <- file.path(folder, inside)
  }
  inside <- setdiff(inside, leave_out)
  inside <- inside[!vapply(inside, is_worktree, NA)]
  folders <- inside[dir.exists(file.path(project, inside))]
  deeper <- lapply(folders, function(folder) {
    dry_run_files(project, leave_out, folder)
  })
  list(
    files = c(setdiff(inside, folders), unlist(lapply(deeper, `[[`, "files"))),
    folders = c(folders, unlist(lapply(deeper, `[[`, "folders")))
  )
}

# All text between quotes in a script and in the files that it sources, as far
# as their names are written out
dry_run_text <- function(project, script, files) {
  all_text <- function(e) {
    if (is.character(e)) {
      e
    } else if (is.call(e) || is.expression(e) || is.pairlist(e)) {
      unlist(lapply(as.list(e), function(part) {
        if (!identical(part, quote(expr = ))) all_text(part)
      }))
    }
  }
  text <- character()
  to_read <- script
  have_read <- character()
  while (length(to_read) > 0) {
    code <- parse(file.path(project, to_read[1]), encoding = "UTF-8")
    more <- all_text(code)
    text <- c(text, more)
    have_read <- c(have_read, to_read[1])
    r_files <- intersect(grep("[.][Rr]$", more, value = TRUE), files)
    to_read <- setdiff(union(to_read, r_files), have_read)
  }
  text
}

# The full paths in `text` that exist, or can be made, and are not in one of the
# folders. The / matters: /home/me/proj_old is not in /home/me/proj.
dry_run_outside <- function(text, folders) {
  full <- grep("^(~?/|[A-Za-z]:[/\\\\])", text, value = TRUE)
  full <- unique(path.expand(full))
  full <- full[dirname(full) != "/" & dir.exists(dirname(full))]
  inside <- function(path) {
    any(path == folders | startsWith(path, paste0(folders, "/")))
  }
  full[!vapply(full, inside, NA)]
}

# The function that runs a script in the other R session. It gives
# list(calls), or list(file, line, code, problem) for the step that failed.
dry_run_steps <- function() {
  function(script, replace, project, copy, now) {
    state <- new.env()
    state$calls <- vapply(replace, function(value) 0L, 1L)
    state$no_column <- character()
    count <- function(name) state$calls[[name]] <- state$calls[[name]] + 1L
    stand_ins <- Map(
      function(name, value) {
        counts <- as.call(list(count, name))
        if (is.primitive(value)) {
          primitive <- value
          value <- function(...) primitive(...)
        } else if (!is.function(value)) {
          result <- value
          # the arguments are worked out too, as the real function would
          value <- function(...) {
            list(...)
            result
          }
        }
        body(value) <- call("{", counts, body(value))
        value
      },
      names(replace),
      replace
    )

    # f() for package::f() that has a stand-in, and the copy for paths in the
    # project
    adapt <- function(e) {
      if (is.character(e) && length(e) == 1 && !is.na(e)) {
        path <- path.expand(e)
        for (folder in project) {
          if (path == folder || startsWith(path, paste0(folder, "/"))) {
            return(paste0(copy, substring(path, nchar(folder) + 1)))
          }
        }
      } else if (is.pairlist(e) && !is.null(e)) {
        return(as.pairlist(lapply(e, adapt)))
      } else if (is.call(e)) {
        by_package <- is.name(e[[1]]) &&
          as.character(e[[1]]) %in% c("::", ":::")
        if (by_package && as.character(e[[3]]) %in% names(replace)) {
          return(as.name(as.character(e[[3]])))
        }
        # a script that asks whether the column is there knows that it can be
        # absent
        if (identical(e[[1]], quote(is.null)) && length(e) == 2) {
          if (is.call(e[[2]]) && identical(e[[2]][[1]], quote(`$`))) {
            e[[2]][[1]] <- quote(base::`$`)
          }
        }
        for (i in seq_along(e)) {
          if (!identical(e[[i]], quote(expr = )) && !is.null(e[[i]])) {
            e[[i]] <- adapt(e[[i]])
          }
        }
      }
      e
    }

    finished <- function(message, class) {
      structure(
        class = c(class, "condition"),
        list(message = message, call = NULL)
      )
    }
    tools <- list(
      source = function(file, local = FALSE, ..., chdir = FALSE) {
        envir <- if (is.environment(local)) {
          local
        } else if (isTRUE(local)) {
          parent.frame()
        } else {
          globalenv()
        }
        if (!is.character(file) || !file.exists(file)) {
          return(base::source(file, local = envir, ..., chdir = chdir))
        }
        if (chdir) {
          old <- setwd(dirname(file))
          on.exit(setwd(old))
          file <- basename(file)
        }
        run(file, envir, FALSE)
      },
      quit = function(save = "no", status = 0, ...) {
        if (status != 0) {
          stop("quit() with status ", status, call. = FALSE)
        }
        stop(finished("the script calls quit()", "dry_run_quit"))
      }
    )
    tools$q <- tools$quit
    # d$name gives NULL when `d` has no such column, and the script goes on
    tools$`$` <- function(x, name) {
      name <- as.character(substitute(name))
      if (is.data.frame(x) && !name %in% names(x)) {
        state$no_column <- union(
          state$no_column,
          paste0(state$now_at, "no column `", name, "`")
        )
      }
      do.call(base::`$`, list(x, name))
    }
    # After each step, so that a stand-in also comes before a function that the
    # script makes itself, and stays after rm(list = ls()). A variable with that
    # name stays.
    put_back <- function(envir) {
      for (name in names(tools)) {
        if (!exists(name, globalenv(), inherits = FALSE)) {
          assign(name, tools[[name]], globalenv())
        }
      }
      for (name in names(stand_ins)) {
        for (place in list(globalenv(), envir)) {
          there <- exists(name, place, inherits = FALSE)
          if (
            if (there) {
              is.function(place[[name]])
            } else {
              identical(place, globalenv())
            }
          ) {
            assign(name, stand_ins[[name]], place)
          }
        }
      }
    }
    # An error in a sourced file already says which step it was
    fail <- function(step) {
      function(error) {
        if (!inherits(error, "dry_run_problem")) {
          step$problem <- conditionMessage(error)
          error <- structure(
            class = c("dry_run_problem", "error", "condition"),
            list(message = step$problem, call = NULL, step = step)
          )
        }
        stop(error)
      }
    }

    run <- function(file, envir, print_values) {
      code <- parse(file, keep.source = TRUE, encoding = "UTF-8")
      lines <- vapply(attr(code, "srcref"), function(ref) ref[[1]], 1L)
      value <- list(value = NULL, visible = FALSE)
      shown <- sub(
        paste0(copy, "/"),
        "",
        normalizePath(file, "/"),
        fixed = TRUE
      )
      for (i in seq_along(code)) {
        put_back(envir)
        text <- deparse(code[[i]], nlines = 1)[1]
        step <- list(
          file = shown,
          line = lines[[i]],
          code = substr(text, 1, 70)
        )
        saveRDS(step, now)
        state$now_at <- paste0(shown, " line ", lines[[i]], ": ")
        tryCatch(
          {
            value <- withVisible(eval(adapt(code[[i]]), envir))
            # a plot is made only when it is printed, so mistakes in it show up
            # here
            if (print_values && value$visible) {
              print(value$value)
            }
          },
          error = fail(step)
        )
      }
      put_back(envir)
      invisible(value)
    }
    tryCatch(
      {
        run(script, globalenv(), TRUE)
        list(calls = state$calls, no_column = state$no_column)
      },
      dry_run_quit = function(quit) {
        list(calls = state$calls, no_column = state$no_column)
      },
      dry_run_problem = function(error) error$step
    )
  }
}

# nocov end
