# Okabe-Ito colour palette

Eight colours that stay distinguishable with the common forms of colour
blindness (Okabe & Ito, 2008), in the order used for groups: blue,
vermillion, bluish green, orange, sky blue, reddish purple, yellow and
grey. Black, the palette's first colour in the original, is left out
because it reads as a default rather than a group.

## Usage

``` r
okabe_ito
```

## Format

A named character vector of eight hex colours.

## References

Okabe, M., & Ito, K. (2008). *Color universal design (CUD): How to make
figures and presentations that are friendly to colorblind people.*
<https://jfly.uni-koeln.de/color/>

## See also

Other plotting:
[`set_theme_dmk()`](https://dm-k1.github.io/dmk/reference/set_theme_dmk.md),
[`theme_dmk()`](https://dm-k1.github.io/dmk/reference/theme_dmk.md)

## Examples

``` r
okabe_ito
#>           blue     vermillion   bluish_green         orange       sky_blue 
#>      "#0072B2"      "#D55E00"      "#009E73"      "#E69F00"      "#56B4E9" 
#> reddish_purple         yellow           grey 
#>      "#CC79A7"      "#F0E442"      "#999999" 
okabe_ito[c("blue", "vermillion")]
#>       blue vermillion 
#>  "#0072B2"  "#D55E00" 
```
