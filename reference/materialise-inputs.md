# Materialise core input descriptors

S3 methods that convert `phs_input_*` descriptors into Shiny UI tags.
Each method returns a `list(ui, server)` pair, matching the contract of
every other
[`materialise()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md)
method in phsshiny.

Core inputs do not produce server-side observers themselves - they are
passive controls with no validation, conditional visibility, or
cross-field logic. The `server` slot is therefore `NULL` for every core
input. Consumers (forms, filters) attach their own observers around the
materialised UI using the descriptor id.
