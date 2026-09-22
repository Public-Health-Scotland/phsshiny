# Parse YAML text into a state-collection list

Wraps
[`yaml::yaml.load`](https://yaml.r-lib.org/reference/yaml.load.html) so
callers receive a normalised list rather than YAML's mixed list/vector
output. NULL on empty input.

## Usage

``` r
parse_state_yaml(text)
```

## Arguments

- text:

  Character (potentially multi-line) YAML body.
