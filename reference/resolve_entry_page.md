# Resolve the page a session opened on

Turns the URL hash a browser session started with into the id of the
page it names, using the route registry that
[`build_route_registry()`](https://code.publichealthscotland.scot/phsshiny/reference/build_route_registry.md)
built. The hash carries the page's route (the readable path shown in the
address bar), which may differ from its id, so the lookup goes through
the registry rather than treating the path as the id. A route that is
not in the registry, a hash in any other shape, or no hash at all
resolves to the first page, which is the tab the page shows before
anything else runs.

The client does the same resolution in `phs-router.js` to switch the tab
before Shiny binds its outputs. This copy exists so the server can
confirm the choice from the same hash and correct the tab when the
client did not switch it.

## Usage

``` r
resolve_entry_page(hash, registry)
```

## Arguments

- hash:

  Character. The value of `session$clientData$url_hash_initial`, or
  `NULL`.

- registry:

  Named list, `page_id -> route`, in navigation order with the first
  page first.

## Value

A single page id, or `NULL` when the registry is empty.
