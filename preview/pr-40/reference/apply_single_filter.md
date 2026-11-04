# Apply Single Filter to Data

Applies a single filter specification to a dataframe. Handles different
filter operators (==,

## Usage

``` r
apply_single_filter(df, filter_spec)
```

## Arguments

- df:

  Data frame to filter.

- filter_spec:

  List with elements: `id` (filter ID), `column` (column name),
  `operator` (filter operator), `value` (filter value).

## Value

Filtered data frame.
