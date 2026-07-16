# Form validation rules

Declarative validation rule constructors for form inputs. Rules are
inert list objects that describe validation constraints. They are
evaluated by the form system both client-side (for immediate feedback)
and server-side (for authoritative validation).

## Rule types

- **required** - the field must have a non-empty value

- **max_length** - maximum character count

- **min_length** - minimum character count

- **pattern** - regex pattern match

- **email** - valid email format

- **url** - valid URL format

- **min_value** - minimum numeric value

- **max_value** - maximum numeric value

- **custom** - arbitrary validation function

## Conditional rules

Rules can be made conditional using the `when` parameter:

    required(when = function(all_values) all_values$type == "external")
