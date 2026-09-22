# Split a yaml value from its trailing comment, respecting quotes

A value that starts with a double or single quote mark runs up to the
next occurrence of that same mark, since this file never escapes a quote
inside a quoted value. A `#` inside that span is part of the value, not
the start of a comment. A value that does not start with a quote mark
splits at the first `#`.

## Usage

``` r
split_value_and_comment(rest)
```

## Arguments

- rest:

  The text of a yaml line after `key: `.

## Value

A list with `value` and `trailing` (the comment text, or `""` when there
is none).
