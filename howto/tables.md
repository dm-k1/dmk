# APA tables and numbers in text

For papers made with Quarto; see [quarto.md](quarto.md).

## Install

```r
pak::pak(c("wjschne/apa7", "flextable", "dm-k1/dmk"))
```

## Set up

Once, in `_setup.qmd` (unlabelled chunk, see [quarto.md](quarto.md)):

```r
flextable::set_flextable_defaults(
  theme_fun = flextable::theme_apa,
  font.family = "Times New Roman",
  font.size = 12,
  text.align = "center",
  table_align = "left",
  table.layout = "autofit"
)
```

`dmk::use_apa_paper()` puts this block in the template.

## Use

### A table

```r
#| label: tbl-descriptives
#| tbl-cap: Descriptive Statistics by Condition
#| apa-note: "*n* = 68 per condition."
d |>
  apa7::column_spanner_label("Human-made", c("*M*", "*SD*")) |>
  apa7::column_spanner_label("AI-generated", c("*M* ", "*SD* ")) |>
  apa7::apa_flextable()
```

- `apa7::apa_flextable()` turns a data frame into an APA flextable.
- `apa7::column_formats()` returns the default formats as a list;
  `apa7::column_format()` makes one format (name, header, formatter). Replace
  an entry, for example `fmt$Variable <- apa7::column_format(name =
  "Variable", header = "Variable", formatter = identity)`, and pass the list
  as `column_formats =`.
- `apa7::column_spanner_label()` adds a header over several columns. Headers
  must be unique, so a repeated `*M*` gets a trailing space.
- Format the numbers before the table (a character column), so the table
  shows exactly what the text says.

### Numbers in the text

Use the dmk formatters in inline R, so the text follows the data:

```markdown
Groups differed, `r dmk::apa_test("t", fit$statistic, fit$p.value, df1 = fit$parameter)`.
The effect was small (`r dmk::apa_ci(ci[1], ci[2])`).
```

This prints, for example, "*t*(58) = 2.31, *p* = .025".

| Function | Gives |
|---|---|
| `apa_number(x, digits = 2, leading_zero = TRUE)` | `0.05`; set `leading_zero = FALSE` for `.05` |
| `apa_p(p, digits = 3, with_sign = FALSE)` | `.025`, `< .001` |
| `apa_ci(lower, upper)` | confidence interval |
| `apa_df()` | degrees of freedom |
| `apa_test(statistic, value, p, df1, df2)` | whole test, `statistic` is one of `"t"`, `"F"`, `"chi2"`, `"r"`, `"z"` |

APA drops the leading zero for values that cannot exceed 1: correlations,
proportions, *p*, power. Write `apa_number(power, 3, leading_zero = FALSE)`
for these.

## Not this

- `scales::label_pvalue()` and `format.pval()`: they keep the leading zero
  (`0.025`), which APA does not.
- Typing numbers into the text. The thesis mixed `<.001` and `< .001` this
  way. One formatter gives one style, and a changed analysis updates the
  text.
- Building the table with `knitr::kable()` and fixing the look by hand:
  `apa7` already does the APA layout.
