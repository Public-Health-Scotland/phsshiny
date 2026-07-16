# Package index

## Application builders

Top-level entry points that assemble a complete Shiny app from content
descriptors. The official-statistics wrappers fix the publication type
and add the matching accreditation mark.

- [`phs_app()`](https://public-health-scotland.github.io/phsshiny/reference/phs_app.md)
  : Create a general PHS application
- [`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md)
  : Create a PHS application for a publication
- [`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md)
  : Create a PHS data explorer application

### Publication subtypes

- [`phs_publication_subtypes`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication_subtypes.md)
  : Publication subtypes
- [`phs_accredited_official_stats()`](https://public-health-scotland.github.io/phsshiny/reference/phs_accredited_official_stats.md)
  : Accredited official statistics application
- [`phs_official_stats()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats.md)
  : Official statistics application
- [`phs_official_stats_in_dev()`](https://public-health-scotland.github.io/phsshiny/reference/phs_official_stats_in_dev.md)
  : Official statistics in development application

## Pages and navigation

Structure an app into topics, pages, and dashboards, and move between
them.

- [`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md)
  : Create a topic descriptor (subpage group)
- [`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md)
  : Create a page descriptor
- [`phs_home_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_home_page.md)
  : Create a home page descriptor
- [`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md)
  : Create a dashboard page descriptor
- [`phs_internal_link()`](https://public-health-scotland.github.io/phsshiny/reference/phs_internal_link.md)
  : Create an internal navigation link

## Layout and content descriptors

Declarative content blocks placed inside pages.

- [`phs_section()`](https://public-health-scotland.github.io/phsshiny/reference/phs_section.md)
  : Create a section descriptor
- [`phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/phs_kpi.md)
  : Create a KPI / value box descriptor
- [`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md)
  : Create a chart / visualisation descriptor
- [`phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_table.md)
  : Create a data table descriptor
- [`phs_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_text.md)
  : Create a text / Markdown content descriptor
- [`phs_banner()`](https://public-health-scotland.github.io/phsshiny/reference/phs_banner.md)
  : PHS application banner

## Filters and controls

Declarative control descriptors. Each constructor matches one UI
pattern, so pick the variant that fits your data.

- [`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)
  : Create a control / filter panel descriptor

- [`phs_filter_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_custom.md)
  : Custom filter

- [`phs_filter_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range.md)
  : Range filter

- [`phs_filter_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_range_date.md)
  : Date range filter

- [`phs_filter_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select.md)
  : Select filter

- [`phs_filter_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_scoped.md)
  : Scoped (compound) select filter

- [`phs_filter_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_search.md)
  : Search-first select filter (type-ahead combobox)

- [`phs_filter_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_filter_select_tree.md)
  : Tree-select filter (hierarchical)

- [`phs_tree_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_tree_group.md)
  : Labelled, non-selectable heading inside a tree-select

- [`phs_scoped_lookup()`](https://public-health-scotland.github.io/phsshiny/reference/phs_scoped_lookup.md)
  :

  Long-format lookup spec for `phs_filter_select_scoped`

- [`phs_switch()`](https://public-health-scotland.github.io/phsshiny/reference/phs_switch.md)
  : Switch control

## Input primitives

Inert input descriptors shared by control panels and forms.

- [`core-inputs`](https://public-health-scotland.github.io/phsshiny/reference/core-inputs.md)
  : Core input descriptors
- [`phs_input_checkbox()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_checkbox.md)
  : Single checkbox
- [`phs_input_checkbox_group()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_checkbox_group.md)
  : Checkbox group
- [`phs_input_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_date.md)
  : Single date input
- [`phs_input_number()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_number.md)
  : Numeric input
- [`phs_input_range()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_range.md)
  : Numeric range slider
- [`phs_input_range_date()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_range_date.md)
  : Date range input
- [`phs_input_select()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select.md)
  : Select (dropdown) input
- [`phs_input_select_scoped()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_scoped.md)
  : Level + value scope form input (compound select)
- [`phs_input_select_search()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_search.md)
  : Search-first select form input (type-ahead combobox)
- [`phs_input_select_tree()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_select_tree.md)
  : Tree-select form input (hierarchical)
- [`phs_input_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_text.md)
  : Text input
- [`phs_input_textarea()`](https://public-health-scotland.github.io/phsshiny/reference/phs_input_textarea.md)
  : Textarea input
- [`phs_composite_input()`](https://public-health-scotland.github.io/phsshiny/reference/phs_composite_input.md)
  : Composite input

## Choice helpers

Generate time-period choice vectors for select inputs.

- [`choice-helpers`](https://public-health-scotland.github.io/phsshiny/reference/choice-helpers.md)
  : Choice generators
- [`month_year_choices()`](https://public-health-scotland.github.io/phsshiny/reference/month_year_choices.md)
  : Month-year choices
- [`quarter_choices()`](https://public-health-scotland.github.io/phsshiny/reference/quarter_choices.md)
  : Quarter choices

## Validation rules

Composable client-side validation rules for inputs and forms.

- [`required()`](https://public-health-scotland.github.io/phsshiny/reference/required.md)
  : Required field rule
- [`max_length()`](https://public-health-scotland.github.io/phsshiny/reference/max_length.md)
  : Maximum length rule
- [`min_length()`](https://public-health-scotland.github.io/phsshiny/reference/min_length.md)
  : Minimum length rule
- [`max_value()`](https://public-health-scotland.github.io/phsshiny/reference/max_value.md)
  : Maximum value rule
- [`min_value()`](https://public-health-scotland.github.io/phsshiny/reference/min_value.md)
  : Minimum value rule
- [`pattern()`](https://public-health-scotland.github.io/phsshiny/reference/pattern.md)
  : Pattern match rule
- [`email()`](https://public-health-scotland.github.io/phsshiny/reference/email.md)
  : Email format rule
- [`url_rule()`](https://public-health-scotland.github.io/phsshiny/reference/url_rule.md)
  : URL format rule
- [`custom()`](https://public-health-scotland.github.io/phsshiny/reference/custom.md)
  : Custom validation rule

## Theming

The PHS theme is applied automatically by the app builders. This section
covers working with the theme system for content.

- [`phs_theme_aware_img()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme_aware_img.md)
  : Theme-aware image for light/dark mode

## Custom and advanced components

For non-standard requirements only. Most apps use the declarative
descriptors above. Reach for these when you write your own UI or server
logic and need to read filter or switch state inside it.

- [`phs_custom()`](https://public-health-scotland.github.io/phsshiny/reference/phs_custom.md)
  : Create a custom UI escape hatch

### Adding interactivity

- [`get_active_filters()`](https://public-health-scotland.github.io/phsshiny/reference/get_active_filters.md)
  : Get active filter values
- [`get_switch_value()`](https://public-health-scotland.github.io/phsshiny/reference/get_switch_value.md)
  : Read a switch control value
- [`phs_get_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_data.md)
  : Get filtered data reactive for custom components
- [`phs_require_data()`](https://public-health-scotland.github.io/phsshiny/reference/phs_require_data.md)
  : Require non-empty data inside a reactive

### Navigation interface

- [`phs_navigate()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate.md)
  : Programmatic navigation
- [`phs_navigate_back()`](https://public-health-scotland.github.io/phsshiny/reference/phs_navigate_back.md)
  : Navigate back

## Developer reference

Internal extension points for those developing or extending phsshiny.
These support the declarative model and are not part of the app-producer
surface. Listed here for contributors.

- [`materialise()`](https://public-health-scotland.github.io/phsshiny/reference/materialise.md)
  : Materialise the content descriptors

### Configuration

- [`phs_config()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config.md)
  : Load PHS application configuration
- [`phs_config_get()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config_get.md)
  : Get a configuration value by key
- [`phs_config_set()`](https://public-health-scotland.github.io/phsshiny/reference/phs_config_set.md)
  : Set a configuration value

### Interactivity

- [`phs_read_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_read_selection.md)
  : Read the current value of a selection slot
- [`phs_set_selection()`](https://public-health-scotland.github.io/phsshiny/reference/phs_set_selection.md)
  : Set the value of a selection slot
- [`phs_on_selection_change()`](https://public-health-scotland.github.io/phsshiny/reference/phs_on_selection_change.md)
  : Subscribe to changes in a selection slot

### Styling

- [`generate_brand_yaml()`](https://public-health-scotland.github.io/phsshiny/reference/generate_brand_yaml.md)
  : Generate brand YAML from SCSS source file
- [`phs_theme()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme.md)
  : Create a PHS-branded Bootstrap theme
- [`phs_theme_mode_selector()`](https://public-health-scotland.github.io/phsshiny/reference/phs_theme_mode_selector.md)
  : Theme mode selector UI
- [`phs_get_theme_mode()`](https://public-health-scotland.github.io/phsshiny/reference/phs_get_theme_mode.md)
  : Get the current theme mode
