# Check an application before it is deployed

Answers what an application declares, what carries a contract, and what
cannot be reached, without starting it. This is what a deployment
pipeline calls, and it is the reason a deployed application can stay
silent about a contract mismatch. The question was asked and answered
before anyone read a page.

With `read_data = FALSE`, the default, no rows are read and no function
or pin origin is called. A declared file must still exist when the
application is built, because the build stops and names the dataset when
one does not, so the check runs where the data files are present. With
`read_data = TRUE` every declared dataset is read and compared against
its contract.

## Usage

``` r
phs_check_app(app, read_data = FALSE, stop_on = NULL)
```

## Arguments

- app:

  An application built by
  [`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md)
  or one of the templates.

- read_data:

  Logical. Read each declared dataset and check it against its contract.
  Default `FALSE`.

- stop_on:

  Character or `NULL`. A severity, one of `"note"`, `"warning"` or
  `"error"`. When any finding reaches it, the function stops, which
  fails the script that called it. Default `NULL`, meaning the findings
  are returned whatever they say.

## Value

A list of findings with the class `phs_app_findings`, each a list of
`severity`, `message` and `dataset`.

## See also

[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md),
which declares the datasets this function reports on, and
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md),
the comparison behind every finding `read_data = TRUE` produces.

## Examples

``` r
app <- phs_app(
  title = "Example",
  home_page = phs_home_page(phs_text("Hello"))
)
phs_check_app(app)
#> phs_check_app(): 0 error(s), 0 warning(s), 3 note(s).
#>   [note] 0 dataset(s) declared, 0 carrying a contract.
#>   [note] 0 data component(s), 0 holding a declaration and 0 holding data directly.
#>   [note] 0 custom component(s), which the framework cannot describe.
```
