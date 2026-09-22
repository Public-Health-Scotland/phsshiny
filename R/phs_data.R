# Data declarations
#
# A dataset is declared once with phs_data() and held by the components
# that show it. The framework reads the declaration's id, origin and
# contract without executing anything. Rows are read on first use through
# a process-wide store, so every session on a worker shares one read.

.phs_data_roles <- c("release", "reference", "derived")
.phs_file_readers <- c("rds", "csv", "parquet")

#' Declare a dataset an application shows
#'
#' @description
#' A declaration names a dataset once, records where it comes from and,
#' optionally, the contract that describes its shape. Pass the returned
#' object as the \code{data} argument of \code{\link{phs_kpi}()},
#' \code{\link{phs_table}()}, \code{\link{phs_chart}()} or
#' \code{\link{phs_custom}()}. The framework collects every declaration
#' an application holds, reads each origin once per process, and shares
#' the result across sessions. Rows are read the first time a component
#' on a page the reader is looking at asks for them, not when the
#' application is built, and are then held for every later session on
#' that process.
#'
#' A zero-argument function is called once per process. A function that
#' reads something which changes while the application is running will
#' not see the change until the process restarts, so use a file or pin
#' origin for data that is refreshed in place.
#'
#' The data frame a declaration produces is shared by every session and
#' every component that holds the declaration, so it must be treated as
#' read-only and never modified in place.
#'
#' @param name Character. The human-readable name of the dataset.
#' @param source Where the data comes from: a data frame, a path to an
#'   \code{.rds}, \code{.csv} or \code{.parquet} file, a zero-argument
#'   function returning a data frame, or \code{\link{phs_pin_source}()}.
#'   A \code{shiny::reactive()} is refused, because a reactive built when
#'   the application is assembled cannot be shared across sessions.
#' @param id Character or \code{NULL}. Identifier used to share the
#'   dataset between components. Derived from \code{name} when \code{NULL}.
#' @param contract A \code{\link{phs_data_contract}()}, a path to a
#'   contract file, or \code{NULL}. With \code{NULL} and a file origin,
#'   a contract file beside the data (same name, \code{.contract.yml}) is
#'   used when one exists, and nothing is required when it does not.
#' @param role Character. \code{"release"} for the data the publication
#'   is about, \code{"reference"} for lookups and geographies,
#'   \code{"derived"} for rollups built from a release dataset.
#' @param metadata A \code{\link{phs_data_metadata}()} record or \code{NULL}.
#'
#' @return An object of class \code{phs_data}.
#' @seealso \code{\link{phs_data_source}()}, which records inside a
#'   contract which upstream collection a data product was built from.
#'   Where an application reads its rows from is this function.
#' @family data
#' @export
phs_data <- function(name, source, id = NULL, contract = NULL,
                     role = c("release", "reference", "derived"),
                     metadata = NULL) {
  validate_string(name, "name")
  if (is.null(id) && !grepl("[A-Za-z0-9]", name)) {
    stop(
      sprintf(
        "`name` '%s' has no letters or digits to build an id from. Give `id` explicitly.",
        name
      ),
      call. = FALSE
    )
  }
  id <- resolve_descriptor_id(id, name)
  if (length(role) > 1L) role <- role[[1L]]
  validate_choice(role, "role", .phs_data_roles)
  if (!is.null(metadata) && !inherits(metadata, "phs_data_metadata")) {
    stop("`metadata` must be built with phs_data_metadata().", call. = FALSE)
  }

  origin <- classify_origin(source)
  # Forward slashes on every platform, because the contract found beside a
  # file is built with file.path(), which writes them on Windows too, and a
  # declaration holds both paths in one form.
  path <- if (origin == "file") {
    normalizePath(source, winslash = "/", mustWork = FALSE)
  }
  contract <- resolve_declared_contract(contract, origin, path, name)

  structure(
    list(
      id = id, name = name, source = source, origin = origin, path = path,
      contract = contract, role = role, metadata = metadata
    ),
    class = c("phs_data", "phs_descriptor")
  )
}

#' @rdname phs_data
#' @param x Any object.
#' @export
is_phs_data <- function(x) inherits(x, "phs_data")

#' Name a pinned dataset as a data origin
#'
#' @description
#' Points \code{\link{phs_data}()} at a pin on a pins board. The pin is
#' read once per process at its resolved version, never at a floating
#' name, so two sessions cannot show two editions of one publication.
#' Requires the pins package when the application runs.
#'
#' A character \code{board} is taken as a folder board, the arrangement
#' most deployments start from. Pass a board object for anything else.
#'
#' @param board A pins board, or the path of a folder board.
#' @param name Character. The pin name.
#' @param version Character or \code{NULL}. A specific version. With
#'   \code{NULL} the newest version at first read is fixed for the process.
#' @return An object of class \code{phs_pin_source}.
#' @family data
#' @export
phs_pin_source <- function(board, name, version = NULL) {
  if (is.character(board)) {
    validate_string(board, "board")
  } else if (!inherits(board, "pins_board")) {
    stop(
      "`board` must be the path of a folder board, or a pins board object.",
      call. = FALSE
    )
  }
  validate_string(name, "name")
  validate_string(version, "version", allow_null = TRUE)
  structure(
    list(board = board, name = name, version = version),
    class = "phs_pin_source"
  )
}

# One place decides what a source is. A reactive is refused rather than
# accepted and shared, because sharing one session's reactive value with
# every other session is the failure this layer exists to prevent.
classify_origin <- function(source) {
  if (inherits(source, "reactive") || inherits(source, "reactiveExpr")) {
    stop(
      "`source` is a shiny reactive. Pass a zero-argument function that ",
      "returns the data frame instead, so the data can be read once and ",
      "shared across sessions.",
      call. = FALSE
    )
  }
  if (is.data.frame(source)) {
    return("frame")
  }
  if (inherits(source, "phs_pin_source")) {
    return("pin")
  }
  if (is.function(source)) {
    if (length(formals(source)) > 0L) {
      stop("`source` must be a zero-argument function returning a data frame.",
        call. = FALSE
      )
    }
    return("function")
  }
  if (is.character(source) && length(source) == 1L && !is.na(source)) {
    ext <- tolower(tools::file_ext(source))
    if (!ext %in% .phs_file_readers) {
      stop(
        sprintf(
          "`source` points to a %s file. Supported files: rds, csv, parquet.",
          if (nzchar(ext)) paste0(".", ext) else "no-extension"
        ),
        call. = FALSE
      )
    }
    return("file")
  }
  stop(
    "`source` must be a data frame, a file path, a zero-argument function, ",
    "or phs_pin_source().",
    call. = FALSE
  )
}

# A contract is an object, a path, or found beside a file origin. Finding
# nothing beside the data is not an error, because an author who owns
# both sides may build the contract in place instead.
resolve_declared_contract <- function(contract, origin, path, name) {
  if (inherits(contract, "phs_data_contract")) {
    return(contract)
  }
  if (is.character(contract)) {
    validate_string(contract, "contract")
    if (!file.exists(contract)) {
      # The dataset name is carried in because this fires while the
      # declaration is still being built, with no surrounding context in
      # the message to say which dataset the author meant.
      stop(
        sprintf("Dataset '%s': contract file not found at %s.", name, contract),
        call. = FALSE
      )
    }
    return(contract)
  }
  if (!is.null(contract)) {
    stop("`contract` must be a phs_data_contract(), a file path, or NULL.",
      call. = FALSE
    )
  }
  if (identical(origin, "file")) {
    return(contract_path_for(path))
  }
  NULL
}

#' The contract a declaration carries, as an object
#'
#' @description
#' A declaration holds its contract either as an object or as a path to a
#' contract file, and a file origin with no contract given holds the path
#' a contract would sit at beside the data. That last case is a dataset
#' with no contract rather than a fault, so a path that names no file
#' resolves to nothing to check.
#'
#' @param declaration A \code{phs_data} object.
#' @return A \code{\link{phs_data_contract}()} object, or \code{NULL} when
#'   the declaration has no contract to check against.
#' @keywords internal
contract_object <- function(declaration) {
  contract <- declaration$contract
  if (is.null(contract)) {
    return(NULL)
  }
  if (inherits(contract, "phs_data_contract")) {
    return(contract)
  }
  if (!file.exists(contract)) {
    return(NULL)
  }
  tryCatch(
    read_data_contract(contract),
    error = function(e) {
      stop(
        sprintf(
          "Dataset '%s' has a contract at %s that could not be read. %s",
          declaration$name, contract, conditionMessage(e)
        ),
        call. = FALSE
      )
    }
  )
}


#' Check a declaration's rows against its contract
#'
#' @description
#' Runs the contract check and applies the policy the configuration asks
#' for. At the \code{report} level the developer is told through
#' \code{dev_inform()} and the application carries on, at the
#' \code{block} level it stops with the dataset named. A reader is told
#' nothing at either level, because a mismatch is a question for the
#' people who build and deploy the application rather than for the person
#' reading it.
#'
#' @param data A data frame, the rows that were read.
#' @param declaration The \code{phs_data} object they were read for.
#' @param config List or \code{NULL}. Forwarded to
#'   \code{\link{contract_level}()}.
#' @return The findings, invisibly. Empty when the data matches or the
#'   declaration carries no contract.
#' @keywords internal
check_declared_data <- function(data, declaration, config = NULL) {
  contract <- contract_object(declaration)
  if (is.null(contract)) {
    return(invisible(list()))
  }
  invisible(report_contract_mismatch(
    data = data,
    contract = contract,
    source_label = declaration$name,
    level = contract_level(config)
  ))
}

#' Confirm a declaration's origin can be reached
#'
#' @description
#' Run once when the application is built, so a missing file stops the
#' start with one line that names the declaration, the path and the kind
#' of origin. On the platform that line is read in a log with nothing
#' around it. Rows are not read here.
#'
#' @param declaration A \code{phs_data} object.
#' @return \code{declaration}, invisibly.
#' @keywords internal
check_origin_exists <- function(declaration) {
  if (identical(declaration$origin, "file") && !file.exists(declaration$path)) {
    stop(
      sprintf(
        "Dataset '%s' cannot be read because %s, its file origin, does not exist.",
        declaration$name, declaration$path
      ),
      call. = FALSE
    )
  }
  if (identical(declaration$origin, "pin") && !requireNamespace("pins", quietly = TRUE)) {
    stop(
      sprintf(
        "Dataset '%s' is a pin origin and needs the pins package installed.",
        declaration$name
      ),
      call. = FALSE
    )
  }
  invisible(declaration)
}

# The process store. One per R process, sized from configuration, so a
# long-running worker cannot grow without bound.
.phs_data_env <- new.env(parent = emptyenv())

#' The process-wide data store
#'
#' @description
#' One store per R process, created on first use and sized from
#' \code{data.process_cache_mb}, so a worker that serves many sessions
#' holds one copy of each dataset and cannot grow without bound.
#'
#' @return A \code{cachem} memory cache.
#' @keywords internal
process_data_store <- function() {
  store <- .phs_data_env$store
  if (is.null(store)) {
    mb <- phs_config_get("data.process_cache_mb")
    store <- cachem::cache_mem(max_size = as.numeric(mb) * 1024^2)
    .phs_data_env$store <- store
  }
  store
}

#' Drop the process-wide data store
#'
#' @description
#' Clears the store so the next read builds a fresh one. Used by tests
#' that need a known-empty store.
#'
#' @return \code{NULL}, invisibly.
#' @keywords internal
reset_process_data_store <- function() {
  .phs_data_env$store <- NULL
  invisible(NULL)
}

#' Cache key for a declaration's origin
#'
#' @description
#' A file keys on its path, modification time and size, so an edited file
#' is read again and an unchanged one is not. A function keys on the
#' declaration id, so it runs once per process. A pin keys on board, name
#' and resolved version. A frame is already in memory and has no key.
#'
#' Those parts are hashed into a single lowercase alphanumeric string,
#' because the store only accepts keys of that shape and a file path
#' carries characters it rejects.
#'
#' Where the filesystem records modification time in whole seconds, a
#' replacement file of the same size written within the same second
#' keys the same way, and the stored copy is returned instead.
#'
#' @param declaration A \code{phs_data} object.
#' @return A single string, or \code{NULL} for a frame origin.
#' @keywords internal
origin_cache_key <- function(declaration) {
  parts <- switch(declaration$origin,
    file = {
      info <- file.info(declaration$path)
      c("file", declaration$path, as.character(as.numeric(info$mtime)), as.character(info$size))
    },
    "function" = c("function", declaration$id),
    pin = {
      source <- declaration$source
      c(
        "pin", pin_board_label(source$board), source$name,
        source$version %||% "latest"
      )
    },
    NULL
  )
  if (is.null(parts)) {
    return(NULL)
  }
  rlang::hash(paste(parts, collapse = "|"))
}

# A board object has no name of its own, so its class and a hash of its
# contents stand in, which is enough to tell two boards apart.
pin_board_label <- function(board) {
  if (is.character(board)) {
    return(board)
  }
  paste(class(board)[1], rlang::hash(board), sep = ":")
}

#' Read a declared dataset through the process store
#'
#' @param declaration A \code{phs_data} object.
#' @return A data frame.
#' @keywords internal
read_declared_data <- function(declaration) {
  if (identical(declaration$origin, "frame")) {
    # A frame's rows are already resident, so there is nothing to read
    # and no store entry to fill. Its contract is checked when the
    # application is built instead.
    return(declaration$source)
  }
  key <- origin_cache_key(declaration)
  store <- process_data_store()
  if (store$exists(key)) {
    cached <- store$get(key)
    # The store can drop a key between the check and the read, so the
    # sentinel it returns for a missing key falls through to a read
    # rather than reaching a component as if it were the data.
    if (!inherits(cached, "key_missing")) {
      return(cached)
    }
  }
  value <- read_origin(declaration)
  if (!is.data.frame(value)) {
    stop(
      sprintf("Dataset '%s' did not produce a data frame.", declaration$name),
      call. = FALSE
    )
  }
  # Checked here rather than on every access, so the cost is paid on the
  # read that fills the store and every later use of the same dataset on
  # this worker is free. Checked before the value is stored, so a
  # dataset that stops the application at the block level is not left in
  # the store for the next session to find.
  check_declared_data(value, declaration)
  store$set(key, value)
  if (!store$exists(key)) {
    # The store discards anything larger than its ceiling as soon as it
    # is written, so say so once rather than let the origin be read
    # again on every use with nothing to explain it.
    dev_inform(
      c(
        "!" = sprintf(
          "Dataset '%s' is larger than data.process_cache_mb allows.",
          declaration$name
        ),
        "i" = "It is read from its origin again each time it is used."
      ),
      .id = paste0("phs_data_uncached_", declaration$id)
    )
  }
  value
}

read_origin <- function(declaration) {
  switch(declaration$origin,
    "function" = declaration$source(),
    file = read_data_file(declaration$path),
    pin = read_pin_origin(declaration$source),
    stop("Unknown origin.", call. = FALSE)
  )
}

read_data_file <- function(path) {
  switch(tolower(tools::file_ext(path)),
    rds = readRDS(path),
    csv = utils::read.csv(path, stringsAsFactors = FALSE, check.names = FALSE),
    parquet = {
      if (!requireNamespace("nanoparquet", quietly = TRUE)) {
        stop("Reading a .parquet file needs the nanoparquet package installed.",
          call. = FALSE
        )
      }
      nanoparquet::read_parquet(path)
    }
  )
}

read_pin_origin <- function(source) {
  if (!requireNamespace("pins", quietly = TRUE)) {
    stop("A pin origin needs the pins package installed.", call. = FALSE)
  }
  board <- source$board
  if (is.character(board)) board <- pins::board_folder(board)
  pins::pin_read(board, source$name, version = source$version)
}
