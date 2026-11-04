# Name a pinned dataset as a data origin

Points
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
at a pin on a pins board. The pin is read once per process at its
resolved version, never at a floating name, so two sessions cannot show
two editions of one publication. Requires the pins package when the
application runs.

A character `board` is taken as a folder board, the arrangement most
deployments start from. Pass a board object for anything else.

## Usage

``` r
phs_pin_source(board, name, version = NULL)
```

## Arguments

- board:

  A pins board, or the path of a folder board.

- name:

  Character. The pin name.

- version:

  Character or `NULL`. A specific version. With `NULL` the newest
  version at first read is fixed for the process.

## Value

An object of class `phs_pin_source`.

## See also

Other data:
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
