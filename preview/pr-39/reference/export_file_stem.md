# File name stem for a chart or table export (in development)

Replaces every character outside letters, digits, underscore and hyphen
with an underscore, so the name is safe on every operating system. The
server download handlers and the browser export share this rule, so a
chart's image and its data carry matching names.

## Usage

``` r
export_file_stem(title, fallback = "chart")
```

## Arguments

- title:

  Character or `NULL`. The component title.

- fallback:

  Character. The stem used when there is no title.

## Value

A single character string.
