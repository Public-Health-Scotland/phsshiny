# Tests for filter application utilities
# Tests apply_page_filters, apply_single_filter, phs_get_active_filters, etc.

test_that("apply_single_filter works with == operator", {
  df <- data.frame(
    Board = c("A", "B", "A", "C"),
    Value = 1:4
  )

  filter_spec <- list(
    id = "board",
    column = "Board",
    operator = "==",
    value = "A"
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(result$Board, c("A", "A"))
  expect_equal(result$Value, c(1, 3))
})

test_that("apply_single_filter works with %in% operator", {
  df <- data.frame(
    Board = c("A", "B", "C", "D"),
    Value = 1:4
  )

  filter_spec <- list(
    id = "board",
    column = "Board",
    operator = "%in%",
    value = c("A", "C")
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(result$Board, c("A", "C"))
})

test_that("apply_single_filter returns empty dataframe when no values match", {
  df <- data.frame(
    Board = c("A", "B", "C"),
    Value = 1:3
  )

  filter_spec <- list(
    id = "board",
    column = "Board",
    operator = "%in%",
    value = character(0)  # Empty selection
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 0)
  expect_equal(ncol(result), 2)
  expect_equal(names(result), c("Board", "Value"))
})

test_that("apply_single_filter works with between operator", {
  df <- data.frame(
    Year = c(2020, 2021, 2022, 2023, 2024),
    Value = 1:5
  )

  filter_spec <- list(
    id = "year",
    column = "Year",
    operator = "between",
    value = c(2021, 2023)
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 3)
  expect_equal(result$Year, c(2021, 2022, 2023))
})

test_that("apply_single_filter validates between operator value length", {
  df <- data.frame(Year = 2020:2024, Value = 1:5)

  filter_spec <- list(
    id = "year",
    column = "Year",
    operator = "between",
    value = 2021  # Invalid: length 1
  )

  expect_error(
    apply_single_filter(df, filter_spec),
    "'between' operator requires value of length 2"
  )
})

test_that("apply_single_filter works with date_between operator", {
  df <- data.frame(
    Date = as.Date(c("2020-01-01", "2021-06-01", "2022-12-01", "2023-06-01")),
    Value = 1:4
  )

  filter_spec <- list(
    id = "date",
    column = "Date",
    operator = "date_between",
    value = c(as.Date("2021-01-01"), as.Date("2022-12-31"))
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(as.character(result$Date), c("2021-06-01", "2022-12-01"))
})

test_that("apply_single_filter works with custom operator", {
  df <- data.frame(
    Value = c(5, 15, 25, 35),
    Category = c("A", "B", "A", "B")
  )

  custom_func <- function(data, threshold) {
    data[data$Value > threshold, ]
  }

  filter_spec <- list(
    id = "custom",
    column = "Value",  # Custom filters can still have a column for reference
    operator = "custom",
    value = 20,
    filter_func = custom_func
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(result$Value, c(25, 35))
})

test_that("apply_single_filter errors on missing column", {
  df <- data.frame(Board = c("A", "B"), Value = 1:2)

  filter_spec <- list(
    id = "region",
    column = "Region",  # Column doesn't exist
    operator = "==",
    value = "North"
  )

  expect_error(
    apply_single_filter(df, filter_spec),
    "Column 'Region' not found in data"
  )
})

test_that("apply_single_filter excludes NA rows with == operator", {
  df <- data.frame(
    Board = c("A", NA, "A", "C", NA),
    Value = 1:5
  )

  filter_spec <- list(
    id = "board",
    column = "Board",
    operator = "==",
    value = "A"
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(result$Board, c("A", "A"))
  expect_equal(result$Value, c(1, 3))
})

test_that("apply_single_filter excludes NA rows with between operator", {
  df <- data.frame(
    Year = c(2020, NA, 2022, 2023, NA),
    Value = 1:5
  )

  filter_spec <- list(
    id = "year",
    column = "Year",
    operator = "between",
    value = c(2020, 2023)
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 3)
  expect_equal(result$Year, c(2020, 2022, 2023))
})

test_that("apply_single_filter excludes NA rows with date_between operator", {
  df <- data.frame(
    Date = as.Date(c("2021-01-01", NA, "2022-06-01", NA)),
    Value = 1:4
  )

  filter_spec <- list(
    id = "date",
    column = "Date",
    operator = "date_between",
    value = c(as.Date("2020-01-01"), as.Date("2023-12-31"))
  )

  result <- apply_single_filter(df, filter_spec)

  expect_equal(nrow(result), 2)
  expect_equal(as.character(result$Date), c("2021-01-01", "2022-06-01"))
})

test_that("apply_single_filter errors on unknown operator", {
  df <- data.frame(Board = c("A", "B"), Value = 1:2)

  filter_spec <- list(
    id = "board",
    column = "Board",
    operator = "unknown_op",  # Invalid operator
    value = "A"
  )

  expect_error(
    apply_single_filter(df, filter_spec),
    "Unknown filter operator: 'unknown_op'"
  )
})

test_that("format_kpi_value formats numbers correctly", {
  expect_equal(format_kpi_value(1234.56, "number"), "1,235")
  expect_equal(format_kpi_value(1000000, "number"), "1,000,000")
  expect_equal(format_kpi_value(0, "number"), "0")
})

test_that("format_kpi_value formats percentages correctly", {
  expect_equal(format_kpi_value(0.123, "percent"), "12.3%")
  expect_equal(format_kpi_value(0.5, "percent"), "50.0%")
  expect_equal(format_kpi_value(1, "percent"), "100.0%")
})

test_that("format_kpi_value formats currency correctly", {
  result <- format_kpi_value(1234.56, "currency")
  expect_true(grepl("1,234.56", result))
  expect_true(grepl("\u00A3", result) || grepl("£", result))
})

test_that("format_kpi_value handles NA and NULL", {
  expect_equal(format_kpi_value(NA, "number"), "\u2014")
  expect_equal(format_kpi_value(NULL, "number"), "\u2014")
  expect_equal(format_kpi_value(NA, "percent"), "\u2014")
})

test_that("format_kpi_value returns the dash for non-scalar input", {
  # aggregate_column() can return a zero-length value
  expect_equal(format_kpi_value(numeric(0), "number"), "\u2014")
  expect_equal(format_kpi_value(c(1, 2), "number"), "\u2014")
})

test_that("format_kpi_value supports none format", {
  expect_equal(format_kpi_value(1234.56, "none"), "1234.56")
  expect_equal(format_kpi_value(100, "none"), "100")
})


test_that("phs_get_active_filters returns expected structure", {
  # This function requires a Shiny session with userData
  # We can only test the function signature here
  expect_true(is.function(phs_get_active_filters))
  expect_equal(names(formals(phs_get_active_filters)), c("session", "page_id"))
})

test_that("get_all_active_filters has correct signature", {
  expect_true(is.function(get_all_active_filters))
  expect_equal(
    names(formals(get_all_active_filters)),
    c("session", "page_id", "section_id")
  )
})

test_that("apply_page_filters returns df unchanged when no filter keys present", {
  df <- data.frame(Board = c("A", "B"), Value = 1:2)
  # Mock session with no filter keys
  mock_session <- list(userData = list(other_key = 1))
  result <- apply_page_filters(df, mock_session, page_id = "page1")
  expect_equal(result, df)
})

test_that("apply_page_filters applies page-scoped filter keys", {
  df <- data.frame(Board = c("A", "B", "A"), Value = 1:3)

  filter_spec <- list(id = "board", column = "Board", operator = "==", value = "A")
  mock_session <- list(
    userData = list(
      page1_filter_board = function() filter_spec,
      .phs_filter_registry = list(
        page1_filter_board = list(id = "board", key = "page1_filter_board",
                                  scope = "page", owner = "page1")
      )
    )
  )

  result <- apply_page_filters(df, mock_session, page_id = "page1")
  expect_equal(nrow(result), 2)
  expect_true(all(result$Board == "A"))
})

test_that("apply_page_filters applies global filter keys before page keys", {
  df <- data.frame(Board = c("A", "B", "A"), Year = c(2020, 2020, 2021))

  global_spec <- list(id = "board", column = "Board", operator = "==", value = "A")
  page_spec   <- list(id = "year", column = "Year", operator = "==", value = 2021)

  mock_session <- list(
    userData = list(
      global_filter_board = function() global_spec,
      page1_filter_year   = function() page_spec,
      .phs_filter_registry = list(
        global_filter_board = list(id = "board", key = "global_filter_board",
                                   scope = "global", owner = NA_character_),
        page1_filter_year   = list(id = "year", key = "page1_filter_year",
                                   scope = "page", owner = "page1")
      )
    )
  )

  result <- apply_page_filters(df, mock_session, page_id = "page1")
  # Global filters Board == "A", page filter Year == 2021: only row 3 matches
  expect_equal(nrow(result), 1)
  expect_equal(result$Board, "A")
  expect_equal(result$Year, 2021)
})

test_that("apply_page_filters skips NULL filter reactives (inactive/all-selected)", {
  df <- data.frame(Board = c("A", "B", "A"), Value = 1:3)

  mock_session <- list(
    userData = list(
      global_filter_board = function() NULL  # NULL means "All" — no filter
    )
  )

  result <- apply_page_filters(df, mock_session, page_id = "page1")
  expect_equal(nrow(result), 3)  # Unchanged
})

test_that("make_filtered_reactive returns a function", {
  df <- data.frame(x = 1:5)
  result <- make_filtered_reactive(df, filters = "all", context = list())
  expect_true(is.function(result))
})

test_that("make_filtered_reactive handles NULL filters (opt-out)", {
  df <- data.frame(x = 1:5)
  # When filters = NULL, the factory still returns a function

  result <- make_filtered_reactive(df, filters = NULL, context = list())
  expect_true(is.function(result))
})


# ==============================================================================
# spec_to_input_value
# ==============================================================================

test_that("spec_to_input_value returns default when spec is NULL", {
  f <- phs_filter_select("board", "Board", "Board", c("A", "B"),
                          selected = "A", all_option = NULL)
  result <- spec_to_input_value(NULL, f)
  expect_equal(result, "A")  # Default is filter$selected
})

test_that("spec_to_input_value extracts value from select spec", {
  f    <- phs_filter_select("board", "Board", "Board", c("A", "B"),
                             multiple = TRUE, all_option = NULL)
  spec <- list(id = "board", column = "Board", operator = "%in%", value = c("A"))
  expect_equal(spec_to_input_value(spec, f), c("A"))
})

test_that("spec_to_input_value extracts value from range spec", {
  f    <- phs_filter_range("year", "Year", "Year", min = 2020, max = 2024,
                            value = c(2020, 2024))
  spec <- list(id = "year", column = "Year", operator = "between", value = c(2021, 2023))
  expect_equal(spec_to_input_value(spec, f), c(2021, 2023))
})

test_that("spec_to_input_value extracts value from date_range spec", {
  f    <- phs_filter_range_date("dt", "Date", "Date",
                                 start = as.Date("2020-01-01"),
                                 end   = as.Date("2024-12-31"),
                                 value = c(as.Date("2020-01-01"), as.Date("2024-12-31")))
  spec <- list(id = "dt", column = "Date", operator = "date_between",
               value = c(as.Date("2021-06-01"), as.Date("2022-06-01")))
  result <- spec_to_input_value(spec, f)
  expect_equal(result, c(as.Date("2021-06-01"), as.Date("2022-06-01")))
})

test_that("spec_to_input_value returns descriptor default for unknown class", {
  f        <- phs_filter_select("x", "X", "X", c("A", "B"), selected = "A",
                                 all_option = NULL)
  class(f) <- "unknown_class"  # Force unknown class
  spec     <- list(value = "B")
  # Falls through to get_default_input_value which will return NULL for unknown class
  result   <- spec_to_input_value(spec, f)
  expect_null(result)
})


# ============================================================================
# find_filter_keys — single source of truth for scope-aware key lookups
# ============================================================================

find_filter_keys <- phsshiny:::find_filter_keys

# Build a lightweight session stub. session$userData has to behave like
# an environment that names() can list. Each key is also entered in the
# filter registry, which is what find_filter_keys() actually reads. Scope
# and owner are derived from the key using the package's own convention:
# "global_filter_*" is app level, "comp_*_filter_*" is component level, and
# anything else belongs to the page named by its prefix.
make_session_with_keys <- function(keys) {
  ud <- new.env(parent = emptyenv())
  sess <- list(userData = ud)
  for (nm in keys) {
    local({
      key <- nm
      id  <- sub(".*_filter_", "", key)
      assign(key, function() list(id = id, column = "X",
                                  operator = "==", value = "v"),
             envir = ud)
      owner <- sub("_filter_.*$", "", key)
      context <- if (startsWith(key, "global_filter_")) {
        list(filter_prefix = "global_filter_")
      } else if (startsWith(key, "comp_")) {
        list(scope = "component", component_id = owner)
      } else {
        list(page_id = owner)
      }
      phsshiny:::record_filter_key(sess, key, id, context)
    })
  }
  sess
}

test_that("find_filter_keys returns global, page and component scopes", {
  sess <- make_session_with_keys(c(
    "global_filter_year",
    "surveillance_filter_board",
    "comp_p1s2c1_filter_admissions"
  ))
  km <- find_filter_keys(sess,
                         scopes       = c("global", "page", "component"),
                         page_id      = "surveillance",
                         component_id = "comp_p1s2c1")
  expect_setequal(names(km), c("year", "board", "admissions"))
  expect_equal(km[["year"]],       "global_filter_year")
  expect_equal(km[["board"]],      "surveillance_filter_board")
  expect_equal(km[["admissions"]], "comp_p1s2c1_filter_admissions")
})

test_that("find_filter_keys dedups by id - more-local scope wins", {
  # The historical bug: same id under both global_ and <page>_ prefixes
  # produced two iterations and "Year: ... | Year: ..." in the caption.
  sess <- make_session_with_keys(c(
    "global_filter_year",
    "surveillance_filter_year"  # duplicate id, page scope
  ))
  km <- find_filter_keys(sess,
                         scopes  = c("global", "page"),
                         page_id = "surveillance")
  expect_equal(length(km), 1L)
  expect_equal(names(km), "year")
  # Page scope is more local than global, so it wins the dedup.
  expect_equal(km[["year"]], "surveillance_filter_year")
})

test_that("find_filter_keys: component scope shadows page and global", {
  sess <- make_session_with_keys(c(
    "global_filter_year",
    "surveillance_filter_year",
    "comp_x_filter_year"
  ))
  km <- find_filter_keys(sess,
                         scopes       = c("global", "page", "component"),
                         page_id      = "surveillance",
                         component_id = "comp_x")
  expect_equal(length(km), 1L)
  expect_equal(km[["year"]], "comp_x_filter_year")
})

test_that("find_filter_keys ignores userData siblings that share the prefix", {
  # global_filter_descriptors (a list), global_filter_rv (reactiveValues)
  # and global_filter_ids (character) all start with "global_filter_" but
  # are not filters. Discovery reads the registry, so they are never
  # candidates rather than being detected and discarded.
  sess <- make_session_with_keys("global_filter_year")
  sess$userData$global_filter_descriptors <- list(year = "stub")
  sess$userData$global_filter_ids         <- c("year")
  km <- find_filter_keys(sess, scopes = "global")
  expect_equal(names(km), "year")
  expect_equal(unname(km), "global_filter_year")
})

test_that("a page whose id is 'global' keeps its own scope", {
  # The page prefix is built from the page id, so a page called "global"
  # produces keys identical in shape to app-level ones. The registry records
  # scope and owner, so the two stay distinct.
  sess <- make_session_with_keys(character())
  phsshiny:::record_filter_key(sess, "global_filter_year", "year",
                               list(filter_prefix = "global_filter_"))
  phsshiny:::record_filter_key(sess, "global_filter_board", "board",
                               list(page_id = "global"))

  only_global <- find_filter_keys(sess, scopes = "global")
  expect_equal(names(only_global), "year")

  with_page <- find_filter_keys(sess, scopes = c("global", "page"),
                                page_id = "global")
  expect_setequal(names(with_page), c("year", "board"))
})

test_that("find_filter_keys returns empty when no candidate keys exist", {
  sess <- make_session_with_keys(character())
  expect_length(find_filter_keys(sess, scopes = "global"), 0L)
  expect_length(find_filter_keys(sess,
                                 scopes  = c("global", "page"),
                                 page_id = "p1"), 0L)
})

test_that("find_filter_keys silently skips scopes whose required id is missing", {
  sess <- make_session_with_keys(c("global_filter_year",
                                   "p1_filter_board"))
  # Asking for "page" scope without page_id is a no-op (rather than
  # an error) - keeps the helper safe to call from generic code paths.
  km <- find_filter_keys(sess,
                         scopes  = c("global", "page"),
                         page_id = NULL)
  expect_setequal(names(km), "year")
})


# ============================================================================
# build_component_filter_caption — component-scope inclusion (Bug 3 fix)
# ============================================================================
# Component-scoped filters (those declared on a chart's own
# `controls = phs_control_panel(...)`) is included in caption builder

build_component_filter_caption <- phsshiny:::build_component_filter_caption

# Build a session whose userData mimics what materialise.phs_control_panel
# writes after a page render with global + page + component panels:
#  - global_filter_<id>            (reactive returning a spec)
#  - <page_id>_filter_<id>         (reactive returning a spec)
#  - <component_id>_filter_<id>    (reactive returning a spec)
#  - global_filter_descriptors     (list of descriptors, NOT a reactive)
make_caption_session <- function(global = list(), page = list(),
                                 component = list(),
                                 component_id = NULL,
                                 global_descs = list(),
                                 component_descs = NULL) {
  ud <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  # Each installed filter is also entered in the registry, which is what
  # discovery reads. Scope and owner come from the prefix the test used.
  install_filter <- function(prefix, specs) {
    for (id in names(specs)) {
      local({
        spec <- specs[[id]]
        spec$id <- id
        key <- paste0(prefix, id)
        ud[[key]] <- function() spec
        context <- if (identical(prefix, "global_filter_")) {
          list(filter_prefix = "global_filter_")
        } else if (startsWith(prefix, "comp_")) {
          list(scope = "component",
               component_id = sub("_filter_$", "", prefix))
        } else {
          list(page_id = sub("_filter_$", "", prefix))
        }
        phsshiny:::record_filter_key(sess, key, id, context)
      })
    }
  }
  install_filter("global_filter_", global)
  install_filter(paste0("p1_filter_"), page)
  if (!is.null(component_id)) {
    install_filter(paste0(component_id, "_filter_"), component)
    if (!is.null(component_descs)) {
      ud[[paste0(component_id, "_filter_descriptors")]] <- component_descs
    }
  }
  ud$global_filter_descriptors <- global_descs

  sess
}

test_that("caption includes a component-scoped filter when component_id is set", {
  # Mirrors the example dashboard's trend_chart: global Year filter +
  # chart-level admissions filter. Caption must show both.
  global_year_desc <- phs_filter_select("year", "Year", "Year",
                                         choices = c("2024", "2025"),
                                         selected = "2024", multiple = TRUE,
                                         all_option = NULL)
  comp_admissions_desc <- phs_filter_range("admissions", "Admissions",
                                            "Admissions",
                                            min = 0, max = 10000,
                                            value = c(1000, 5000))

  sess <- make_caption_session(
    global          = list(year = list(column = "Year",
                                       operator = "%in%",
                                       value = "2024")),
    component       = list(admissions = list(column = "Admissions",
                                              operator = "between",
                                              value = c(1000, 5000))),
    component_id    = "comp_x",
    global_descs    = list(global_year_desc),
    component_descs = list(comp_admissions_desc)
  )

  shiny::isolate({
    caption_r <- build_component_filter_caption(
      session                      = sess,
      page_id                      = "p1",
      component_filters            = "all",
      filter_descriptors           = list(),
      component_id                 = "comp_x",
      component_filter_descriptors = list(comp_admissions_desc)
    )
    html <- as.character(caption_r())
    expect_match(html, "Year: 2024", fixed = TRUE)
    expect_match(html, "Admissions: 1000 – 5000", fixed = TRUE)
  })
})

test_that("caption does NOT duplicate when same id appears in multiple scopes", {
  year_desc <- phs_filter_select("year", "Year", "Year",
                                  choices = c("2024", "2025"),
                                  selected = "2024", multiple = TRUE,
                                  all_option = NULL)
  sess <- make_caption_session(
    global       = list(year = list(column = "Year", operator = "%in%",
                                    value = "2024")),
    page         = list(year = list(column = "Year", operator = "%in%",
                                    value = "2024")),
    global_descs = list(year_desc)
  )
  shiny::isolate({
    caption_r <- build_component_filter_caption(
      session            = sess,
      page_id            = "p1",
      component_filters  = "all",
      filter_descriptors = list(year_desc)
    )
    html <- as.character(caption_r())
    expect_match(html, "Filtered by: Year: 2024", fixed = TRUE)
    expect_no_match(html, "Year: 2024 | Year: 2024", fixed = TRUE)
  })
})

test_that("caption returns NULL when component_filters is NULL", {
  # `phs_table(filters = NULL)` opts out entirely - no caption at all.
  sess <- make_caption_session(
    global = list(year = list(column = "Year", operator = "%in%",
                              value = "2024"))
  )
  shiny::isolate({
    caption_r <- build_component_filter_caption(
      session            = sess,
      page_id            = "p1",
      component_filters  = NULL,
      filter_descriptors = list()
    )
    expect_null(caption_r())
  })
})


# ============================================================================
# phs_get_switch_value() - default + page_id hardening
# ============================================================================

test_that("phs_get_switch_value returns default when slot is not registered", {
  sess <- shiny::MockShinySession$new()
  shiny::isolate({
    # No switch registered for this id
    expect_null(phs_get_switch_value("missing", session = sess))
    expect_equal(
      phs_get_switch_value("missing", default = "fallback", session = sess),
      "fallback"
    )
  })
})

test_that("phs_get_switch_value returns default when slot reactive returns empty", {
  sess <- shiny::MockShinySession$new()
  sess$userData[["page_a_switch_metric"]] <- function() character(0)
  sess$userData[["phs_page_id"]] <- "page_a"
  shiny::isolate({
    # Length-zero return must fall back to the default
    expect_equal(
      phs_get_switch_value("metric", default = "Count", session = sess),
      "Count"
    )
  })
})

test_that("phs_get_switch_value resolves explicit page_id without mutating state", {
  sess <- shiny::MockShinySession$new()
  sess$userData[["page_a_switch_metric"]] <- function() "Rate"
  sess$userData[["page_b_switch_metric"]] <- function() "Count"
  sess$userData[["phs_page_id"]] <- "page_a"
  shiny::isolate({
    # Explicit page_id wins over the session-scoped current page id -
    # this is the contract that lets render bodies resolve their own
    # switch even across cross-page reactive fires.
    expect_equal(
      phs_get_switch_value("metric", page_id = "page_b", session = sess),
      "Count"
    )
    expect_equal(sess$userData[["phs_page_id"]], "page_a")
  })
})

test_that("phs_get_switch_value falls back to global_ prefix", {
  sess <- shiny::MockShinySession$new()
  sess$userData[["global_switch_metric"]] <- function() "Rate"
  sess$userData[["phs_page_id"]] <- "page_a"
  shiny::isolate({
    expect_equal(phs_get_switch_value("metric", session = sess), "Rate")
  })
})


# ============================================================================
# phs_require_data() - empty-data guard
# ============================================================================

test_that("phs_require_data passes through non-empty data frames", {
  expect_invisible(phs_require_data(data.frame(x = 1:3)))
})

test_that("phs_require_data raises a validation condition on NULL", {
  # shiny::validate raises a 'validation' condition that render
  # blocks translate into a user-facing message.
  expect_error(phs_require_data(NULL), class = "shiny.silent.error")
})

test_that("phs_require_data raises a validation condition on zero rows", {
  expect_error(
    phs_require_data(data.frame(x = integer(0))),
    class = "shiny.silent.error"
  )
})


# ============================================================================
# filter_input_ids() - generic for "which inputs does this filter watch?"
# ============================================================================
# The global-filter observer wiring relies on this.
# Every compound filter must have a method that names its sub-inputs, or its
# value will never propagate into global_filter_rv.

test_that("filter_input_ids returns the bare id for flat select filters", {
  f <- phs_filter_select("metric", "Metric", "Metric",
                         choices = c("A", "B"))
  expect_equal(phsshiny:::filter_input_ids(f), "metric")
})

test_that("filter_input_ids returns compound ids for phs_filter_range", {
  f <- phs_filter_range("year", "Year", "Year", min = 2020, max = 2024)
  expect_equal(
    phsshiny:::filter_input_ids(f),
    c("year_min", "year_max")
  )
})

test_that("filter_input_ids returns compound ids for phs_filter_select_scoped", {
  records <- data.frame(
    hb_name   = c("NHS Lothian",    "NHS GGC"),
    hscp_name = c("Edinburgh HSCP", "Glasgow City HSCP"),
    stringsAsFactors = FALSE
  )
  f <- phs_filter_select_scoped(
    label  = "Geography",
    id     = "geo",
    data   = records,
    levels = c("Health Board" = "hb_name", "HSCP" = "hscp_name")
  )
  # Scoped filters announce both compound inputs, so the global
  # observer can wire bindEvent to both _level and _value. Without this,
  # changes to the value sub-dropdown never propagate into the global
  # filter store.
  expect_equal(
    phsshiny:::filter_input_ids(f),
    c("geo_level", "geo_value")
  )
})

test_that("filter_input_ids default falls back to filter$id for unknown classes", {
  fake <- structure(list(id = "custom_filter"),
                    class = c("phs_filter_custom", "phs_filter"))
  expect_equal(phsshiny:::filter_input_ids(fake), "custom_filter")
})
