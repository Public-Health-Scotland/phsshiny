# What a component can say about its data before any of it is read. The
# order is the one section 10 of the data-layer design sets out: a
# contract knows the columns without a row being read, data already in
# memory can be asked directly, and a deferred origin with no contract
# can only be given a shape that fits anything.

#' The column names a component can show before its data is read
#'
#' @param data Whatever a component holds: a declaration, a data frame,
#'   a function, or \code{NULL}.
#' @return A character vector of column names, or \code{NULL} when
#'   nothing can be known yet.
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


# Every placeholder carries the id of the output it stands in for, so the
# browser can take it away once that output has rendered, and is hidden
# from assistive technology, which hears the card's own busy state
# instead.
skeleton_shell <- function(output_id, class, ...) {
  htmltools::tags$div(
    class = paste("phs-skeleton", class),
    `data-phs-skeleton-for` = output_id,
    `aria-hidden` = "true",
    ...
  )
}

#' @rdname declared_columns
#' @keywords internal
build_table_skeleton <- function(output_id, columns = NULL, rows = 5L) {
  header <- if (!is.null(columns) && length(columns) > 0L) {
    htmltools::tags$div(
      class = "phs-skeleton-head",
      lapply(columns, function(col) {
        htmltools::tags$span(class = "phs-skeleton-col", col)
      })
    )
  }
  width <- max(length(columns), 1L)
  body <- lapply(seq_len(rows), function(i) {
    htmltools::tags$div(
      class = "phs-skeleton-row",
      lapply(seq_len(width), function(j) {
        htmltools::tags$span(class = "phs-skeleton-cell")
      })
    )
  })
  skeleton_shell(output_id, "phs-skeleton--table", header, body)
}

#' @rdname declared_columns
#' @keywords internal
build_chart_skeleton <- function(output_id) {
  skeleton_shell(output_id, "phs-skeleton--chart")
}

#' @rdname declared_columns
#' @keywords internal
build_kpi_skeleton <- function(output_id) {
  skeleton_shell(output_id, "phs-skeleton--kpi")
}
