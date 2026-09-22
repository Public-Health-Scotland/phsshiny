# The disconnect banner and its words

An empty alert region, and a template holding what goes into it when the
connection drops. The region is on the page from the start because
assistive technology announces an alert when content arrives in it, and
a region added at the moment of disconnection is not reliably announced.
The words sit in the page rather than in the script, so they are read
and changed alongside the rest of the package's text.

The template also holds the note shown on a frozen control panel and the
message shown on a placeholder that can no longer load.

## Usage

``` r
phs_disconnect_ui()
```

## Value

An
[`htmltools::tagList`](https://rstudio.github.io/htmltools/reference/tagList.html).
