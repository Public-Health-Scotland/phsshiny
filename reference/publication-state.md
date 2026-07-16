# Publication state files

phsshiny publications surface a group of governance / metadata YAML
files that live in the consumer-app project under the conventional
location `meta/`, sibling of `app.R`. Files are read once at app build
time, validated against a registered schema, and surfaced through the
framework (about pages, header meta-strip, captions, ...) so users don't
need to write any glue code.

Two files included:

- `meta/phs-app-history.yml`:

  App-version releases. Surfaced on about-app as a "Release history"
  table.

- `meta/phs-data-history.yml`:

  Data refreshes. Surfaced on about-data as an "Update history" table
  and drives the home-page header meta-strip (publication date, period
  covered, next update).

## Where these files live

Convention over configuration. State files must live under `meta/` at
the root of the consumer app (alongside `app.R`). Deployment pipelines,
CI scripts, and human reviewers all know exactly where to look without
per-file plumbing. Future files (e.g. `phs-data-quality.yml`,
`phs-data-methodology.yml`) will join them in the same directory.

For tests and unusual environments two escape hatches exist:

- Pass an explicit `path = ...` to any helper.

- Set `getOption("phsshiny.<schema>_file")` to redirect a single file
  without changing the working directory.

## Architecture

Every state file is described by a *schema* - a small object that knows
the file's filename, the YAML key under which entries live ("collection
key"), the field that uniquely identifies an entry ("entry key"), and
the required / optional fields per entry. Schemas register at package
load via `.onLoad` into an internal registry, and consumers never see
the schema layer directly. Adding a new file type later (e.g.
`phs-data-quality.yml`) is a single
[`register_state_schema()`](https://public-health-scotland.github.io/phsshiny/reference/register_state_schema.md)
call plus a thin CRUD wrapper - validation, path discovery, atomic
writes, sort order, and template generation are all inherited from the
generic helpers below.

## CRUD shape

Public helpers follow the CRUD verb convention so the API maps cleanly
onto deployment-pipeline scripts. The namespace includes:

- `phs_create_<thing>_release(...)`

- `phs_read_<thing>_history(path = NULL)` - list (newest first)

- `phs_read_<thing>_release(key, path = NULL)` - single entry by key
