# R one-liners

### Collapse whitespace

```r
gsub("\\s+", " ", trimws(x))
```

Trims a string and squashes runs of whitespace into single spaces. Source: base R

### Count NAs per column

```r
colSums(is.na(df))
```

Returns the number of missing values in each column of a data frame. Source: base R

### Read all CSVs in a folder

```r
files <- list.files("data", pattern = "\\.csv$", full.names = TRUE)
dfs <- lapply(files, read.csv)
```

Reads every CSV in `data/` into a list of data frames. Source: base R
