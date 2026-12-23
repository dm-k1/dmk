# What a cache file was computed with

`cached_info()` reads a file saved by
[`cached()`](https://dm-k1.github.io/dmk/reference/cached.md) without
running anything: when the value was computed, how long that took, which
parts its key holds, and the session it was computed in
([`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html): R version,
platform, BLAS and LAPACK, and the versions of the loaded packages). Use
it to see which setup produced a saved result, for example when a number
differs between two runs of an analysis.

The session is a record only: it is not part of the key, so updating a
package the code does not use does not rerun the step.

## Usage

``` r
cached_info(name, dir = getOption("dmk.cache_dir", "cache"))
```

## Arguments

- name:

  Name of the step, as given to
  [`cached()`](https://dm-k1.github.io/dmk/reference/cached.md).

- dir:

  Folder for the cache files. Defaults to the `dmk.cache_dir` option, or
  `"cache"`.

## Value

A list with `name`, `file`, `computed` (the start time), `duration`,
`parts` (the names of the parts of the key) and `session` (a
`sessionInfo` object; `NULL` for files saved before dmk kept it).

## See also

Other caching:
[`cached()`](https://dm-k1.github.io/dmk/reference/cached.md)

## Examples

``` r
dir <- file.path(tempdir(), "dmk-cache-info-example")
x <- 1:10
cached("mean_x", mean(x), dir = dir)
#> mean_x: computed (took 0 secs).
#> [1] 5.5
info <- cached_info("mean_x", dir = dir)
info$computed
#> [1] "2026-12-23 03:32:48 UTC"
info$parts
#> [1] "the code"            "settings"            "random number state"
#> [4] "package base"        "x"                   "extra"              
info$session
#> R version 4.6.2 (2026-10-29)
#> Platform: x86_64-pc-linux-gnu
#> Running under: Ubuntu 26.04.1 LTS
#> 
#> Matrix products: default
#> BLAS:   /usr/lib/x86_64-linux-gnu/openblas-pthread/libblas.so.3 
#> LAPACK: /usr/lib/x86_64-linux-gnu/openblas-pthread/libopenblasp-r0.3.32.so;  LAPACK version 3.12.0
#> 
#> locale:
#>  [1] LC_CTYPE=C.UTF-8       LC_NUMERIC=C           LC_TIME=C.UTF-8       
#>  [4] LC_COLLATE=C           LC_MONETARY=C.UTF-8    LC_MESSAGES=C.UTF-8   
#>  [7] LC_PAPER=C.UTF-8       LC_NAME=C              LC_ADDRESS=C          
#> [10] LC_TELEPHONE=C         LC_MEASUREMENT=C.UTF-8 LC_IDENTIFICATION=C   
#> 
#> time zone: UTC
#> tzcode source: system (glibc)
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] dmk_0.4.0
#> 
#> loaded via a namespace (and not attached):
#>  [1] tensorA_0.36.2.1     gtable_0.3.6         xfun_0.64           
#>  [4] bslib_0.12.0         ggplot2_4.0.5        httr2_1.3.0         
#>  [7] lattice_0.23-1       vctrs_0.7.4          tools_4.6.2         
#> [10] pak_0.11.2           generics_0.1.4       curl_8.3.0          
#> [13] parallel_4.6.2       tibble_3.3.1         fansi_1.0.7         
#> [16] pkgconfig_2.0.3      brms_2.24.1          Matrix_1.7-6        
#> [19] checkmate_2.3.4      RColorBrewer_1.1-3   S7_1.0.1            
#> [22] desc_1.4.3           RcppParallel_6.2.2   distributional_0.9.0
#> [25] lifecycle_1.0.5      compiler_4.6.2       farver_2.1.2        
#> [28] stringr_1.6.0        textshaping_1.1.0    Brobdingnag_1.3-1   
#> [31] fontawesome_0.5.3    codetools_0.2-20     htmltools_0.5.9     
#> [34] sass_0.5.0           bayesplot_1.17.0     yaml_2.3.12         
#> [37] pillar_1.11.1        pkgdown_2.2.1        jquerylib_0.1.4     
#> [40] whisker_0.4.1        openssl_3.0.0        cachem_1.1.0        
#> [43] bridgesampling_1.2-1 boot_1.3-32          abind_1.4-8         
#> [46] nlme_3.1-171         posterior_1.8.1      tidyselect_1.2.1    
#> [49] digest_0.6.39        mvtnorm_1.5-0        stringi_1.8.9       
#> [52] dplyr_1.2.1          purrr_1.3.0          fastmap_1.2.0       
#> [55] grid_4.6.2           cli_3.6.6            magrittr_2.0.5      
#> [58] loo_2.10.1           withr_3.0.3          backports_1.5.1     
#> [61] scales_1.4.0         rmarkdown_2.32       matrixStats_1.6.0   
#> [64] otel_0.3.0           askpass_1.2.1        ragg_1.6.0          
#> [67] memoise_2.0.1        coda_0.19-4.1        evaluate_1.0.5      
#> [70] knitr_1.52           rstantools_2.7.1     rlang_1.3.0         
#> [73] downlit_0.4.5        Rcpp_1.1.2           glue_1.8.1          
#> [76] xml2_1.6.0           jsonlite_2.0.0       R6_2.6.1            
#> [79] systemfonts_1.3.6    fs_2.1.0            

unlink(dir, recursive = TRUE)
```
