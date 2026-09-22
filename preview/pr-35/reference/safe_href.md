# Keep an address only when its scheme is safe to follow

Returns `url` unchanged when it is a web address (http or https), a mail
or telephone address, or a relative address (starting with `/`, `#`,
`.`, or carrying no scheme at all). Returns `NULL` for anything else,
such as a `javascript:` or `data:` address, so the caller renders no
link rather than an unsafe one.

## Usage

``` r
safe_href(url)
```

## Arguments

- url:

  Character scalar or `NULL`.

## Value

`url`, or `NULL`.
