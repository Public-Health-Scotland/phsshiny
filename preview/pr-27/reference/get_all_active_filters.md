# Get All Active Filter Keys (All Scopes)

Returns the `session$userData` keys for all active filters in scope
order: global -\> page -\> section. Used by filter bars to collect
parent-scope context when building modal header summaries.

## Usage

``` r
get_all_active_filters(session, page_id, section_id = NULL)
```

## Arguments

- session:

  Shiny session object.

- page_id:

  Character. The current page ID.

- section_id:

  Character or `NULL`. The current section ID. If `NULL`, section-scope
  keys are excluded.

## Value

Character vector of `session$userData` keys.
