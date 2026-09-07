# List registered slots

Returns the slot registry, optionally filtered by scope. Used internally
by helpers that need to enumerate active selections (e.g. for building
filter descriptions, future URL serialisation, or drill-downs).

## Usage

``` r
phs_list_slots(scope = NULL, session = shiny::getDefaultReactiveDomain())
```

## Arguments

- scope:

  Optional. \`"global"\`, \`"page"\`, or \`"component"\` to filter.

- session:

  A Shiny session.

## Value

A named list of slot metadata entries.
