#' Content Descriptors
#'
#' @description
#' Functions for defining application content declaratively. These are used as
#' constructors to describe pages, sections, KPIs, tables, charts, and text
#' blocks. The framework then materialises them into Shiny UI and server code
#' automatically.
#'
#' Content descriptors are inert S3 objects (plain lists with a class). They
#' carry no Shiny dependencies and can be created, inspected, and tested
#' without a running Shiny session.
#'
#' @section Hierarchy:
#' \itemize{
#'   \item \strong{phs_page} - A top-level navigation tab in publication-mode
#'     apps. Stacks sections vertically in a single reading column. Can
#'     optionally have a \code{phs_control_panel}.
#'   \item \strong{phs_dashboard} - A sibling of \code{phs_page} for
#'     data-explorer apps. Places sections on a 12-column CSS grid where
#'     each section's \code{width} controls how many columns it spans. See
#'     \code{\link{phs_dashboard}()}.
#'   \item \strong{phs_topic} - Groups multiple pages or dashboards under
#'     a single navbar dropdown.
#'   \item \strong{phs_control_panel} - An always-visible control bar containing
#'     filter and switch descriptors (see \code{\link{phs_filter_select}},
#'     \code{\link{phs_switch}}).
#'   \item \strong{phs_section} - A titled group within a page or dashboard.
#'     Controls how its children flow (\code{"rows"}, \code{"columns"},
#'     \code{"grid"}). When inside a \code{phs_dashboard}, also controls its
#'     own width on the dashboard grid via \code{width}.
#'   \item \strong{phs_kpi} - A key performance indicator / value box.
#'   \item \strong{phs_table} - A data table (rendered via DT).
#'   \item \strong{phs_chart} - A chart or visualisation.
#'   \item \strong{phs_text} - A block of Markdown text.
#'   \item \strong{phs_custom} - An escape hatch for arbitrary Shiny UI.
#' }
#'
#' @name content-descriptors
#' @keywords internal
NULL


# ==============================================================================
# phs_page
# ==============================================================================

#' Create a page descriptor
#'
#' @description
#' Defines a top-level navigation tab in a PHS application. Each page appears
#' as a tab in the navbar and contains one or more content descriptors
#' (typically \code{phs_section} objects).
#'
#' @param title Character. Page title displayed in the navigation tab.
#' @param ... Content descriptors (\code{phs_section}, \code{phs_table},
#'   \code{phs_kpi}, etc.) to include on this page. Each must inherit from
#'   \code{"phs_content"}.
#' @param icon Character or \code{NULL}. A \pkg{bsicons} icon name for the
#'   navigation tab (e.g., \code{"house"}, \code{"bar-chart"}).
#'   Default: \code{NULL}.
#' @param id Character or \code{NULL}. A custom identifier for the page.
#'   Auto-generated from position if \code{NULL}. Must be a valid HTML ID.
#'   Default: \code{NULL}.
#' @param subtitle Character or \code{NULL}. Optional short context line
#'   rendered below the page H1 in the per-page header. Used sparingly to
#'   give a page extra framing (e.g. "Quarterly admissions view") that
#'   doesn't fit in the page title alone. Default: \code{NULL} (no subtitle).
#' @param controls Either a \code{\link{phs_control_panel}()} descriptor,
#'   \code{NULL} (default), or \code{FALSE}. The default (\code{NULL}) renders
#'   an implicit control panel iff the app declares \code{global_controls},
#'   so that app-level filters always have UI to manage them. Pages that
#'   contribute their own filters should pass an explicit
#'   \code{phs_control_panel()}. Pass \code{FALSE} to suppress the panel on
#'   this page even when global filters exist; a warning is emitted if data
#'   components would still be affected by those hidden filters.
#' @param toc Logical. When \code{TRUE}, renders a sticky contents list on
#'   the left listing every top-level \code{\link{phs_section}} with a
#'   non-empty title. Each link scrolls to the corresponding section anchor
#'   and the active section is highlighted. The contents list keeps its own
#'   column only on the widest screens, and below that opens as an
#'   "On this page" button disclosure above the main content, so a page can
#'   also carry a filter sidebar without the two crowding each other. Nested
#'   sections (sub-sections within a section) are not included in the TOC.
#'   Default: \code{FALSE}.
#'
#' @return An object of class \code{c("phs_page", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' phs_page("Summary",
#'   phs_section(
#'     "Key Findings",
#'     phs_kpi(title = "Cases", value = 1234)
#'   ),
#'   icon = "house"
#' )
#'
#' # Page with filter panel
#' phs_page("Dashboard",
#'   controls = phs_control_panel(
#'     phs_filter_select("board",
#'       column = "Board", label = "NHS Board",
#'       choices = c("Borders", "Fife")
#'     )
#'   ),
#'   phs_section(
#'     "Filtered Data",
#'     phs_table(data) # Automatically filtered
#'   ),
#'   icon = "speedometer2"
#' )
#' }
#'
#' @seealso \code{\link{phs_control_panel}()}, \code{\link{phs_section}()}, \code{\link{phs_app}()}
#'
#' @family pages
#' @export
phs_page <- function(title, ..., icon = NULL, id = NULL, subtitle = NULL,
                     controls = NULL, toc = FALSE) {
  validate_string(title, "title")
  validate_string(icon, "icon", allow_null = TRUE)
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_logical(toc, "toc")
  if (!is.null(id)) {
    validate_html_id(id, "id")
  }

  # Validate controls: NULL (smart default), FALSE (opt out), or a descriptor.
  # Smart default: a panel is rendered iff the app declares `global_controls`
  # OR the page supplies its own items via `phs_control_panel(...)`. Pass
  # `controls = FALSE` to suppress the panel even when globals are declared.
  if (!is.null(controls) && !isFALSE(controls) &&
    !inherits(controls, "phs_control_panel")) {
    assert_that(
      FALSE,
      sprintf(
        "controls must be NULL, FALSE, or a phs_control_panel() descriptor, not '%s'",
        paste(class(controls), collapse = "/")
      )
    )
  }

  children <- list(...)
  validate_content_children(children, sprintf("page '%s'", title))

  structure(
    list(
      title    = title,
      children = children,
      icon     = icon,
      id       = id,
      subtitle = subtitle,
      controls = controls,
      toc      = isTRUE(toc)
    ),
    class = c("phs_page", "phs_content")
  )
}


# ==============================================================================
# phs_topic
# ==============================================================================

#' Create a topic descriptor (subpage group)
#'
#' @description
#' Groups multiple pages under a single navbar dropdown menu. Use topics to
#' organise related pages without cluttering the main navigation bar.
#'
#' @param title Character. Topic label shown in the navbar dropdown.
#' @param ... One or more \code{\link{phs_page}()} descriptors. These
#'   become the sub-items in the dropdown menu.
#' @param icon Character or \code{NULL}. A
#'   \href{https://icons.getbootstrap.com/}{Bootstrap Icon} name shown
#'   next to the dropdown label. Optional.
#' @param id Character or \code{NULL}. Custom navigation ID. If
#'   \code{NULL}, one is generated from \code{title}.
#'
#' @return An S3 object of class \code{c("phs_topic", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' phs_topic("Vaccination Uptake",
#'   icon = "shield-plus",
#'   phs_page(
#'     "MMR",
#'     phs_section("Overview", phs_kpi(title = "Uptake", value = "94.2%"))
#'   ),
#'   phs_page(
#'     "Flu",
#'     phs_section("Overview", phs_kpi(title = "Uptake", value = "72.1%"))
#'   )
#' )
#' }
#'
#' @seealso \code{\link{phs_page}()}, \code{\link{phs_app}()}
#'
#' @family pages
#' @export
phs_topic <- function(title, ..., icon = NULL, id = NULL) {
  validate_string(title, "title")
  validate_string(icon, "icon", allow_null = TRUE)
  if (!is.null(id)) {
    validate_html_id(id, "id")
  }

  children <- list(...)

  assert_that(
    length(children) > 0,
    "phs_topic() requires at least one phs_page() child."
  )

  for (i in seq_along(children)) {
    assert_that(
      inherits(children[[i]], "phs_page") ||
        inherits(children[[i]], "phs_dashboard"),
      sprintf(
        paste0(
          "Item %d in topic '%s' must be a phs_page() or ",
          "phs_dashboard(), not '%s'."
        ),
        i, title, paste(class(children[[i]]), collapse = "/")
      )
    )
  }

  structure(
    list(
      title = title,
      children = children,
      icon = icon,
      id = id
    ),
    class = c("phs_topic", "phs_content")
  )
}


# ==============================================================================
# phs_home_page
# ==============================================================================

#' Create a home page descriptor
#'
#' @description
#' Convenience constructor for the application's landing page. Equivalent
#' to \code{phs_page("Home", ..., id = "home", icon = "house")} but
#' ensures a consistent ID and icon across all PHS applications.
#'
#' Publications (\code{\link{phs_publication}()}) require a home page.
#' Data explorers (\code{\link{phs_data_explorer}()}) treat it as optional.
#'
#' @param ... Content descriptors (\code{phs_section}, \code{phs_kpi},
#'   \code{phs_text}, etc.) to include on the home page.
#' @param title Character. Title for the home page tab label. Default:
#'   \code{"Home"}.
#' @param icon Character. Bootstrap icon name. Default: \code{"house"}.
#' @param controls Either a \code{\link{phs_control_panel}()} descriptor,
#'   \code{NULL}, or \code{FALSE}. The home page defaults to \code{FALSE}
#'   (no control panel) - landing pages typically present static narrative
#'   plus headline KPIs that don't take filters. Pass an explicit
#'   \code{phs_control_panel(...)} when the home page hosts data
#'   components that should respond to filters, or \code{NULL} to opt
#'   into the implicit-panel smart default that other pages use.
#'
#' @return A \code{phs_page} descriptor with \code{id = "home"}.
#'
#' @examples
#' \dontrun{
#' phs_home_page(
#'   phs_section(
#'     "About this publication",
#'     phs_text("Quarterly report on child health indicators.")
#'   ),
#'   phs_section("Key Statistics",
#'     layout = "columns",
#'     phs_kpi(title = "MMR Uptake", value = "94.2%"),
#'     phs_kpi(title = "Flu Uptake", value = "72.1%")
#'   )
#' )
#' }
#'
#' @seealso \code{\link{phs_page}()}, \code{\link{phs_publication}()}
#'
#' @family pages
#' @export
phs_home_page <- function(..., title = "Home", icon = "house",
                          controls = FALSE) {
  phs_page(title, ..., icon = icon, id = PAGE_ID_HOME, controls = controls)
}


# ==============================================================================
# phs_section
# ==============================================================================

#' Create a section descriptor
#'
#' @description
#' Defines a titled group of content within a page. Sections control how
#' their children are arranged: vertically (flow), side-by-side (columns),
#' or in a responsive grid.
#'
#' @param ... Content descriptors to include in this section. A leading
#'   bare character scalar (or an explicit \code{title = "..."} named
#'   argument) is treated as the section heading; everything else lands
#'   as a child. When no title is provided, no heading (and no heading
#'   margin) is rendered - useful for layout-only sections such as a
#'   KPI strip in a dashboard, where each child carries its own label
#'   and a group heading would only add visual noise.
#' @param description Character or \code{NULL}. Descriptive text displayed
#'   below the heading and above the content. Default: \code{NULL}.
#' @param layout Character. The shape children form inside the section:
#'   \describe{
#'     \item{\code{"rows"}}{Single vertical stack (one column). The
#'       \code{columns} parameter is \strong{ignored} - use
#'       \code{layout = "columns"} when you need multiple side-by-side
#'       columns. Default.}
#'     \item{\code{"columns"}}{Children form side-by-side columns. Items
#'       wrap row-first (left-to-right in row 1, then row 2). Pair with
#'       \code{columns} to set how many visual columns are wanted.}
#'     \item{\code{"grid"}}{Auto-responsive grid: items occupy up to
#'       \code{columns} where they fit, then re-flow into fewer
#'       as the viewport narrows. The sizing is driven by a
#'       240px minimum tile width, not by SCSS breakpoints, so the
#'       collapse is content-driven.}
#'   }
#' @param columns Integer or \code{NULL}. Number of visual columns for
#'   \code{"columns"} and \code{"grid"} layouts; ignored for \code{"rows"}.
#'   When \code{NULL} (default), inferred from \code{layout}: \code{"rows"}
#'   resolves to 1, \code{"columns"} and \code{"grid"} resolve to 2.
#'   Must be between 1 and 4 when set explicitly.
#' @param width Character or integer. Section width on the parent
#'   dashboard's 12-column grid. Accepts a named fraction
#'   (\code{"full"} / \code{"three-quarters"} / \code{"two-thirds"} /
#'   \code{"half"} / \code{"third"} / \code{"quarter"}) or any integer
#'   from 1 to 12. \strong{Ignored when the parent is a \code{phs_page}}
#'   - page sections always render full-width because pages are vertical
#'   reading columns. Default: \code{"full"}.
#'
#' @section Responsive behaviour:
#' Multi-column layouts collapse on narrow viewports following a single
#' standardised heuristic - users cannot override, this helps apps look
#' consistent across PHS. The collapse applies to \code{"columns"} layouts
#' (and to \code{"rows"} but trivially, since \code{"rows"} is already one
#' column at every width):
#'
#' \tabular{lrrr}{
#'   \strong{columns} \tab \strong{>= 992px} \tab \strong{768-991} \tab \strong{< 768} \cr
#'   4 \tab 4 \tab 2 \tab 1 \cr
#'   3 \tab 3 \tab 2 \tab 1 \cr
#'   2 \tab 2 \tab 2 \tab 1 \cr
#'   1 \tab 1 \tab 1 \tab 1
#' }
#'
#' Layout \code{"grid"} uses CSS \code{auto-fit} instead of fixed
#' breakpoints - columns adapt to the viewport based on a 240px minimum
#' tile width.
#'
#' @return An object of class \code{c("phs_section", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # 4-up KPI strip (layout-only section, no heading).
#' phs_section(
#'   layout = "columns", columns = 4,
#'   phs_kpi(...), phs_kpi(...), phs_kpi(...), phs_kpi(...)
#' )
#'
#' # 8/4 chart split inside a phs_dashboard - `width` controls placement
#' # on the parent dashboard's 12-column grid.
#' phs_section("Trend", width = "two-thirds", phs_chart(...))
#' phs_section("By health board", width = "third", phs_chart(...))
#'
#' # Auto-fit grid: as many columns as fit at >=240px each, collapsing
#' # into fewer as the viewport narrows. Useful for KPI walls
#' # where the exact column count is less important than tile size.
#' phs_section("Indicators",
#'   layout = "grid", columns = 4,
#'   phs_kpi(...), phs_kpi(...), phs_kpi(...),
#'   phs_kpi(...), phs_kpi(...), phs_kpi(...)
#' )
#' }
#'
#' @seealso \code{\link{phs_page}()}, \code{\link{phs_dashboard}()}
#'
#' @family content
#' @export
phs_section <- function(..., description = NULL,
                        layout = "rows", columns = NULL,
                        width = "full") {
  args <- list(...)

  # Title detection - so both `phs_section("Heading", phs_kpi(...))` (the
  # familiar publication form) and `phs_section(phs_kpi(...))` (a
  # headerless layout-only section) work intuitively. A leading character
  # argument is treated as the heading; an explicit `title =` named arg
  # always wins. Anything else lands in `...` as a child.
  title <- NULL
  if (!is.null(args$title)) {
    title <- args$title
    args$title <- NULL
  } else if (length(args) >= 1L &&
    is.character(args[[1L]]) &&
    length(args[[1L]]) == 1L &&
    !is.na(args[[1L]])) {
    title <- args[[1L]]
    args <- args[-1L]
  }

  validate_string(title, "title", allow_null = TRUE)
  validate_string(description, "description", allow_null = TRUE)
  validate_choice(layout, "layout", c("rows", "columns", "grid"))

  # Infer columns from layout when not specified. `columns`
  # (children form side-by-side columns) and `grid` default to 2 visual
  # columns. Inferring rather than hard-defaulting makes
  # `phs_section(phs_table(...))` render intuitively as one full-width
  # child without forcing every user to write `columns = 1`.
  if (is.null(columns)) {
    columns <- if (layout == "rows") 1L else 2L
  }
  validate_numeric(columns, "columns", min = 1, max = 4)

  span <- resolve_section_width(width)

  # All remaining positional args must be content descriptors. Catching
  # here gives a clearer error than letting a wrong type leak through
  # to materialise.
  validate_content_children(
    args, "phs_section()",
    hint = "A section title, if given, must be the first argument and a character string."
  )

  children <- args

  structure(
    list(
      title = title,
      description = description,
      children = children,
      layout = layout,
      columns = as.integer(columns),
      span = span
    ),
    class = c("phs_section", "phs_content")
  )
}


#' Resolve a section width to a 1-12 integer span
#'
#' Maps the named fractions used by \code{phs_section(width = ...)} onto
#' grid-column counts on the dashboard's 12-column bento grid. Integers in
#' the range 1-12 pass through; any other value is rejected with a
#' descriptive error so consumers get a clear hint about the supported
#' vocabulary.
#'
#' @param width Character (named fraction) or integer (1-12).
#' @return Integer span (1-12).
#' @keywords internal
resolve_section_width <- function(width) {
  named_widths <- c(
    "full"            = 12L,
    "three-quarters"  = 9L,
    "two-thirds"      = 8L,
    "half"            = 6L,
    "third"           = 4L,
    "quarter"         = 3L
  )

  if (is.character(width) && length(width) == 1L) {
    if (!width %in% names(named_widths)) {
      stop(
        sprintf(
          paste0(
            "width must be one of %s, or an integer 1-12, ",
            "not '%s'."
          ),
          paste(sprintf("'%s'", names(named_widths)), collapse = ", "),
          width
        ),
        call. = FALSE
      )
    }
    return(unname(named_widths[width]))
  }

  if (is.numeric(width) && length(width) == 1L &&
    !is.na(width) && width >= 1 && width <= 12) {
    return(as.integer(width))
  }

  stop(
    "width must be a named fraction (e.g. \"two-thirds\") or an integer 1-12.",
    call. = FALSE
  )
}


# ==============================================================================
# phs_kpi
# ==============================================================================

#' Create a KPI / value box descriptor
#'
#' @description
#' Defines a key performance indicator displayed as a value box. A card
#' normally computes its number from data, so \code{data} comes first, the
#' same as \code{\link{phs_table}()} and \code{\link{phs_chart}()}. A static
#' \code{value} is the exception.
#'
#' \preformatted{
#' phs_kpi(admissions, column = "n", calc = "sum", title = "Admissions")
#'
#' phs_kpi(title = "Boards reporting", value = 14)
#' }
#'
#' Each card carries its own data. Cards in a row are often drawn from
#' different pre-aggregated tables, so no container supplies it for them.
#'
#' @param data Data frame, function, \code{\link{phs_data}()} declaration,
#'   or \code{NULL}. The data the card computes from, either a data frame,
#'   a function returning one for reactive data, or a declaration. Cards
#'   handed the same declaration, or the same data frame, share one read
#'   of it. Supply this with \code{column} and \code{calc}, or supply
#'   \code{value} instead for a static card. Default: \code{NULL}.
#' @param column Character or \code{NULL}. The column to aggregate. Required
#'   when \code{data} is given.
#' @param calc Character or \code{NULL}. How to aggregate \code{column}:
#'   \code{"sum"}, \code{"mean"}, \code{"median"}, \code{"count"},
#'   \code{"max"}, or \code{"min"}. Required when \code{data} is given.
#'   Default: \code{NULL}.
#' @param format Character. How to display the number:
#'   \code{"number"} (comma-separated), \code{"percent"} (multiply by 100,
#'   add \%), \code{"currency"} (GBP with £ symbol), or \code{"none"}
#'   (as-is). Default: \code{"number"}.
#' @param title Character. KPI label (e.g., \code{"New cases"}). Required.
#' @param value Numeric or character, or \code{NULL}. The number shown on a
#'   static card. Supply this instead of \code{data}, never both.
#'   Default: \code{NULL}.
#' @param subtitle Character or \code{NULL}. A plain-language summary line
#'   shown below the value (e.g., \code{"Approaching the 95\% threshold"}).
#' @param tag Character or \code{NULL}. A short qualifier / source / period
#'   note pinned to the bottom of the card (e.g., \code{"Scotland 2024/25"}).
#' @param trend Number, character string, or \code{NULL}. The trend shown in
#'   the pill, with two modes. A \strong{number} is a baseline, and the change
#'   from \code{value} is computed automatically (for example
#'   \code{value = 0.86, trend = 0.85} shows a rise of one point). A
#'   \strong{string} is shown as written (for example
#'   \code{trend = "-0.2 days"}), with the arrow taken from an explicit leading
#'   \code{+} or \code{-}. \code{NULL} draws no pill.
#' @param trend_label Character or \code{NULL}. The comparison note appended
#'   inside the pill for a numeric \code{trend} (for example
#'   \code{"vs 95\% target"}). Ignored for a string \code{trend}.
#' @param trend_val Character. The meaning of an \emph{increase} in the value,
#'   used to colour the pill: \code{"positive"} (an increase is good, so up is
#'   green and down is rust), \code{"negative"} (an increase is bad, so up is
#'   rust and down is green), or \code{"neutral"} (no good or bad meaning, a
#'   graphite pill). Default: \code{"neutral"}. Because it is a rule rather than
#'   a fixed outcome, the pill colour is recomputed on every data refresh and
#'   cannot go stale.
#' @param icon Character or \code{NULL}. A \pkg{bsicons} icon name shown as a
#'   chip in the top-right of the card. Opt-in, no icon is shown by default.
#' @param filters Character vector or \code{NULL}. Which page filters apply to
#'   this card's data:
#'   \itemize{
#'     \item \code{"all"} (default): apply every page filter
#'     \item \code{c("filter1", "filter2")}: apply only these filters
#'     \item \code{NULL}: apply no filters
#'   }
#'   Only meaningful when \code{data} is given.
#' @param controls Optional \code{\link{phs_control_panel}()} descriptor that
#'   scopes a control panel to this KPI alone. Defaults to \code{NULL} (the
#'   KPI inherits page- and app-level controls per the \code{controls}
#'   argument).
#'
#' @return An object of class \code{"phs_kpi"} (inheriting from
#'   \code{"phs_content"}). A data-driven card also carries
#'   \code{"phs_kpi_data"} and a static card \code{"phs_kpi_static"}, so the
#'   two shapes render through separate methods.
#'
#' @examples
#' \dontrun{
#' # The common case: the card computes its number from data.
#' phs_kpi(covid_data,
#'   column = "Cases", calc = "sum",
#'   title = "Total cases", icon = "activity"
#' )
#'
#' # Apply only some of the page filters.
#' phs_kpi(waiting_times,
#'   column = "WaitDays", calc = "mean",
#'   title = "Average wait time", subtitle = "days",
#'   filters = c("board")
#' )
#'
#' # Ignore the page filters entirely, for a national total.
#' phs_kpi(national_data,
#'   column = "Population", calc = "sum",
#'   title = "National total", filters = NULL
#' )
#'
#' # A static card, with a string trend shown as written.
#' phs_kpi(
#'   title = "New cases", value = 35000, trend = "+2.1%",
#'   trend_val = "negative", icon = "activity"
#' )
#'
#' # A static card with a numeric trend (a baseline). Pass the raw proportion
#' # as `value` rather than a "71.2%" string, so the change can be computed,
#' # and use `format = "percent"` to render it.
#' phs_kpi(
#'   title = "A&E 4-hour performance", value = 0.712, format = "percent",
#'   trend = 0.95, trend_label = "vs 95% standard", trend_val = "positive",
#'   subtitle = "Below the 95% standard", tag = "NHS Scotland Q1 2025"
#' )
#' }
#'
#' @seealso \code{\link{phs_section}()}
#'
#' @family content
#' @export
phs_kpi <- function(data = NULL, column = NULL, calc = NULL,
                    format = "number", title, subtitle = NULL, tag = NULL,
                    trend = NULL, trend_label = NULL, trend_val = "neutral",
                    icon = NULL, value = NULL, filters = "all",
                    controls = NULL) {
  # `data` leads, so a title passed positionally lands here. Name the problem
  # rather than letting it surface later as a confusing data error.
  if (is.character(data) && length(data) == 1L) {
    stop(
      paste0(
        "`data` must be a data frame or a function, but a string was given. ",
        "The card's data comes first now, so name the title: ",
        "phs_kpi(my_data, column = \"n\", calc = \"sum\", title = \"",
        data, "\"), or for a static card ",
        "phs_kpi(title = \"", data, "\", value = ...)."
      ),
      call. = FALSE
    )
  }

  validate_string(title, "title")
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_string(tag, "tag", allow_null = TRUE)
  validate_string(trend_label, "trend_label", allow_null = TRUE)
  validate_string(icon, "icon", allow_null = TRUE)
  validate_choice(
    trend_val, "trend_val",
    c("positive", "negative", "neutral")
  )
  validate_choice(
    format, "format",
    c("number", "percent", "currency", "none")
  )

  # `trend` is one mechanism with two modes: a single number (a baseline, from
  # which the change to `value` is computed) or a single string (shown as
  # written). NULL draws no pill.
  if (!is.null(trend)) {
    ok <- length(trend) == 1L && !is.na(trend) &&
      (is.numeric(trend) || is.character(trend))
    if (!ok) {
      stop(
        "`trend` must be a single number (a baseline) or a single string.",
        call. = FALSE
      )
    }
    # A numeric trend differences the value, so a static KPI needs a numeric
    # value, not a pre-formatted string like "94.2%".
    if (is.numeric(trend) && !is.null(value) && !is.numeric(value)) {
      stop(
        paste0(
          "A numeric `trend` requires a numeric `value`. Pass the raw number ",
          "and use `format` to render it, for example value = 0.712, ",
          "format = \"percent\"."
        ),
        call. = FALSE
      )
    }
  }

  # Determine KPI type: static vs data-driven
  is_static <- !is.null(value)
  is_data_driven <- !is.null(data)

  # Validation: must be one or the other, not both or neither
  if (is_static && is_data_driven) {
    stop(
      paste(
        "Cannot specify both 'value' and 'data'.",
        "Use 'value' for a static KPI or 'data' for one computed from data."
      ),
      call. = FALSE
    )
  }

  if (!is_static && !is_data_driven) {
    stop(
      "Must specify either 'value' (for static KPI) or 'data' (for data-driven KPI).",
      call. = FALSE
    )
  }

  # A static value must be a single element, so a malformed vector is caught
  # here rather than at render time inside format_kpi_value().
  if (is_static && length(value) != 1L) {
    stop("`value` must be a single value.", call. = FALSE)
  }

  # Data-driven KPI validation
  if (is_data_driven) {
    validate_data_arg(data, "data")

    # column and calc are required for data-driven KPIs
    if (is.null(column)) {
      stop(
        "Data-driven KPI requires a `column` argument (the column to aggregate).",
        call. = FALSE
      )
    }
    if (is.null(calc)) {
      stop(
        "Data-driven KPI requires a `calc` argument (sum, mean, median, count, max, min).",
        call. = FALSE
      )
    }

    validate_string(column, "column")
    validate_choice(
      calc, "calc",
      c("sum", "mean", "median", "count", "max", "min")
    )
  }

  # Validate filters parameter
  # - "all" = apply all page filters (default)
  # - NULL = disable all filters
  # - c("id1", "id2") = apply specific filters
  if (!is.null(filters) && !identical(filters, "all") && !is.character(filters)) {
    stop("'filters' must be \"all\", a character vector, or NULL", call. = FALSE)
  }

  # Warn if filters specified for static KPI
  if (is_static && !is.null(filters) && !identical(filters, "all")) {
    warning(
      "filters parameter specified for static KPI. Filters only apply to data-driven KPIs.",
      call. = FALSE
    )
  }

  if (!is.null(controls) && !inherits(controls, "phs_control_panel")) {
    stop(
      "'controls' must be a phs_control_panel descriptor, or NULL.",
      call. = FALSE
    )
  }
  # A control panel filters a component's data. A static card has no data,
  # so a panel can't change anything. Rejecting it here keeps the
  # two card types transparent and makes a dropped-panel bug impossible.
  if (is_static && !is.null(controls)) {
    stop(
      paste0(
        "A static KPI (one given `value`) cannot take `controls`, because a ",
        "control panel has no data to act on. Use a data-driven KPI, or drop ",
        "the panel."
      ),
      call. = FALSE
    )
  }

  # The subclass records whether the card is data-driven or static, so each
  # materialise method handles exactly one shape and there is no runtime flag
  # to branch on. "phs_kpi" stays in the vector because layout and filter code
  # tests for it.
  subclass <- if (is_data_driven) "phs_kpi_data" else "phs_kpi_static"

  structure(
    list(
      title = title,
      value = value,
      subtitle = subtitle,
      tag = tag,
      trend = trend,
      trend_label = trend_label,
      trend_val = trend_val,
      icon = icon,
      data = data,
      column = column,
      calc = calc,
      format = format,
      filters = filters,
      controls = controls
    ),
    class = c(subclass, "phs_kpi", "phs_content")
  )
}


# ==============================================================================
# phs_table
# ==============================================================================

#' Create a data table descriptor
#'
#' @description
#' Defines a data table rendered via \pkg{DT}. Accepts either a static
#' \code{data.frame} or a function returning one (for reactive data).
#' Tables render inside a card with the optional caption + download
#' button in the header, the table body in the middle, and a metadata
#' caption + "About this data" link (when applicable) in the footer.
#'
#' @param data A \code{data.frame}, a function returning a
#'   \code{data.frame} (for reactive data that depends on user inputs), or
#'   a \code{\link{phs_data}()} declaration. Components handed the same
#'   declaration, or the same data frame, share one read of it.
#' @param caption Character or \code{NULL}. Table title displayed in the
#'   card header, alongside the optional download button.
#' @param subtitle Character or \code{NULL}. Subtitle providing additional
#'   context, displayed below the caption in smaller, muted text.
#' @param download Logical. Show a "Download" button that opens the download
#'   dialog, where a reader chooses format, size, rows and file name.
#'   Default: \code{TRUE}.
#' @param download_all_rows Logical. Offer "All rows" in the download dialog
#'   as well as the rows currently shown. Leave \code{FALSE} for data that
#'   must only leave the app in its filtered form. Default: \code{FALSE}.
#' @param metadata Named list or \code{NULL}. Source / period / notes
#'   metadata for this table (e.g.,
#'   \code{list(source = "SMR01", data_period = "2024-2026")}). Rendered as
#'   a small caption in the card footer; well-known keys (\code{source},
#'   \code{data_period}, \code{update_frequency}, \code{notes},
#'   \code{model}, \code{coverage}) get human-friendly labels, and
#'   anything else is title-cased automatically. When the host app has
#'   an "About data" page enabled (see
#'   \code{\link{phs_data_explorer}()} / \code{\link{phs_publication}()}
#'   compliance config), an "About this data" link is shown opposite
#'   the metadata caption so readers can navigate to the metadata page.
#'   Default: \code{NULL} (no footer rendered).
#' @param page_length Integer. Number of rows per page. Default: 10.
#' @param searchable Logical. Whether to show a search box for filtering rows.
#'   Default: \code{FALSE}.
#' @param server Logical. Whether the table is processed server-side.
#'   Default: \code{FALSE} (client-side). Client-side rendering
#'   serialises the rows into the page and is required behind proxies, such as
#'   those used on Posit Workbench and Connect, where server-side fails
#'   with a "DataTables ... Ajax error". Setting \code{server = TRUE} is for
#'   very large tables and is here for a future integration of other supporting
#'   technology.
#' @param filters Character. Controls which page filters apply to this table:
#'   \itemize{
#'     \item \code{"all"} (default): Apply all page filters automatically
#'     \item \code{c("filter1", "filter2")}: Apply only specified filters
#'     \item \code{NULL}: Disable all filters for this table
#'   }
#' @param controls Optional \code{\link{phs_control_panel}()} descriptor that
#'   scopes a control panel to this table alone. Defaults to \code{NULL} (the
#'   table inherits page- and app-level controls per the \code{controls}
#'   argument).
#'
#' @return An object of class \code{c("phs_table", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # Table with automatic filtering (default)
#' phs_table(
#'   mtcars,
#'   caption = "Motor Trend Data",
#'   subtitle = "Automatically filtered by page filters"
#' )
#'
#' # Table with specific filters only
#' phs_table(
#'   mtcars,
#'   caption = "Filtered by year only",
#'   filters = c("year") # Only apply "year" filter
#' )
#'
#' # Table with no filtering
#' phs_table(
#'   mtcars,
#'   caption = "Unfiltered data",
#'   filters = NULL # Disable all filters
#' )
#' }
#'
#' @seealso \code{\link{phs_section}()}, \code{\link{phs_chart}()}
#'
#' @family content
#' @export
phs_table <- function(data, caption = NULL, subtitle = NULL, download = TRUE,
                      download_all_rows = FALSE, metadata = NULL, page_length = 10L,
                      searchable = FALSE, filters = "all", controls = NULL, server = FALSE) {
  validate_data_arg(data, "data", required = TRUE)
  validate_string(caption, "caption", allow_null = TRUE)
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_logical(download, "download")
  validate_logical(download_all_rows, "download_all_rows")
  check_download_all_rows(download, download_all_rows)
  validate_list(metadata, "metadata", allow_null = TRUE)
  validate_numeric(page_length, "page_length", min = 1)
  validate_logical(searchable, "searchable")
  validate_logical(server, "server")

  if (!is.null(filters) && !identical(filters, "all") && !is.character(filters)) {
    stop("'filters' must be \"all\", a character vector, or NULL", call. = FALSE)
  }

  if (!is.null(controls) && !inherits(controls, "phs_control_panel")) {
    stop(
      "'controls' must be a phs_control_panel descriptor, or NULL.",
      call. = FALSE
    )
  }

  structure(
    list(
      data = data,
      caption = caption,
      subtitle = subtitle,
      download = download,
      download_all_rows = download_all_rows,
      metadata = metadata,
      page_length = as.integer(page_length),
      searchable = searchable,
      filters = filters,
      controls = controls,
      server = server
    ),
    class = c("phs_table", "phs_content")
  )
}


# ==============================================================================
# phs_chart
# ==============================================================================

#' Create a chart / visualisation descriptor
#'
#' @description
#' Defines a chart. Pass the data, then a function that draws it. The
#' framework handles the Shiny wiring (\code{renderPlot},
#' \code{plotOutput}, and the plotly equivalents) automatically.
#'
#' \preformatted{
#' phs_chart(
#'   admissions,
#'   function(data) ggplot2::ggplot(data, ggplot2::aes(year, n)) +
#'     ggplot2::geom_line(),
#'   title    = "Admissions over time",
#'   alt_text = "Admissions rising steadily from 2019 to 2024"
#' )
#' }
#'
#' The drawing function receives the filtered data as its first argument, so
#' the parameter can be called anything. Declaring the data on the descriptor
#' rather than wrangling it inside the drawing function is what lets filters,
#' the data tab and the CSV download all see the same data. A visual with no
#' data of its own belongs in \code{\link{phs_custom}()}.
#'
#' @param data Data frame, function, or \code{\link{phs_data}()}
#'   declaration. The data the chart draws, either a data frame, a
#'   function returning one for reactive data, or a declaration.
#'   Components handed the same declaration, or the same data frame,
#'   share one read of it. Required, and passed to \code{render_func}
#'   after the page filters have been applied.
#' @param render_func Function. Draws the chart and returns the plot object.
#'   Called with the filtered data as its only argument, so
#'   \code{function(data)}, \code{function(d)} and \code{\\(df)} are all
#'   equivalent. Runs inside a \code{renderPlot()} or \code{renderPlotly()}
#'   context.
#' @param title Character or \code{NULL}. Chart title displayed prominently
#'   above the chart.
#' @param alt_text Character. A description of what the chart shows, for
#'   screen reader users. Required, because a chart without one fails
#'   WCAG 2.2 AA. Pass \code{NA} for a purely decorative chart that adds
#'   nothing beyond the surrounding text.
#' @param engine Character. Which renderer draws the chart: \code{"plot"}
#'   for static plots (base R, ggplot2) or \code{"plotly"} for interactive
#'   plotly charts. Default: \code{"plot"}.
#' @param height Character. CSS height of the chart area.
#'   Default: \code{"400px"}.
#' @param subtitle Character or \code{NULL}. Subtitle providing additional
#'   context, displayed below the title in smaller, muted text.
#' @param show_data_tab Logical. Whether to show a "Data" tab alongside
#'   the chart, displaying the underlying data as a table. On by default,
#'   because a chart alone is not accessible to every reader and the table
#'   gives the same information in a form screen readers can navigate.
#'   Default: \code{TRUE}.
#' @param download Logical. Show a "Download" button that opens the download
#'   dialog, where a reader chooses format, size, rows and file name.
#'   A chart offers its image and its data. Default: \code{TRUE}.
#' @param download_all_rows Logical. Offer "All rows" in the download dialog
#'   as well as the rows currently shown. Leave \code{FALSE} for data that
#'   must only leave the app in its filtered form. Default: \code{FALSE}.
#' @param metadata Named list or \code{NULL}. Metadata to display in the
#'   footer, such as \code{source}, \code{data_period}, \code{notes}, etc.
#'   These are displayed as supplementary information below the chart.
#'   Default: \code{NULL}.
#' @param filters Character. Controls which page filters apply to this
#'   chart's data:
#'   \itemize{
#'     \item \code{"all"} (default): Apply all page filters automatically
#'     \item \code{c("filter1", "filter2")}: Apply only specified filters
#'     \item \code{NULL}: Disable all filters for this chart
#'   }
#'   Filters are applied before \code{render_func} is called, so the drawing
#'   function always receives filtered data.
#' @param controls Optional \code{\link{phs_control_panel}()} descriptor that
#'   scopes a control panel to this chart alone. Defaults to \code{NULL} (the
#'   chart inherits page- and app-level controls per the \code{controls}
#'   argument).
#' @param collapsible_controls Logical or \code{NULL}. When \code{TRUE},
#'   the chart's filter panel, Chart/Data toggle and download button(s)
#'   collapse into a "Controls" disclosure that is closed by default.
#'   The "Filtered by:" caption stays visible at all times for
#'   governance. When \code{FALSE}, controls always render inline.
#'   When \code{NULL} (default), the chart inherits the parent
#'   \code{\link{phs_dashboard}(compact_charts = ...)} setting -
#'   so opting in at the dashboard level flips every chart unless the
#'   chart sets its own value.
#'
#' @return An object of class \code{c("phs_chart", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # ggplot2 chart, filtered by the page filters automatically
#' phs_chart(
#'   mtcars,
#'   function(data) {
#'     ggplot2::ggplot(data, ggplot2::aes(wt, mpg)) +
#'       ggplot2::geom_point()
#'   },
#'   title = "Weight vs MPG",
#'   alt_text = "Scatter plot showing heavier cars reach fewer miles per gallon"
#' )
#'
#' # The parameter name is up to you, only the position matters
#' phs_chart(mtcars, \(d) plot(d$wt, d$mpg),
#'   alt_text = "Scatter plot of weight against miles per gallon"
#' )
#'
#' # Interactive plotly chart
#' phs_chart(
#'   mtcars,
#'   function(data) plotly::plot_ly(data, x = ~wt, y = ~mpg),
#'   engine = "plotly",
#'   alt_text = "Interactive scatter plot of weight against miles per gallon"
#' )
#'
#' # With a data tab, and ignoring the page filters
#' phs_chart(
#'   mtcars,
#'   function(data) plot(data$wt, data$mpg),
#'   title         = "Weight vs MPG",
#'   alt_text      = "Scatter plot of weight against miles per gallon",
#'   show_data_tab = TRUE,
#'   filters       = NULL
#' )
#'
#' # A decorative chart that the surrounding text already explains
#' phs_chart(mtcars, function(data) plot(data$wt), alt_text = NA)
#' }
#'
#' @seealso \code{\link{phs_section}()}, \code{\link{phs_table}()}
#'
#' @family content
#' @export
phs_chart <- function(data, render_func, title = NULL, subtitle = NULL,
                      alt_text, engine = "plot", height = "400px",
                      show_data_tab = TRUE, download = TRUE,
                      download_all_rows = FALSE, metadata = NULL, filters = "all", controls = NULL,
                      collapsible_controls = NULL) {
  # Check for a missing `data` before touching it, so the message names the
  # argument rather than surfacing R's own "argument is missing" error.
  if (missing(data)) {
    stop(
      paste0(
        "`data` is required. A chart declares the data it draws so that ",
        "filters, the data tab and the download all see it. A chart with no ",
        "data of its own belongs in phs_custom()."
      ),
      call. = FALSE
    )
  }
  # `data` leads, so a drawing function passed alone lands here. `data` accepts
  # a function for reactive sources, which would otherwise make this a silent
  # mis-binding rather than an error.
  if (is.function(data) && missing(render_func)) {
    stop(
      paste0(
        "`phs_chart()` takes the data first and the drawing function second, ",
        "for example phs_chart(admissions, function(data) ...). A chart with ",
        "no data of its own belongs in phs_custom()."
      ),
      call. = FALSE
    )
  }
  validate_data_arg(data, "data", required = TRUE)

  validate_function(render_func, "render_func")
  validate_string(title, "title", allow_null = TRUE)
  validate_string(subtitle, "subtitle", allow_null = TRUE)
  validate_choice(engine, "engine", c("plot", "plotly"))
  validate_string(height, "height")

  # Alt text is required, because a chart without a description fails
  # WCAG 2.2 AA. `NA` is the deliberate opt-out for a decorative chart that
  # adds nothing a screen reader needs, which is the model WCAG itself uses.
  if (missing(alt_text)) {
    stop(
      paste0(
        "`alt_text` is required. Describe what the chart shows, for example ",
        "alt_text = \"Admissions rising steadily from 2019 to 2024\". ",
        "For a purely decorative chart, pass alt_text = NA."
      ),
      call. = FALSE
    )
  }
  if (!identical(alt_text, NA) && !is.na(alt_text[1])) {
    validate_string(alt_text, "alt_text")
  }

  validate_logical(show_data_tab, "show_data_tab")
  validate_logical(download, "download")
  validate_logical(download_all_rows, "download_all_rows")
  check_download_all_rows(download, download_all_rows)
  validate_list(metadata, "metadata", allow_null = TRUE)

  # Validate filters parameter
  # - "all" = apply all page filters (default)
  # - NULL = disable all filters
  # - c("id1", "id2") = apply specific filters
  if (!is.null(filters) && !identical(filters, "all") && !is.character(filters)) {
    stop("'filters' must be \"all\", a character vector, or NULL", call. = FALSE)
  }

  if (!is.null(controls) && !inherits(controls, "phs_control_panel")) {
    stop(
      "'controls' must be a phs_control_panel descriptor, or NULL.",
      call. = FALSE
    )
  }

  if (!is.null(collapsible_controls)) {
    validate_logical(collapsible_controls, "collapsible_controls")
  }

  structure(
    list(
      data                 = data,
      render_func          = render_func,
      title                = title,
      alt_text             = if (identical(alt_text, NA)) NA else alt_text,
      engine               = engine,
      height               = height,
      subtitle             = subtitle,
      show_data_tab        = show_data_tab,
      download             = download,
      download_all_rows    = download_all_rows,
      metadata             = metadata,
      filters              = filters,
      controls             = controls,
      collapsible_controls = collapsible_controls
    ),
    class = c("phs_chart", "phs_content")
  )
}


# The "All rows" choice lives in the download dialog, so it has no meaning
# on a component with no download.
check_download_all_rows <- function(download, download_all_rows) {
  if (isTRUE(download_all_rows) && !isTRUE(download)) {
    stop(
      paste0(
        "`download_all_rows = TRUE` needs `download = TRUE`, because the ",
        "choice is offered in the download dialog."
      ),
      call. = FALSE
    )
  }
  invisible(NULL)
}


# ==============================================================================
# phs_text
# ==============================================================================

#' Create a text / Markdown content descriptor
#'
#' @description
#' Defines a block of prose. Give it one or more pieces. A piece is either
#' a string of Markdown or, for a link to another page in the app, the
#' result of \code{\link{phs_internal_link}()}. Pieces are joined exactly
#' as given, so include the spaces you want around a link. The Markdown is
#' rendered to HTML when the app is built.
#'
#' Every string is treated as prose, never as a file name. To read a
#' block from a Markdown file use \code{\link{phs_text_file}()}.
#'
#' Links to other websites need nothing special. Write them as ordinary
#' Markdown links, for example
#' \code{[PHS](https://www.publichealthscotland.scot)}.
#'
#' @param ... One or more pieces of text. Each piece is a character string
#'   of Markdown or a \code{\link{phs_internal_link}()} result.
#'
#' @return An object of class \code{c("phs_text", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # Inline Markdown
#' phs_text("This publication presents **key findings** on cancer incidence.")
#'
#' # A link to another page in the app, inside a sentence
#' phs_text(
#'   "Definitions are on the ",
#'   phs_internal_link("about the data", "about-data"),
#'   " page."
#' )
#' }
#'
#' @seealso \code{\link{phs_text_file}()}, \code{\link{phs_section}()},
#'   \code{\link{phs_internal_link}()}
#'
#' @family content
#' @export
phs_text <- function(...) {
  pieces <- list(...)
  assert_that(
    length(pieces) > 0L,
    "phs_text() needs at least one piece of text."
  )

  content <- paste(
    vapply(
      seq_along(pieces),
      function(i) text_piece_as_markdown(pieces[[i]], i),
      character(1L)
    ),
    collapse = ""
  )

  structure(
    list(content = content),
    class = c("phs_text", "phs_content")
  )
}

#' Create a text block from a Markdown file
#'
#' @description
#' Defines a block of prose read from a Markdown file when the app is
#' built. Use it for longer content such as a methodology section that is
#' easier to maintain in its own file next to the app. For short inline
#' prose, and for links to other pages, use \code{\link{phs_text}()}.
#'
#' A missing file renders a visible "File not found" note and raises a
#' warning, so one absent file does not stop the rest of the app.
#'
#' @param path Character. Path to a Markdown file, either absolute or
#'   relative to the app's working directory.
#'
#' @return An object of class
#'   \code{c("phs_text_file", "phs_text", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' phs_text_file("methodology.md")
#' }
#'
#' @seealso \code{\link{phs_text}()}, \code{\link{phs_section}()}
#'
#' @family content
#' @export
phs_text_file <- function(path) {
  validate_string(path, "path")

  structure(
    list(path = path),
    class = c("phs_text_file", "phs_text", "phs_content")
  )
}

#' Turn one piece of a text block into Markdown
#'
#' A link becomes its rendered anchor, which the Markdown renderer passes
#' through as inline HTML. Only phs_internal_link() results are accepted
#' among tags, so arbitrary UI cannot slip into a text block.
#'
#' @param piece A string or a phs_internal_link() result.
#' @param i Integer. Position of the piece, for the error message.
#'
#' @return A single character string.
#'
#' @keywords internal
#' @noRd
text_piece_as_markdown <- function(piece, i) {
  if (inherits(piece, "phs_internal_link")) {
    return(as.character(piece))
  }
  if (is.character(piece)) {
    assert_that(
      length(piece) == 1L && !is.na(piece),
      sprintf("Piece %d of phs_text() must be a single, non-missing string.", i)
    )
    return(piece)
  }
  stop(
    sprintf(
      paste0(
        "Piece %d of phs_text() must be a character string or a ",
        "phs_internal_link(), not '%s'."
      ),
      i, paste(class(piece), collapse = "/")
    ),
    call. = FALSE
  )
}


# ==============================================================================
# phs_custom
# ==============================================================================

#' Include custom Shiny UI the framework does not describe
#'
#' @description
#' Wraps your own Shiny UI, and optionally server code, so it can sit
#' alongside the standard content descriptors in a page or section. Reach
#' for it when the framework has no descriptor for what you need, such as
#' a bespoke input, a widget from another package, or a piece of
#' interactivity with its own server logic.
#'
#' It is not the way to add prose or links. Prose and links to other pages
#' belong in \code{\link{phs_text}()}, and tables, charts and indicators
#' have their own descriptors. Content passed here is used as given, so it
#' gets none of the framework's accessibility checks or styling unless you
#' add them yourself.
#'
#' @param ui A Shiny UI element (\code{tagList}, \code{tags$div}, etc.),
#'   or a function taking a namespace function \code{ns} and returning UI.
#' @param server A function with signature \code{function(input, output,
#'   session)}, or \code{NULL} if no server logic is needed.
#' @param data A \code{\link{phs_data}()} declaration, a data frame, a
#'   function returning one, or \code{NULL}. The framework does not read
#'   it. The server body still reads its data through
#'   \code{\link{phs_get_data}()}. Naming it here is what makes the
#'   dataset visible when the application is built, so it appears
#'   alongside every other dataset the application shows.
#' @param metadata A \code{\link{phs_data_metadata}()} record, or
#'   \code{NULL}. Describes the dataset named in \code{data} for the
#'   pages that list what an application uses.
#'
#' @return An object of class \code{c("phs_custom", "phs_content")}.
#'
#' @examples
#' \dontrun{
#' # A plot the framework has no descriptor for, with the server code
#' # that draws it
#' phs_custom(
#'   ui = shiny::plotOutput("custom_plot"),
#'   server = function(input, output, session) {
#'     output$custom_plot <- shiny::renderPlot(plot(1:10))
#'   }
#' )
#' }
#'
#' @seealso \code{\link{phs_section}()}, \code{\link{phs_text}()}
#'
#' @family content
#' @export
phs_custom <- function(ui, server = NULL, data = NULL, metadata = NULL) {
  if (!is.null(server)) {
    validate_function(server, "server")
  }
  validate_data_arg(data, "data")
  if (!is.null(metadata) && !inherits(metadata, "phs_data_metadata")) {
    stop("`metadata` must be built with phs_data_metadata().", call. = FALSE)
  }

  structure(
    list(
      ui = ui,
      server = server,
      data = data,
      metadata = metadata
    ),
    class = c("phs_custom", "phs_content")
  )
}


# ==============================================================================
# phs_control_panel  (canonical)
# ==============================================================================

#' Create a control / filter panel descriptor
#'
#' @description
#' Creates a control panel containing any mix of data-filter inputs
#' (\code{\link{phs_filter_select}}, \code{\link{phs_filter_select_tree}},
#' \code{\link{phs_filter_range}}, \code{\link{phs_filter_range_date}},
#' \code{\link{phs_filter_custom}}) and view-mode switches
#' (\code{\link{phs_switch}}). Where it renders depends on what it is
#' attached to. On \code{phs_app()}/\code{phs_page()} it joins the page's
#' filter sidebar, in a labelled group alongside any other scope the page
#' carries. On a single \code{phs_table()} / \code{phs_chart()} /
#' \code{phs_kpi()} it renders as a toolbar in that component's own card.
#'
#' When filters are present they automatically apply to all data-displaying
#' components (tables, charts, KPIs) unless a component opts out via its
#' \code{filters} parameter. Mandatory captions on every component disclose
#' which filters are active, grouped by the scope each one came from.
#'
#' @param ... Any mix of \code{\link{phs_filter_select}},
#'   \code{\link{phs_filter_select_tree}},
#'   \code{\link{phs_filter_range}}, \code{\link{phs_filter_range_date}},
#'   \code{\link{phs_filter_custom}}, and \code{\link{phs_switch}} descriptors.
#'   Alternatively, pass a list via the \code{filters} named argument.
#' @param items \code{NULL} (default) or a \code{list()} of filter/switch
#'   descriptors. Cannot be combined with \code{...} items.
#' @param mode Character. \code{"instant"} (default - values apply as the user
#'   changes them) or \code{"batch"} (changes are staged; an Apply button
#'   appears when there are pending changes). Use \code{"batch"} for expensive
#'   computations or remote data sources.
#' @param global_controls Logical. Whether to include app-level global filters
#'   (defined via \code{phs_app(global_controls = list(...))}) in this panel.
#'   Global filters are always rendered first, before page-level filters.
#'   Set to \code{FALSE} for pages where app-wide filters are not relevant.
#'   Default: \code{TRUE}.
#' @param title Character or \code{NULL}. Human-readable panel title used as
#'   the ARIA label. Default: \code{NULL} (auto-derived).
#' @param id Character or \code{NULL}. Optional HTML element ID for the panel
#'   wrapper. Default: \code{NULL} (auto-generated at materialisation time).
#' @return An object of class \code{c("phs_control_panel", "phs_descriptor")}.
#'
#' @section Filter scope and hierarchy:
#' Filters cascade from broad to narrow: global \eqn{\to} page. A component
#' with \code{filters = "all"} receives both global and page filters as AND
#' conditions. A component with \code{filters = NULL} receives no filtering.
#'
#' @section Filter binding:
#' \preformatted{
#' phs_table(data)                          # Apply global + all page filters
#' phs_table(data, filters = c("board"))    # Apply global + only "board" filter
#' phs_table(data, filters = NULL)          # Disable all filtering
#' }
#'
#' @examples
#' \dontrun{
#' # Page-level panel with global filters injected automatically (default)
#' phs_control_panel(
#'   phs_filter_select("board", "Board", "NHS Board",
#'     choices = c("NHS Lothian", "NHS GGC", "NHS Tayside")
#'   ),
#'   phs_filter_range("year", "Year", "Year Range", min = 2020, max = 2024)
#' )
#'
#' # Mixed filters + switch
#' phs_control_panel(
#'   phs_filter_select("board", "Board", "NHS Board", choices = boards),
#'   phs_switch("metric", "View by",
#'     choices = c("Counts" = "counts", "Rates" = "rates")
#'   )
#' )
#'
#' # Panel that shows only app-level global filters (no page filters)
#' phs_control_panel()
#'
#' # Opt out of global filter injection for this page's panel
#' phs_control_panel(
#'   phs_filter_range("year", "Year", "Year Range", min = 2020, max = 2024),
#'   global_controls = FALSE
#' )
#'
#' # Batch mode for expensive queries
#' phs_control_panel(
#'   phs_filter_select("board", "Board", "NHS Board", choices = boards),
#'   phs_filter_range_date("period", "Date", "Date Range",
#'     start = "2020-01-01", end = "2024-12-31"
#'   ),
#'   mode = "batch"
#' )
#' }
#'
#' @seealso \code{\link{phs_page}()}, \code{\link{phs_app}()},
#'   \code{\link{phs_filter_select}()}, \code{\link{phs_filter_range}()},
#'   \code{\link{phs_switch}()}, \code{\link{phs_get_switch_value}()}
#'
#' @family filters
#' @export
phs_control_panel <- function(..., items = NULL,
                              mode = "instant",
                              global_controls = TRUE,
                              title = NULL,
                              id = NULL) {
  dot_items <- list(...)

  if (!is.null(items) && length(dot_items) > 0) {
    stop(
      "Supply items either as '...' arguments or via 'items = list(...)', not both.",
      call. = FALSE
    )
  }
  items <- if (!is.null(items)) {
    if (!is.list(items)) items <- list(items)
    items
  } else {
    dot_items
  }

  if (!is.null(title)) validate_string(title, "title")
  if (!is.null(id)) validate_string(id, "id")
  validate_choice(mode, "mode", c("instant", "batch"))
  validate_logical(global_controls, "global_controls")

  for (i in seq_along(items)) {
    if (!inherits(items[[i]], "phs_filter") && !inherits(items[[i]], "phs_switch")) {
      stop(
        sprintf(
          paste0(
            "Item %d must be a filter or switch descriptor ",
            "(phs_filter_select, phs_switch, etc.), not '%s'."
          ),
          i,
          paste(class(items[[i]]), collapse = "/")
        ),
        call. = FALSE
      )
    }
  }

  structure(
    list(
      items           = items,
      title           = title,
      id              = id,
      global_controls = isTRUE(global_controls),
      mode            = mode
    ),
    class = c("phs_control_panel", "phs_descriptor")
  )
}


# ==============================================================================
# Print methods
# ==============================================================================

#' Print a content descriptor
#'
#' @description
#' Compact console summary of a \code{phs_content} descriptor, showing its
#' type, title, and child count. Descriptors are inert objects, so this lets
#' you inspect them without a running Shiny session.
#'
#' @param x A \code{phs_content} descriptor.
#' @param ... Ignored, present for S3 method consistency.
#'
#' @return \code{x}, invisibly.
#'
#' @keywords internal
#' @export
print.phs_content <- function(x, ...) {
  # The canonical type is the class just before "phs_content", so a KPI prints
  # as <phs_kpi> whichever subclass (phs_kpi_data / phs_kpi_static) it carries.
  classes <- class(x)
  base_type <- classes[max(1L, length(classes) - 1L)]
  type <- sub("^phs_", "", base_type)
  title <- x$title %||% "(untitled)"
  n_children <- length(x$children %||% list())

  header <- sprintf("<phs_%s> '%s'", type, title)
  if (n_children > 0) {
    header <- paste0(header, sprintf(" [%d children]", n_children))
  }
  cat(header, "\n")
  invisible(x)
}
