# Validate children collected from ... with actionable error messages

Validates a list of children collected from `...`, distinguishing two
failure modes:

- Named atomic child:

  The name and value are shown and the user is told that unrecognised
  argument names fall into `...`. A "Did you mean?" hint is added when a
  close match exists in `known_params`.

- Unnamed wrong-type child:

  The standard class-mismatch message is used, showing the position and
  actual class received.

## Usage

``` r
check_children(children, caller, valid_classes, known_params = NULL)
```

## Arguments

- children:

  A named list produced by `list(...)`.

- caller:

  Character. The calling function name, used in error messages.

- valid_classes:

  Character vector. Allowed S3 classes for child elements.

- known_params:

  Character vector or `NULL`. Named formal parameters of the calling
  function (excluding `...`), used for "Did you mean?" suggestions via
  approximate matching.

## Value

`children` invisibly if all pass, otherwise throws an error.
