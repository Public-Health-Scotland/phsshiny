# Slugify a title (in development)

Lower-cases a human-readable title and reduces it to a deterministic
slug containing only `[a-z0-9-]`: whitespace and underscores become
hyphens, every other character is stripped, runs of hyphens collapse,
and leading/trailing hyphens are trimmed. The restricted alphabet is
what makes a slug safe to use as both an element id and a URL segment.

## Usage

``` r
nav_slug(title)
```

## Arguments

- title:

  Character. The human-readable title to slugify.

## Value

Character string. A slug like `"vaccination-uptake"`, or `"page"` when
the title has no characters left once stripping is done (e.g. it was
empty, or made up entirely of punctuation).
