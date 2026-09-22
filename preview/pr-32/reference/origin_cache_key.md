# Cache key for a declaration's origin

A file keys on its path, modification time and size, so an edited file
is read again and an unchanged one is not. A function keys on the
declaration id, so it runs once per process. A pin keys on board, name
and resolved version. A frame is already in memory and has no key.

Those parts are hashed into a single lowercase alphanumeric string,
because the store only accepts keys of that shape and a file path
carries characters it rejects.

Where the filesystem records modification time in whole seconds, a
replacement file of the same size written within the same second keys
the same way, and the stored copy is returned instead.

## Usage

``` r
origin_cache_key(declaration)
```

## Arguments

- declaration:

  A `phs_data` object.

## Value

A single string, or `NULL` for a frame origin.
