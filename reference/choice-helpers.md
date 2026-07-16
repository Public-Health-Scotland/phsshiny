# Choice generators

Convenience helpers that build named character vectors suitable for the
`choices` parameter of
[`phs_input_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select.md)
(and of the filter wrappers that extend it). Both helpers return the
familiar `c(label = value)` shape so the result can be passed straight
to any select constructor.

The two generators are
[`month_year_choices()`](https://public-health-scotland.github.io/phsshiny/reference/month_year_choices.md)
for month-by-month options and
[`quarter_choices()`](https://public-health-scotland.github.io/phsshiny/reference/quarter_choices.md)
for calendar or financial-year quarters.
