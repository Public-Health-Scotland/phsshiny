# Publication state - app and data history

## What is publication state?

A PHS publication evolves on two independent rhythms:

- **Data updates** — the underlying data was refreshed (a new reporting
  period landed or a revision was applied to a previous one).
- **App releases** — the structure or functionality of the app changed
  (a new page, a styling refresh, changing filter behaviour).

These need to be handled separately so `phsshiny` splits into two YAML
state files that live next to your `app.R`:

    your-app/
    ├── app.R
    └── meta/
        ├── phs-app-history.yml      ← app / version releases
        └── phs-data-history.yml     ← data refreshes

Similar to the general metadata section, neither file is required. The
framework reads them at build time, and when present they feed:

- the home-page meta-strip (publication date, period covered, and next
  update, sourced from `phs-data-history.yml`)
- the about-app page’s release-history table (`phs-app-history.yml`)
- the about-data page’s update-history table (`phs-data-history.yml`)

## Format

Both files share the same shape: a top-level `schema_version` and an
array of entries. The framework reads them as a flat
reverse-chronological table.

### `meta/phs-app-history.yml`

``` yaml
schema_version: 1
releases:
  - version: "1.2.0"
    date: 2026-03-14
    notes: "Adds breakdown by HSCP."
  - version: "1.1.0"
    date: 2025-12-01
    notes: "New control panel."
```

### `meta/phs-data-history.yml`

``` yaml
schema_version: 1
updates:
  - date: 2026-01-01
    period_covered: "Q4 2025"
    next_update: 2026-04-01
    sources: [...]
    notes: "Provisional figures."
  - date: 2025-10-01
    period_covered: "Q3 2025"
    next_update: 2026-01-01
    sources: [...]
```

### Resolution rule

The “current” data release is the latest entry whose `date` is on or
before today. Future-dated entries are ignored on the home page, so you
can commit a “next quarter” entry ahead of time without leaking it into
the live meta-strip. The about-data history table shows every entry
regardless of date.

## Writing entries via the CRUD helpers

The YAML file is the stable, supported interface. You can always edit it
by hand, and that is the recommended path for now.

The programmatic helpers below are provisional. They still work, but
they are likely the first thing to need changed as metadata is
standardised, and their argument shapes are not yet guaranteed stable.
They are documented in the function reference under “Publication state”,
but treat this section as a preview rather than a settled API, and
prefer editing the YAML directly.

When you do use them, the helpers are usually faster than hand-editing.
They validate the entry, prevent duplicate dates, and write the file
atomically.

### App releases

``` r
library(phsshiny)

phs_create_app_release(
  version = "1.2.0",
  date    = "2026-01-01",
  notes   = "Adds breakdown by HSCP."
)
```

Read the whole history (newest first):

``` r
phs_read_app_history()
```

Look up a specific release:

``` r
phs_read_app_release("1.2.0")
```

### Data updates

``` r
phs_create_data_release(
  date           = "2026-01-01",
  period_covered = "Q4 2025",
  next_update    = "2026-04-01",
  sources        = c(...),
  notes          = "Provisional figures."
)
```

``` r
phs_read_data_history()
phs_read_data_release("2026-01-01")
```

### Where the files live

By default the helpers look for `meta/phs-app-history.yml` and
`meta/phs-data-history.yml` relative to the current working directory.
You can override this in three ways:

1.  Pass an explicit `path = "..."` argument (typically only in tests).
2.  Set `options(phsshiny.app_history_file = "...")` or
    `options(phsshiny.data_history_file = "...")` for a single session.
3.  Move both files together with the rest of the project — the helpers
    walk up from the working directory.

## Validation rules

Both schemas are validated at read time. Hard failures (the file is
rejected entirely) include:

- missing or unsupported `schema_version`
- missing or unparseable `date` field on an entry
- duplicate dates on data-history entries

Soft warnings (the file is accepted but a
[`warning()`](https://rdrr.io/r/base/warning.html) is emitted at build
time) include:

- a `next_update` date in the past
- a data-history file present without any past entries (the home-page
  meta-strip will be blank)

## Use from a CI pipeline

The helpers are designed for interactive use (humans pasting a new
entry) and for non-interactive use from CI (a release pipeline appending
an entry as part of a deploy). Common pattern:

``` r
# At the start of a deploy job
phs_create_app_release(
  version = Sys.getenv("RELEASE_VERSION"),
  date    = Sys.Date(),
  notes   = system("git log -1 --pretty=%s", intern = TRUE)
)
```

The function returns the full updated history as an invisible list, so
the CI step can also pipe the result into a notification.

## When to use, and when not to

Use the state files when:

- the app is a regulated publication (Accredited Official Statistics,
  Official Statistics) where a release log is part of the governance
  expectation
- the data updates on a recurring schedule and users need to know the
  latest period at a glance
- the app has any compliance audience that needs to inspect what changed
  and when

Skip them when:

- the app is a one-off internal MI tool with no governance needs
- you are still in development and don’t yet want the about pages to
  carry history

The framework does not require either file to be present — the about
pages render their other sections normally, and the meta-strip falls
back to `metadata$publication_date` and similar fields when the YAML is
missing.
