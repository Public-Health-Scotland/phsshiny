# Form validation rules

Validation for form inputs is declared as a named list on the input's
`rules` argument. Each name is a rule, and each value is either the
setting for that rule or a list carrying a custom message or a
condition.

    phs_input_text("Postcode", rules = list(required = TRUE, min_length = 5))

Rules are inert. They are evaluated by the form system in the browser
for immediate feedback, and again on the server (authoritative).

## Supported rules

Every rule the package supports is listed here. Nothing else is
accepted, and an unknown rule name is an error naming the rule and
listing the valid set.

|              |                    |                 |                               |
|--------------|--------------------|-----------------|-------------------------------|
| **Rule**     | **Value**          | **In browser**  | **Default message**           |
| `required`   | `TRUE` or `FALSE`  | yes             | This field is required        |
| `min_length` | whole number       | yes             | Must be at least n characters |
| `max_length` | whole number       | yes             | Must be at most n characters  |
| `pattern`    | regular expression | yes             | Invalid format                |
| `email`      | `TRUE` or `FALSE`  | yes             | Must be a valid email address |
| `url`        | `TRUE` or `FALSE`  | yes             | Must be a valid URL           |
| `min_value`  | number             | yes             | Must be at least n            |
| `max_value`  | number             | yes             | Must be at most n             |
| `custom`     | function           | no, server only | supplied by the function      |

Setting a `TRUE` or `FALSE` rule to `FALSE` removes it, so a rule can be
switched off without restructuring the list.

## Two ways to write a rule

The short form gives the rule its setting and uses the default message.

    rules = list(required = TRUE, min_length = 3, pattern = "^[A-Z]")

The long form is a list, used when a custom message or a condition is
needed. It takes `value`, `message` and `when`, all optional except
`value` for rules that need one.

    rules = list(
      required = list(message = "Enter a postcode"),
      pattern  = list(value = "^[A-Z]{1,2}[0-9]", message = "Not a postcode")
    )

The two forms can be mixed in one list.

## Conditional rules

Any rule accepts `when`, a function receiving the named list of all form
values. The rule applies only when that function returns `TRUE`.

    rules = list(
      required = list(
        when = function(all_values) all_values$type == "external"
      )
    )

A rule carrying `when` is checked on the server only, because the
browser does not have the other field values at the time it checks.

## Custom rules

`custom` takes a function of `value` and `all_values`. It returns `NULL`
when the value is acceptable, or the error message to show.

    rules = list(
      custom = function(value, all_values) {
        if (nchar(value) > 0 && !grepl("^[A-Z]", value)) {
          "Must start with a capital letter"
        }
      }
    )

## Order

Rules are checked in the order written, and the first failure is the
message shown. Putting `required` first gives the clearest message for
an empty field.

## Examples

``` r
phs_input_text("Name", rules = list(required = TRUE, max_length = 100))
#> $id
#> [1] "name"
#> 
#> $label
#> [1] "Name"
#> 
#> $value
#> [1] ""
#> 
#> $placeholder
#> NULL
#> 
#> $rules
#> $rules[[1]]
#> $type
#> [1] "required"
#> 
#> $value
#> NULL
#> 
#> $message
#> [1] "This field is required"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> $rules[[2]]
#> $type
#> [1] "max_length"
#> 
#> $value
#> [1] 100
#> 
#> $message
#> [1] "Must be at most 100 characters"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> 
#> $help_text
#> NULL
#> 
#> $width
#> NULL
#> 
#> $visible_when
#> NULL
#> 
#> $input_type
#> [1] "text"
#> 
#> attr(,"class")
#> [1] "phs_input_text" "phs_input"     

phs_input_number("Age", rules = list(min_value = 0, max_value = 120))
#> $id
#> [1] "age"
#> 
#> $label
#> [1] "Age"
#> 
#> $value
#> NULL
#> 
#> $min
#> NULL
#> 
#> $max
#> NULL
#> 
#> $step
#> [1] 1
#> 
#> $rules
#> $rules[[1]]
#> $type
#> [1] "min_value"
#> 
#> $value
#> [1] 0
#> 
#> $message
#> [1] "Must be at least 0"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> $rules[[2]]
#> $type
#> [1] "max_value"
#> 
#> $value
#> [1] 120
#> 
#> $message
#> [1] "Must be at most 120"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> 
#> $help_text
#> NULL
#> 
#> $width
#> NULL
#> 
#> $visible_when
#> NULL
#> 
#> $input_type
#> [1] "number"
#> 
#> attr(,"class")
#> [1] "phs_input_number" "phs_input"       

phs_input_text(
  "Postcode",
  rules = list(
    required = list(message = "Enter a postcode"),
    pattern  = list(value = "^[A-Z]{1,2}[0-9]", message = "Not a postcode")
  )
)
#> $id
#> [1] "postcode"
#> 
#> $label
#> [1] "Postcode"
#> 
#> $value
#> [1] ""
#> 
#> $placeholder
#> NULL
#> 
#> $rules
#> $rules[[1]]
#> $type
#> [1] "required"
#> 
#> $value
#> NULL
#> 
#> $message
#> [1] "Enter a postcode"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> $rules[[2]]
#> $type
#> [1] "pattern"
#> 
#> $value
#> [1] "^[A-Z]{1,2}[0-9]"
#> 
#> $message
#> [1] "Not a postcode"
#> 
#> $when
#> NULL
#> 
#> attr(,"class")
#> [1] "phs_form_rule"
#> 
#> 
#> $help_text
#> NULL
#> 
#> $width
#> NULL
#> 
#> $visible_when
#> NULL
#> 
#> $input_type
#> [1] "text"
#> 
#> attr(,"class")
#> [1] "phs_input_text" "phs_input"     
```
