# Git Branch Utilities

Git Branch Utilities

## Usage

``` r
gitr_default_br()

gitr_current_br()

gitr_local_br()
```

## Value

`character(1)`. The name of the respective branch. For
`gitr_current_br()` `NULL` if there is no current branch, i.e. a
detached `HEAD`. `gitr_default_br()` is an error if it cannot determine
the default branch.

## Functions

- `gitr_default_br()`: gets the default "main" branch, typically either
  `master`, `main`, or `trunk`. The default of the remote,
  `origin/HEAD`, is used if it is set. Otherwise the first of those that
  exists locally, or in `origin` or `upstream`.

- `gitr_current_br()`: gets the *current* branch; `NULL` if `HEAD` is
  detached.

- `gitr_local_br()`: gets all the *local* branches.
