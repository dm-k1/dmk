# permute_groups() says which levels it can compare

    Code
      permute_groups(d, "g", mean)
    Condition
      Error in `permute_groups()`:
      ! `group` must have two groups to compare, not 3.
      i Choose two with `levels`.
    Code
      permute_groups(d, "g", mean, levels = c("a", "A"))
    Condition
      Error in `permute_groups()`:
      ! `levels` must be two different groups in `group`.
      x You gave "a" and "A".
      i The groups are "a", "b", and "c".
    Code
      permute_groups(d, "g", mean, levels = c("a", "a"))
    Condition
      Error in `permute_groups()`:
      ! `levels` must be two different groups in `group`.
      x You gave "a" and "a".
      i The groups are "a", "b", and "c".

# permute_groups() stops at a missing label, also with levels

    Code
      permute_groups(d, "g", gap)
    Condition
      Error in `permute_groups()`:
      ! The `group` column must not have missing values: those rows could be in either group.
      i Remove those rows first.

