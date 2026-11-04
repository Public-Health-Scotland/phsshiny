# What a component can say about its data before any of it is read. The
# order is the one section 10 of the data-layer design sets out. A
# contract knows the columns without a row being read, data already in
# memory can be asked directly, and a deferred origin with no contract
# can only be given a shape that fits anything.

#' The shape a component can show before its data is read
#'
#' @description
#' \code{declared_columns()} gives the column names, \code{declared_numeric()}
#' the columns a table will right-align because it stores them as numbers,
#' and \code{declared_rows()} the number of rows. Each answers \code{NULL}
#' when nothing can be known yet.
#'
#' @param data Whatever a component holds: a declaration, a data frame,
#'   a function, or \code{NULL}.
#' @return A character vector of column names, an integer row count, or
#'   \code{NULL} when nothing can be known yet.
#' @keywords internal
declared_columns <- function(data) {
  if (is_phs_data(data)) {
    contract <- tryCatch(contract_object(data), error = function(e) NULL)
    if (!is.null(contract)) {
      return(names(contract$columns))
    }
    if (identical(data$origin, "frame")) {
      return(names(data$source))
    }
    return(NULL)
  }
  if (is.data.frame(data)) {
    return(names(data))
  }
  NULL
}

# A frame already in memory is the exact answer, because it is what the
# table will render, so it is asked before the contract here. A contract
# only states a type. A year is most often held as a whole number, which
# the table right-aligns, so gYear is counted with the numeric types.
.numeric_contract_types <- c("integer", "number", "gYear")

#' @rdname declared_columns
#' @keywords internal
declared_numeric <- function(data) {
  frame <- resident_frame(data)
  if (!is.null(frame)) {
    return(names(frame)[vapply(frame, is.numeric, logical(1))])
  }
  if (is_phs_data(data)) {
    contract <- tryCatch(contract_object(data), error = function(e) NULL)
    if (!is.null(contract)) {
      types <- vapply(contract$columns, function(col) col$type, character(1))
      return(names(types)[types %in% .numeric_contract_types])
    }
  }
  NULL
}

#' @rdname declared_columns
#' @keywords internal
declared_rows <- function(data) {
  frame <- resident_frame(data)
  if (is.null(frame)) NULL else nrow(frame)
}

resident_frame <- function(data) {
  if (is_phs_data(data) && identical(data$origin, "frame")) {
    return(data$source)
  }
  if (is.data.frame(data)) {
    return(data)
  }
  NULL
}

# Every placeholder carries the id of the output it stands in for, so the
# browser can take it away once that output has rendered, and is hidden
# from assistive technology, which hears the card's own busy state
# instead.
skeleton_shell <- function(output_id, class, ..., .tag = htmltools::tags$div) {
  .tag(
    class = paste("phs-skeleton", class),
    `data-phs-skeleton-for` = output_id,
    `aria-hidden` = "true",
    ...
  )
}

# The placeholder for a table a component will render, sized from what can
# be known about its data. A frame in memory says how many rows it has and
# so whether the table will page. Anything else is assumed to fill a page
# and page beyond it.
table_skeleton <- function(output_id, data, page_length) {
  rows <- declared_rows(data)
  build_table_skeleton(
    output_id,
    columns = declared_columns(data),
    numeric = declared_numeric(data),
    rows = if (is.null(rows)) page_length else min(rows, page_length),
    paged = is.null(rows) || rows > page_length
  )
}

#' @rdname declared_columns
#' @param output_id The id of the output the placeholder stands in for.
#' @param columns Column names, or \code{NULL} when they are not known.
#' @param numeric The columns the table will right-align.
#' @param rows How many rows to reserve.
#' @param paged Whether the table will show its row count and page buttons.
#' @keywords internal
build_table_skeleton <- function(output_id, columns = NULL, numeric = NULL,
                                 rows = 10L, paged = TRUE) {
  # A real table carrying the loaded table's own class and sortable
  # headers, so its header and rows are placed by the same rules and the
  # names do not move when the data lands. DataTables' own classes are
  # left off, because the tab download script finds tables by them.
  # Columns that cannot be named yet are drawn as three unnamed ones.
  known <- !is.null(columns) && length(columns) > 0L
  labels <- if (known) columns else rep(NA_character_, 3L)
  align <- ifelse(!is.na(labels) & labels %in% numeric, "dt-right", "")

  header <- htmltools::tags$thead(htmltools::tags$tr(
    lapply(seq_along(labels), function(j) {
      htmltools::tags$th(
        class = trimws(paste(align[[j]], "sorting")),
        if (is.na(labels[[j]])) skeleton_bar() else labels[[j]]
      )
    })
  ))
  body <- htmltools::tags$tbody(lapply(seq_len(rows), function(i) {
    htmltools::tags$tr(
      class = "phs-skeleton-row",
      lapply(seq_along(labels), function(j) {
        htmltools::tags$td(
          class = if (nzchar(align[[j]])) align[[j]],
          skeleton_bar()
        )
      })
    )
  }))

  pager <- if (isTRUE(paged)) {
    htmltools::tags$div(
      class = "phs-skeleton-pager",
      skeleton_bar("phs-skeleton-pager-info"),
      skeleton_bar("phs-skeleton-pager-buttons")
    )
  }

  skeleton_shell(
    output_id, "phs-skeleton--table",
    htmltools::div(
      class = "phs-skeleton-table-scroll",
      htmltools::tags$table(
        class = "table phs-data-table phs-skeleton-table",
        header, body
      )
    ),
    pager
  )
}

skeleton_bar <- function(class = NULL) {
  htmltools::tags$span(class = trimws(paste("phs-skeleton-cell", class)))
}

#' @rdname declared_columns
#' @keywords internal
build_chart_skeleton <- function(output_id) {
  # The drawing function could produce any kind of chart, so the glyph
  # moves between bars and a line rather than promising either. Heights
  # are fixed so the shape reads as data rather than as a pattern.
  heights <- c(30, 46, 38, 56, 44)
  width <- 14
  gap <- 8
  base <- 64
  x <- 8 + (seq_along(heights) - 1) * (width + gap)
  bars <- lapply(seq_along(heights), function(i) {
    htmltools::tags$rect(
      class = "phs-skeleton-bar",
      x = x[[i]], y = base - heights[[i]],
      width = width, height = heights[[i]], rx = 2
    )
  })
  points <- paste(x + width / 2, base - heights, sep = ",", collapse = " ")
  glyph <- htmltools::tags$svg(
    class = "phs-skeleton-chart-glyph",
    viewBox = "0 0 120 72",
    focusable = "false",
    htmltools::tags$g(class = "phs-skeleton-bars", bars),
    htmltools::tags$polyline(
      class = "phs-skeleton-line",
      points = points,
      pathLength = "100"
    )
  )
  skeleton_shell(output_id, "phs-skeleton--chart", glyph)
}

#' @rdname declared_columns
#' @keywords internal
build_kpi_skeleton <- function(output_id) {
  # Inline, so it sits on the line the figure will occupy and the card
  # keeps exactly the figure's height.
  skeleton_shell(output_id, "phs-skeleton--kpi", .tag = htmltools::tags$span)
}
