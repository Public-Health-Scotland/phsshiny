# Build the home-header meta-strip

Renders the labelled row of publication date / period covered / next
update. Each entry is hidden when its value is empty so the strip
degrades gracefully when only some fields are supplied.

Resolution order, per field:

1.  `current_data_release` (resolved from `meta/phs-data-history.yml` -
    the latest entry whose date is on-or-before today; see
    `resolve_current_data_release`).

2.  `meta` (the descriptor's `metadata` list).

The state-file value wins when both are present so consumers can commit
a YAML refresh without touching the descriptor's metadata on every
release. Apps that have no state file fall back to the
`metadata$publication_date` / `period_covered` / `next_update` fields.

Field mapping (state-file -\> meta):

|                                       |                         |
|---------------------------------------|-------------------------|
| `current_data_release$date`           | `meta$publication_date` |
| `current_data_release$period_covered` | `meta$period_covered`   |
| `current_data_release$next_update`    | `meta$next_update`      |

## Usage

``` r
build_header_meta_strip(meta, current_data_release = NULL)
```

## Arguments

- meta:

  Named list. App-level metadata (typically `context$app_meta`).

- current_data_release:

  Named list or `NULL`. The current data-release entry, typically
  `context$current_data_release`.
