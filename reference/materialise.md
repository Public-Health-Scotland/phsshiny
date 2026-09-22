# Materialise the content descriptors

S3 generic and methods that convert content descriptor objects into
Shiny UI elements and server functions. This is the bridge between the
declarative content descriptors (Layer 2) and the rendered Shiny
application (Layer 4).

Every method returns through
[`materialised()`](https://code.publichealthscotland.scot/phsshiny/reference/materialised.md),
which defines the shape:

- ui:

  A Shiny UI element (htmltools tag, tagList, or bslib component).

- server:

  A function with signature `function(input, output, session)`, or
  `NULL` if no server logic is needed.

- page_id, route:

  Only for descriptors that become a navigable page.
  [`build_app_core()`](https://code.publichealthscotland.scot/phsshiny/reference/build_app_core.md)
  reads these to build the route registry. Absent for every other
  descriptor.

## Usage

``` r
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# Default S3 method
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_custom'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_kpi_data'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_kpi_static'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_table'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_chart'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_text'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_text_file'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_filter_select'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_filter_select_scoped'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_filter_range'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_filter_range_date'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_filter_custom'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_switch'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_dashboard'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_form'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_composite_input'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_form_section'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_form_step'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_form_actions'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_text'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_textarea'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_number'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_checkbox'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_checkbox_group'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_select'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_select_scoped'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_date'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_range_date'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_input_range'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_section'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_page'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_topic'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)

# S3 method for class 'phs_control_panel'
materialise(x, ns = shiny::NS(NULL), context = list(), ...)
```

## Arguments

- x:

  A content descriptor object inheriting from `"phs_content"`.

- ns:

  A Shiny namespace function (from
  [`shiny::NS()`](https://rdrr.io/pkg/shiny/man/NS.html)). Used for
  module-level ID isolation.

- context:

  Named list. Positional context for ID generation: `page_index`,
  `section_index`, `item_index`, `config`.

- ...:

  Additional arguments passed to methods.

## Value

A list with `$ui` and `$server`, plus `$page_id` and `$route` for
page-like descriptors.
