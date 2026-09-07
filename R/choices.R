#' Choice generators
#'
#' @description
#' Convenience helpers that build named character vectors suitable for the
#' \code{choices} parameter of \code{\link{phs_input_select}()} (and of the
#' filter wrappers that extend it). Both helpers return the familiar
#' \code{c(label = value)} shape so the result can be passed straight to
#' any select constructor.
#'
#' The two generators are \code{\link{phs_month_year_choices}()} for
#' month-by-month options and \code{\link{phs_quarter_choices}()} for calendar
#' or financial-year quarters.
#'
#' @name choice-helpers
NULL


#' Month-year choices
#'
#' @description
#' Creates a named character vector of month-year options. Labels are
#' human-readable (e.g., \code{"January 2024"}), and values are ISO-style
#' \code{"YYYY-MM"} strings.
#'
#' @param from Character or Date. Start month (\code{"2020-01"} or
#'   \code{"2020-01-01"}).
#' @param to Character or Date. End month. Defaults to the current month.
#' @param reverse Logical. If \code{TRUE}, most recent month first.
#'
#' @return A named character vector for \code{phs_input_select(choices=)}.
#'
#' @examples
#' \dontrun{
#' phs_input_select("Month",
#'   choices = phs_month_year_choices("2023-01", "2024-12"),
#'   rules = list(required = TRUE)
#' )
#' }
#'
#' @family choices
#' @export
phs_month_year_choices <- function(from, to = NULL, reverse = FALSE) {
  from_date <- as.Date(paste0(substr(as.character(from), 1, 7), "-01"))
  if (is.null(to)) {
    to_date <- as.Date(paste0(format(Sys.Date(), "%Y-%m"), "-01"))
  } else {
    to_date <- as.Date(paste0(substr(as.character(to), 1, 7), "-01"))
  }

  dates <- seq.Date(from_date, to_date, by = "month")
  labels <- format(dates, "%B %Y")
  values <- format(dates, "%Y-%m")

  choices <- stats::setNames(values, labels)
  if (reverse) rev(choices) else choices
}


#' Quarter choices
#'
#' @description
#' Creates a named character vector of calendar or financial-year
#' quarter options.
#'
#' @param from Character or Date. Start quarter (\code{"2020-Q1"} or
#'   \code{"2020-01"}).
#' @param to Character or Date. End quarter. Defaults to the current quarter.
#' @param financial Logical. \code{TRUE} for financial-year quarters
#'   (Q1 = Apr-Jun).
#' @param reverse Logical. If \code{TRUE}, most recent quarter first.
#'
#' @return A named character vector for \code{phs_input_select(choices=)}.
#'
#' @examples
#' \dontrun{
#' phs_input_select("Quarter", choices = phs_quarter_choices("2023-Q1", "2024-Q4"))
#' phs_input_select("Financial Quarter",
#'   choices = phs_quarter_choices("2023-Q1", "2024-Q4", financial = TRUE)
#' )
#' }
#'
#' @family choices
#' @export
phs_quarter_choices <- function(from, to = NULL, financial = FALSE,
                                reverse = FALSE) {
  parse_quarter <- function(x) {
    x <- as.character(x)
    if (grepl("Q", x, ignore.case = TRUE)) {
      parts <- strsplit(x, "-?[Qq]")[[1]]
      year <- as.integer(parts[1])
      q <- as.integer(parts[2])
    } else {
      d <- as.Date(paste0(substr(x, 1, 7), "-01"))
      year <- as.integer(format(d, "%Y"))
      month <- as.integer(format(d, "%m"))
      if (financial) {
        # Scottish FY: Apr=Q1, Jul=Q2, Oct=Q3, Jan=Q4
        q <- ((month - 4L) %% 12L) %/% 3L + 1L
        if (month < 4L) year <- year - 1L
      } else {
        q <- (month - 1L) %/% 3L + 1L
      }
    }
    list(year = year, quarter = q)
  }

  from_q <- parse_quarter(from)
  to_q <- if (is.null(to)) parse_quarter(Sys.Date()) else parse_quarter(to)

  results <- character(0)
  labels <- character(0)
  y <- from_q$year
  q <- from_q$quarter

  month_names <- if (financial) {
    list("Apr - Jun", "Jul - Sep", "Oct - Dec", "Jan - Mar")
  } else {
    list("Jan - Mar", "Apr - Jun", "Jul - Sep", "Oct - Dec")
  }

  while (y < to_q$year || (y == to_q$year && q <= to_q$quarter)) {
    value <- paste0(y, "-Q", q)
    label <- paste0(y, " Q", q, " (", month_names[[q]], ")")
    results <- c(results, value)
    labels <- c(labels, label)

    q <- q + 1L
    if (q > 4L) {
      q <- 1L
      y <- y + 1L
    }
  }

  choices <- stats::setNames(results, labels)
  if (reverse) rev(choices) else choices
}
