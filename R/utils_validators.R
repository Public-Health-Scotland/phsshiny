#' Input Validation Utilities
#'
#' @description
#' Functions for validating inputs to functions. These validators provide
#' consistent error messages and type checking across the package.
#'
#' @details
#' Each validator checks the type and properties of the input value,
#' and throws an error if the value is invalid. Validators include:
#' \itemize{
#'  \item \code{validate_string()}: Checks if input is a non-empty
#'   character string.
#'  \item \code{validate_logical()}: Checks if input is a single
#'   logical value (TRUE/FALSE).
#'  \item \code{validate_numeric()}: Checks if input is a single numeric
#'   value, optionally within a specified range.
#'  \item \code{validate_date()}: Checks if input is a Date or a
#'   character string that can be parsed as a date.
#'  \item \code{validate_list()}: Checks if input is a list, optionally
#'   containing required named elements.
#'  \item \code{validate_choice()}: Checks if input is one of a set
#'   of allowed values.
#'  \item \code{validate_data_frame()}: Checks if input is a data frame
#'   with required columns and minimum rows.
#'  \item \code{validate_file_path()}: Checks if input is a valid file
#'   path, optionally requiring existence and specific extensions.
#'  \item \code{validate_color()}: Checks if input is a valid colour
#'   string (hex or named).
#'  \item \code{validate_css_class()}: Checks if input is a valid CSS class
#'  string (one or more classes separated by spaces).
#'  \item \code{validate_html_id()}: Checks if input is a valid HTML ID string.
#'  \item \code{validate_url()}: Checks if input is a valid URL string.
#'  \item \code{validate_function()}: Checks if input is a function.
#' }
#'
#' @name validators
#' @keywords internal
NULL

#' Validate that a value is a non-empty string
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param allow_empty Logical. If TRUE, empty strings are allowed. Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @examples
#' \dontrun{
#' validate_string("hello", "title")
#' validate_string(NULL, "title", allow_null = TRUE)
#' }
#'
#' @keywords internal
validate_string <- function(x, arg_name,
                            allow_null = FALSE, allow_empty = FALSE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.character(x)) {
    stop(
      sprintf("'%s' must be a character string, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  if (length(x) != 1) {
    stop(
      sprintf(
        "'%s' must be a single string, not a character vector of length %d",
        arg_name,
        length(x)
      ),
      call. = FALSE
    )
  }

  if (!allow_empty && (is.na(x) || x == "")) {
    stop(
      sprintf("'%s' cannot be empty or NA", arg_name),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate that a value is a logical
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_logical <- function(x, arg_name, allow_null = FALSE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.logical(x)) {
    stop(
      sprintf("'%s' must be TRUE or FALSE, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  if (length(x) != 1) {
    stop(
      sprintf(
        "'%s' must be a single logical value, not a vector of length %d",
        arg_name,
        length(x)
      ),
      call. = FALSE
    )
  }

  if (is.na(x)) {
    stop(
      sprintf("'%s' cannot be NA", arg_name),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate that a value is numeric within range
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param min Numeric or NULL. Minimum allowed value. Default: NULL (no min).
#' @param max Numeric or NULL. Maximum allowed value. Default: NULL (no max).
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param allow_na Logical. If TRUE, NA values are allowed. Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_numeric <- function(x, arg_name, min = NULL, max = NULL,
                             allow_null = FALSE, allow_na = FALSE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.numeric(x)) {
    stop(
      sprintf("'%s' must be numeric, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  if (length(x) != 1) {
    stop(
      sprintf(
        "'%s' must be a single number, not a vector of length %d",
        arg_name,
        length(x)
      ),
      call. = FALSE
    )
  }

  if (is.na(x)) {
    if (allow_na) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NA", arg_name),
      call. = FALSE
    )
  }

  if (!is.null(min) && x < min) {
    stop(
      sprintf("'%s' must be >= %s, got %s", arg_name, min, x),
      call. = FALSE
    )
  }

  if (!is.null(max) && x > max) {
    stop(
      sprintf("'%s' must be <= %s, got %s", arg_name, max, x),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate a date value
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param allow_string Logical. If TRUE, character strings are converted to
#'   dates. Default: TRUE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_date <- function(x, arg_name,
                          allow_null = FALSE, allow_string = TRUE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  # If it's already a Date, return it
  if (inherits(x, "Date")) {
    return(invisible(x))
  }

  # Try to convert character to date
  if (allow_string && is.character(x)) {
    if (length(x) != 1) {
      stop(
        sprintf("'%s' must be a single date value", arg_name),
        call. = FALSE
      )
    }

    # Try common formats
    formats <- c("%Y-%m-%d", "%d/%m/%Y", "%d-%m-%Y", "%Y/%m/%d")
    for (fmt in formats) {
      result <- tryCatch(
        as.Date(x, format = fmt),
        error = function(e) NA
      )
      if (!is.na(result)) {
        return(result)
      }
    }

    stop(
      sprintf(
        "'%s' could not be parsed as a date. Use format YYYY-MM-DD. Got: '%s'",
        arg_name, x
      ),
      call. = FALSE
    )
  }

  stop(
    sprintf(
      "'%s' must be a Date or character string, not %s",
      arg_name,
      class(x)[1]
    ),
    call. = FALSE
  )
}

#' Validate that a value is a list
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param required_names Character vector. Names that must be present in list.
#'   Default: NULL (no required names).
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_list <- function(x, arg_name,
                          allow_null = FALSE, required_names = NULL) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.list(x)) {
    stop(
      sprintf("'%s' must be a list, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  if (!is.null(required_names)) {
    missing <- setdiff(required_names, names(x))
    if (length(missing) > 0) {
      stop(
        sprintf(
          "'%s' is missing required elements: %s",
          arg_name,
          paste(missing, collapse = ", ")
        ),
        call. = FALSE
      )
    }
  }

  invisible(x)
}

#' Validate that a value is one of allowed choices
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param choices Character vector. Allowed values.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_choice <- function(x, arg_name, choices, allow_null = FALSE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (length(x) != 1) {
    stop(
      sprintf("'%s' must be a single value", arg_name),
      call. = FALSE
    )
  }

  if (!x %in% choices) {
    stop(
      sprintf(
        "'%s' must be one of: %s. Got: '%s'",
        arg_name,
        paste(sprintf("'%s'", choices), collapse = ", "),
        x
      ),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate a data frame
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param required_cols Character vector. Column names that must be present.
#'   Default: NULL (no required columns).
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param min_rows Numeric. Minimum number of rows required. Default: 0.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_data_frame <- function(x, arg_name, required_cols = NULL,
                                allow_null = FALSE, min_rows = 0) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.data.frame(x)) {
    stop(
      sprintf("'%s' must be a data frame, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  if (!is.null(required_cols)) {
    missing <- setdiff(required_cols, names(x))
    if (length(missing) > 0) {
      stop(
        sprintf(
          "'%s' is missing required columns: %s",
          arg_name,
          paste(missing, collapse = ", ")
        ),
        call. = FALSE
      )
    }
  }

  if (nrow(x) < min_rows) {
    stop(
      sprintf(
        "'%s' must have at least %d rows, got %d",
        arg_name, min_rows, nrow(x)
      ),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate a file path
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param must_exist Logical. If TRUE, the file must exist. Default: TRUE.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param extensions Character vector. Allowed file extensions
#'   (e.g., c("yml", "yaml")). Default: NULL (any extension).
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_file_path <- function(x, arg_name, must_exist = TRUE,
                               allow_null = FALSE, extensions = NULL) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  x <- validate_string(x, arg_name)

  if (must_exist && !file.exists(x)) {
    stop(
      sprintf("File not found for '%s': %s", arg_name, x),
      call. = FALSE
    )
  }

  if (!is.null(extensions)) {
    ext <- tools::file_ext(x)
    if (!tolower(ext) %in% tolower(extensions)) {
      stop(
        sprintf(
          "'%s' must have extension %s, got '.%s'",
          arg_name,
          paste(sprintf("'.%s'", extensions), collapse = " or "),
          ext
        ),
        call. = FALSE
      )
    }
  }

  invisible(x)
}

#' Validate a colour value
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#' @param allow_named Logical. If TRUE, named colours (e.g., "red") are allowed.
#'   Default: TRUE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_color <- function(x, arg_name,
                           allow_null = FALSE, allow_named = TRUE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  x <- validate_string(x, arg_name)

  # Check if it's a valid hex colour
  is_hex <- grepl("^#[0-9A-Fa-f]{3}$|^#[0-9A-Fa-f]{6}$|^#[0-9A-Fa-f]{8}$", x)

  if (is_hex) {
    return(invisible(toupper(x)))
  }

  # Check if it's a valid named colour
  if (allow_named) {
    if (x %in% grDevices::colors()) {
      return(invisible(x))
    }
  }

  stop(
    sprintf(
      "'%s' must be a valid colour (i.e. '#FFFFFF' or named colour). Got: '%s'",
      arg_name, x
    ),
    call. = FALSE
  )
}

#' Validate a CSS class
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed Default: FALSE.
#' @param allow_empty Logical. If TRUE, empty strings are accepted.
#'   Default: TRUE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_css_class <- function(x, arg_name, allow_null = FALSE, allow_empty = TRUE) {
  # Handle NULL
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(NULL))
    }
    stop(
      sprintf("`%s` cannot be NULL.", arg_name),
      call. = FALSE
    )
  }

  # Check basic string
  validate_string(x, arg_name, allow_empty = allow_empty)

  # Allow empty string if permitted
  if (allow_empty && nchar(trimws(x)) == 0) {
    return(invisible(x))
  }

  # Split by whitespace and validate each class
  classes <- strsplit(trimws(x), "\\s+")[[1]]

  for (cls in classes) {
    # CSS class must start with letter, underscore, or hyphen
    # Can contain letters, digits, underscores, hyphens
    if (!grepl("^[a-zA-Z_-][a-zA-Z0-9_-]*$", cls)) {
      stop(
        sprintf(
          paste(
            '`%s` contains invalid CSS class "%s".',
            "Classes must start with a letter, underscore or hyphen, and",
            "contain only letters, digits, underscores and hyphens."
          ),
          arg_name, cls
        ),
        call. = FALSE
      )
    }
  }

  invisible(x)
}

#' Validate an HTML ID
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @details
#' HTML5 IDs must:
#' \itemize{
#'   \item Contain at least one character
#'   \item Not contain any space characters
#'   \item Be unique within the document (not checked by this function)
#' }
#'
#' For broader compatibility, this validator also enforces:
#' \itemize{
#'   \item Start with a letter
#'   \item Contain only letters, digits, underscores, hyphens, and colons
#' }
#'
#' @keywords internal
validate_html_id <- function(x, arg_name, allow_null = FALSE) {
  # Handle NULL
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(NULL))
    }
    stop(
      sprintf("`%s` cannot be NULL.", arg_name),
      call. = FALSE
    )
  }

  # Check basic string
  validate_string(x, arg_name)

  # Check for spaces
  if (grepl("\\s", x)) {
    stop(
      sprintf("`%s` cannot contain spaces.", arg_name),
      call. = FALSE
    )
  }

  # Validate ID format (HTML5 compatible with broader compatibility)
  # Start with letter, then letters/digits/underscores/hyphens/colons
  if (!grepl("^[a-zA-Z][a-zA-Z0-9_:-]*$", x)) {
    stop(
      sprintf(
        paste(
          "`%s` must be a valid HTML ID. It has to start with a letter and",
          "contain only letters, digits, underscores, hyphens and colons.",
          "Got: \"%s\"."
        ),
        arg_name, x
      ),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate a URL input
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed Default: FALSE.
#' @param protocols Character vector. Allowed URL protocols. Default:
#'   \code{c("http", "https")}.
#' @param require_protocol Logical. If TRUE, protocol is required. If FALSE,
#'   protocol-relative URLs (//example.com) are allowed Default: TRUE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_url <- function(
  x,
  arg_name,
  allow_null = FALSE,
  protocols = c("http", "https"),
  require_protocol = TRUE
) {
  # Handle NULL
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(NULL))
    }
    stop(
      sprintf("`%s` cannot be NULL.", arg_name),
      call. = FALSE
    )
  }

  # Check basic string
  validate_string(x, arg_name)

  # Build pattern
  protocols_pattern <- paste(protocols, collapse = "|")

  if (require_protocol) {
    pattern <- sprintf("^(%s)://[^\\s]+$", protocols_pattern)
  } else {
    pattern <- sprintf("^((%s):)?//[^\\s]+$", protocols_pattern)
  }

  if (!grepl(pattern, x, ignore.case = TRUE)) {
    stop(
      sprintf(
        "`%s` must be a valid URL with protocol (%s). Got: \"%s\".",
        arg_name, paste(protocols, collapse = " or "), x
      ),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate a function
#'
#' @param x Value to validate.
#' @param arg_name Character string. Name of the argument for error messages.
#' @param allow_null Logical. If TRUE, NULL values are allowed. Default: FALSE.
#'
#' @return The validated value invisibly, or throws an error.
#'
#' @keywords internal
validate_function <- function(x, arg_name, allow_null = FALSE) {
  if (is.null(x)) {
    if (allow_null) {
      return(invisible(x))
    }
    stop(
      sprintf("'%s' cannot be NULL", arg_name),
      call. = FALSE
    )
  }

  if (!is.function(x)) {
    stop(
      sprintf("'%s' must be a function, not %s", arg_name, class(x)[1]),
      call. = FALSE
    )
  }

  invisible(x)
}

#' Validate the data argument of a data component
#'
#' @description
#' The single place that decides what the \code{data} argument of a data
#' component may be. A data frame, a function returning a data frame for
#' reactive data, or a \code{\link{phs_data}()} declaration. A new
#' accepted shape is added here rather than in every component
#' constructor.
#'
#' A character value is refused with its own message, because the name of
#' a declaration is a plausible mistake and the fix is to pass the
#' declaration object.
#'
#' @param data The value passed as \code{data}.
#' @param arg_name Character. Argument name for the error message.
#' @param required Logical. When \code{TRUE}, \code{NULL} is rejected. When
#'   \code{FALSE}, \code{NULL} passes (the component has opted out of data).
#'
#' @return Invisibly \code{data}.
#' @keywords internal
validate_data_arg <- function(data, arg_name = "data", required = FALSE) {
  if (is.null(data)) {
    if (isTRUE(required)) {
      stop(sprintf("`%s` is required.", arg_name), call. = FALSE)
    }
    return(invisible(data))
  }
  if (is.character(data)) {
    stop(
      sprintf(
        "`%s` is a string. Pass the phs_data() declaration itself, not its name.",
        arg_name
      ),
      call. = FALSE
    )
  }
  if (inherits(data, "phs_pin_source")) {
    stop(
      sprintf(
        "`%s` is a pin source. Wrap it in phs_data() to declare the dataset.",
        arg_name
      ),
      call. = FALSE
    )
  }
  if (!is.data.frame(data) && !is.function(data) && !is_phs_data(data)) {
    stop(
      sprintf(
        "`%s` must be a data frame, a function returning one, or a phs_data() declaration.",
        arg_name
      ),
      call. = FALSE
    )
  }
  invisible(data)
}

#' Assert a condition with custom error message
#'
#' @param condition Logical. Condition that must be TRUE.
#' @param message Character string. Error message if condition is FALSE.
#'
#' @return NULL invisibly if condition is TRUE, throws an error otherwise.
#'
#' @examples
#' \dontrun{
#' assert_that(length(x) > 0, "Input must not be empty")
#' assert_that(inherits(x, "data.frame"), "Input must be a data frame")
#' }
#'
#' @keywords internal
assert_that <- function(condition, message) {
  if (!isTRUE(condition)) {
    stop(message, call. = FALSE)
  }
  invisible(NULL)
}

#' Check that every child of a container is a content descriptor
#'
#' Pages, sections and dashboards all hold a list of content descriptors,
#' and this is the one place that explains a wrong child, so the advice
#' reads the same wherever the mistake is made. Raw Shiny UI and plain
#' strings each get their own message because the fix differs from a
#' generic wrong type. Text and links to other pages belong in
#' phs_text(), and only UI the framework does not describe goes through
#' phs_custom().
#'
#' @param children List of candidate children.
#' @param where Character. Where the children were given, used in the
#'   message, for example "page 'Summary'" or "phs_section()".
#' @param hint Character or NULL. An extra sentence appended to every
#'   message, for a container with its own positional rules.
#'
#' @return Invisibly, NULL. Errors on the first child that is not a
#'   content descriptor.
#'
#' @keywords internal
#' @noRd
validate_content_children <- function(children, where, hint = NULL) {
  for (i in seq_along(children)) {
    child <- children[[i]]
    if (inherits(child, "phs_content")) next

    classes <- paste(class(child), collapse = "/")
    message <- if (inherits(child, c("shiny.tag", "shiny.tag.list"))) {
      sprintf(
        paste0(
          "Item %d in %s is raw Shiny UI ('%s'), not a content descriptor. ",
          "To add text or a link to another page, use phs_text(). ",
          "To include custom UI the framework does not describe, ",
          "wrap it in phs_custom()."
        ),
        i, where, classes
      )
    } else if (is.character(child)) {
      sprintf(
        paste0(
          "Item %d in %s is a character string, not a content descriptor. ",
          "Wrap text in phs_text()."
        ),
        i, where
      )
    } else {
      sprintf(
        paste0(
          "Item %d in %s must be a content descriptor ",
          "(phs_section, phs_table, phs_kpi, etc.), not '%s'."
        ),
        i, where, classes
      )
    }
    stop(paste(c(message, hint), collapse = " "), call. = FALSE)
  }
  invisible(NULL)
}


#' Validate children collected from ... with actionable error messages
#'
#' @description
#' Validates a list of children collected from \code{...}, distinguishing two
#' failure modes:
#'
#' \describe{
#'   \item{Named atomic child}{The name and value are shown and the user is told
#'     that unrecognised argument names fall into \code{...}. A "Did you mean?"
#'     hint is added when a close match exists in \code{known_params}.}
#'   \item{Unnamed wrong-type child}{The standard class-mismatch message is used,
#'     showing the position and actual class received.}
#' }
#'
#' @param children A named list produced by \code{list(...)}.
#' @param caller Character. The calling function name, used in error messages.
#' @param valid_classes Character vector. Allowed S3 classes for child elements.
#' @param known_params Character vector or \code{NULL}. Named formal parameters
#'   of the calling function (excluding \code{...}), used for "Did you mean?"
#'   suggestions via approximate matching.
#'
#' @return \code{children} invisibly if all pass, otherwise throws an error.
#'
#' @keywords internal
check_children <- function(children, caller, valid_classes, known_params = NULL) {
  if (length(children) == 0L) {
    return(invisible(children))
  }

  child_names <- names(children)

  for (i in seq_along(children)) {
    child <- children[[i]]
    is_valid <- any(vapply(
      valid_classes,
      function(cls) inherits(child, cls),
      logical(1L)
    ))
    if (is_valid) next

    child_name <- if (!is.null(child_names) && nzchar(child_names[[i]])) {
      child_names[[i]]
    } else {
      NULL
    }

    # ── Named atomic: almost certainly a mistyped parameter name ──────────────
    if (!is.null(child_name) && is.atomic(child)) {
      value_preview <- if (is.character(child)) {
        val <- child[[1L]]
        if (nchar(val) > 60L) {
          paste0('"', substr(val, 1L, 60L), '..."')
        } else {
          paste0('"', val, '"')
        }
      } else {
        deparse(child, width.cutoff = 60L)[[1L]]
      }

      suggestion <- ""
      if (!is.null(known_params) && length(known_params) > 0L) {
        matches <- agrep(child_name, known_params,
          value = TRUE, max.distance = 0.3
        )
        if (length(matches) > 0L) {
          suggestion <- sprintf(
            "\n  Did you mean: '%s'?",
            paste(matches, collapse = "', '")
          )
        }
      }

      stop(
        sprintf(
          paste0(
            "%s() received an unrecognised argument name: '%s'.\n",
            "  Value: %s\n",
            "  Unrecognised named arguments fall into ... and are treated as\n",
            "  child descriptors. Check the spelling of all named arguments",
            " to %s().%s"
          ),
          caller, child_name, value_preview, caller, suggestion
        ),
        call. = FALSE
      )
    }

    # ── Unnamed / wrong-type child ─────────────────────────────────────────────
    stop(
      sprintf(
        "%s() child %d must be %s. Got: '%s'",
        caller, i,
        paste(valid_classes, collapse = " / "),
        paste(class(child), collapse = "/")
      ),
      call. = FALSE
    )
  }

  invisible(children)
}
