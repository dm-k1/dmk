# Functions that do not exist, found without running anything. First, once:
#   usethis::use_standalone("dm-k1/dmk", "dmk-missing-functions")
source("R/standalone-dmk-missing-functions.R")

# Every file that is used together. Change this to the folders of the study
files <- list.files(
  c("R", "studies", "tests", "ci"),
  "[.]R$",
  recursive = TRUE,
  full.names = TRUE
)
# testthat attaches itself, so no file says library(testthat)
missing <- missing_functions(c("run.R", files), packages = "testthat")
if (nrow(missing) > 0) {
  print(missing)
  quit(status = 1)
}
