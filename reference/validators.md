# Input Validation Utilities

Functions for validating inputs to functions. These validators provide
consistent error messages and type checking across the package.

## Details

Each validator checks the type and properties of the input value, and
throws an error if the value is invalid. Validators include:

- [`validate_string()`](https://public-health-scotland.github.io/phsshiny/reference/validate_string.md):
  Checks if input is a non-empty character string.

- [`validate_logical()`](https://public-health-scotland.github.io/phsshiny/reference/validate_logical.md):
  Checks if input is a single logical value (TRUE/FALSE).

- [`validate_numeric()`](https://public-health-scotland.github.io/phsshiny/reference/validate_numeric.md):
  Checks if input is a single numeric value, optionally within a
  specified range.

- [`validate_date()`](https://public-health-scotland.github.io/phsshiny/reference/validate_date.md):
  Checks if input is a Date or a character string that can be parsed as
  a date.

- [`validate_list()`](https://public-health-scotland.github.io/phsshiny/reference/validate_list.md):
  Checks if input is a list, optionally containing required named
  elements.

- [`validate_choice()`](https://public-health-scotland.github.io/phsshiny/reference/validate_choice.md):
  Checks if input is one of a set of allowed values.

- [`validate_data_frame()`](https://public-health-scotland.github.io/phsshiny/reference/validate_data_frame.md):
  Checks if input is a data frame with required columns and minimum
  rows.

- [`validate_file_path()`](https://public-health-scotland.github.io/phsshiny/reference/validate_file_path.md):
  Checks if input is a valid file path, optionally requiring existence
  and specific extensions.

- [`validate_color()`](https://public-health-scotland.github.io/phsshiny/reference/validate_color.md):
  Checks if input is a valid colour string (hex or named).

- [`validate_css_class()`](https://public-health-scotland.github.io/phsshiny/reference/validate_css_class.md):
  Checks if input is a valid CSS class string (one or more classes
  separated by spaces).

- [`validate_html_id()`](https://public-health-scotland.github.io/phsshiny/reference/validate_html_id.md):
  Checks if input is a valid HTML ID string.

- [`validate_url()`](https://public-health-scotland.github.io/phsshiny/reference/validate_url.md):
  Checks if input is a valid URL string.

- [`validate_function()`](https://public-health-scotland.github.io/phsshiny/reference/validate_function.md):
  Checks if input is a function.
