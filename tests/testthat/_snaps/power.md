# errors name the function that was called

    Code
      power_sim(t_generate, t_analyse, n = 10, seed = 1.5)
    Condition
      Error in `power_sim()`:
      ! `seed` must be a single positive whole number.
    Code
      power_sim(t_generate, function(x) TRUE, n = 10, n_sims = 2)
    Condition
      Error in `power_sim()`:
      ! `analyse` must return a named logical vector with the same names every time.
    Code
      power_find_n(t_generate, t_analyse, target = 80)
    Condition
      Error in `power_find_n()`:
      ! `target` must be a single number between 0 and 1.

# path_model() stops at a name that is not in the model

    Code
      path_model(paths, var = c(X = 0.25))
    Condition
      Error in `path_model()`:
      ! `var` must name variables in `paths`, not "X".
      i The variables are "x", "m", and "y".
    Code
      path_model(paths, cor = c(`m ~~ X` = 0.2))
    Condition
      Error in `path_model()`:
      ! Names in `cor` must look like `"a ~~ b"` with two different variables from the model.
    Code
      path_model(list(y = c(m = 0.3), m = c(x = 0.3)))
    Condition
      Error in `path_model()`:
      ! `paths` must list outcomes in causal order.
      x "y" is predicted by "m", which does not come before it.
    Code
      path_model(list(y = c(y = 0.3)))
    Condition
      Error in `path_model()`:
      ! `paths` must list outcomes in causal order.
      x "y" is predicted by "y", which does not come before it.

# path_sim() stops when a generator has another variance

    Code
      path_sim(path_model(paths), 20, coin)
    Condition
      Error in `path_sim()`:
      ! The generator for "x" has another variance than `model`: about 0.25, not 1.
      i Give `path_model()` the right one with `var`. A path from "x" is then the change for one unit of it.

