# filter_missing_columns() is the single source of truth for "can this
# filter spec be applied to this data frame?". Every caller, including
# apply_single_filter() and the caption builder, asks this one function
# rather than working it out separately, so they can never disagree.

test_that("filter_missing_columns returns character(0) when the column is present", {
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  spec <- list(id = "board", column = "Board", operator = "==", value = "A")

  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))
})

test_that("filter_missing_columns names the absent column", {
  df   <- data.frame(Value = 1:2)
  spec <- list(id = "board", column = "Board", operator = "==", value = "A")

  expect_equal(phsshiny:::filter_missing_columns(df, spec), "Board")
})

test_that("filter_missing_columns imposes no requirement on a custom filter", {
  df   <- data.frame(Value = 1:2)
  spec <- list(id = "odd", column = NULL, operator = "custom",
               value = TRUE, filter_func = function(df, v) df)

  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))
})

test_that("filter_missing_columns ignores a custom filter's documentation-only column even when absent", {
  df   <- data.frame(Value = 1:2)
  spec <- list(id = "odd", column = "WeirdColumn", operator = "custom",
               value = TRUE, filter_func = function(df, v) df)

  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))
})

test_that("filter_missing_columns checks only the picked level in records mode", {
  df <- data.frame(hb_name = c("Lothian", "Fife"), Value = 1:2)

  spec <- list(
    id = "area", operator = "scoped",
    column = list(by_level = c("Health Board" = "hb_name",
                               "GP Practice"  = "gp_practice")),
    value  = list(level = "Health Board", value = "Lothian")
  )
  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))

  spec$value$level <- "GP Practice"
  expect_equal(phsshiny:::filter_missing_columns(df, spec), "gp_practice")
})

test_that("filter_missing_columns requires both columns in lookup mode", {
  df <- data.frame(area_type = "Health Board", Value = 1L)

  spec <- list(
    id = "area", operator = "scoped",
    column = list(level = "area_type", value = "area_name"),
    value  = list(level = "Health Board", value = "Lothian")
  )

  expect_equal(phsshiny:::filter_missing_columns(df, spec), "area_name")
})

test_that("filter_missing_columns names the level column when it is absent in lookup mode", {
  df <- data.frame(area_name = "Lothian", Value = 1L)

  spec <- list(
    id = "area", operator = "scoped",
    column = list(level = "area_type", value = "area_name"),
    value  = list(level = "Health Board", value = "Lothian")
  )

  expect_equal(phsshiny:::filter_missing_columns(df, spec), "area_type")
})

test_that("filter_missing_columns names both columns when neither is present in lookup mode", {
  df <- data.frame(Value = 1L)

  spec <- list(
    id = "area", operator = "scoped",
    column = list(level = "area_type", value = "area_name"),
    value  = list(level = "Health Board", value = "Lothian")
  )

  expect_equal(phsshiny:::filter_missing_columns(df, spec),
               c("area_type", "area_name"))
})

test_that("filter_missing_columns returns character(0) for a NULL column (malformed spec)", {
  # Documented malformed-spec case: a column-based operator (not "custom"
  # or "scoped") with no column is malformed rather than skippable - it
  # returns character(0) here and surfaces as a failure when applied,
  # rather than being classified "skipped".
  df   <- data.frame(Value = 1:2)
  spec <- list(id = "x", column = NULL, operator = "==", value = 1)

  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))
})

test_that("filter_missing_columns returns character(0) for a level with no column", {
  # top_level entries synthesise a level that maps to no column at all.
  df <- data.frame(hb_name = "Lothian", Value = 1L)

  spec <- list(
    id = "area", operator = "scoped",
    column = list(by_level = c("Health Board" = "hb_name")),
    value  = list(level = "Scotland", value = NULL)
  )

  expect_equal(phsshiny:::filter_missing_columns(df, spec), character(0))
})


# --- Outcome trichotomy -----------------------------------------------------
#
# Three things can happen when a filter meets a dataset, and they must be
# distinguishable:
#   applied - the filter narrowed the rows
#   skipped - the column is absent from this dataset. Intentional version with
#             filters matched across datasets by name and any dataset without
#             the column is simply not filtered. (Nothing selected - a NULL
#             spec - is not an outcome, see "apply_page_filters records nothing 
#             for a NULL spec" below.)
#   failed  - an issue or bug, not expected.

make_filter_session <- function(specs, page_id = "page1") {
  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)
  for (id in names(specs)) {
    local({
      spec <- specs[[id]]
      key  <- paste0(page_id, "_filter_", id)
      ud[[key]] <- if (is.function(spec)) spec else function() spec
      phsshiny:::record_filter_key(sess, key, id, list(page_id = page_id))
    })
  }
  sess
}

test_that("apply_page_filters records an applied filter", {
  df   <- data.frame(Board = c("A", "B", "A"), Value = 1:3)
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 2)
  expect_length(res$outcomes, 1)
  expect_equal(res$outcomes[[1]]$id, "board")
  expect_equal(res$outcomes[[1]]$outcome, "applied")
  expect_null(res$outcomes[[1]]$reason)
})

test_that("apply_page_filters records an absent column as skipped and leaves data unfiltered", {
  df   <- data.frame(Value = 1:3)
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 3)
  expect_equal(res$outcomes[[1]]$outcome, "skipped")
  expect_match(res$outcomes[[1]]$reason, "Board")
})

test_that("apply_page_filters records a throwing filter as failed, not skipped", {
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  sess <- make_filter_session(list(
    boom = list(id = "boom", column = "Board", operator = "custom",
                value = TRUE,
                filter_func = function(df, v) stop("upstream exploded"))
  ))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 2)
  expect_equal(res$outcomes[[1]]$outcome, "failed")
  expect_match(res$outcomes[[1]]$reason, "upstream exploded")
})

test_that("apply_page_filters stays fail-open when the thrown message contains braces, with dev mode on", {
  # dev_inform() passes its message through cli::cli_inform(), which reads
  # curly braces as a request to insert a value into the text (a feature
  # called glue interpolation). The message here is built from the error
  # text of a filter that failed, and that text can contain anything, so a
  # brace inside it must not be misread as an insertion request. If it
  # were, this branch, which returns the data unfiltered rather than crash,
  # would throw instead.
  #
  # dev_inform() limits how often a repeated message is shown, counted
  # separately for each call site in the package. This test relies on that
  # per-site limit, so it behaves the same regardless of what other tests
  # have already run.
  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    df   <- data.frame(Board = c("A", "B"), Value = 1:2)
    sess <- make_filter_session(list(
      boom = list(id = "boom", column = "Board", operator = "custom",
                  value = TRUE,
                  filter_func = function(df, v) stop('boom {"a":1}'))
    ))

    res <- expect_no_error(apply_page_filters(df, sess, page_id = "page1"))

    expect_equal(nrow(res$data), 2)
    expect_equal(res$outcomes[[1]]$outcome, "failed")
    expect_match(res$outcomes[[1]]$reason, 'boom {"a":1}', fixed = TRUE)
  })
})

test_that("apply_page_filters records an unreadable filter reactive as failed", {
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  sess <- make_filter_session(list(
    broken = function() stop("reactive blew up")
  ))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 2)
  expect_equal(res$outcomes[[1]]$outcome, "failed")
  expect_match(res$outcomes[[1]]$reason, "reactive blew up")
})

test_that("apply_page_filters treats shiny::req() while reading a filter as not-restricting", {
  # shiny::req() and shiny::validate() are Shiny's way of pausing a
  # reactive until its inputs are ready. They do this by raising a
  # condition that R treats as an error, even though the app is working
  # exactly as intended. That condition must not be reported as a failed
  # filter, so it is treated the same as no filter being set at all: no
  # outcome recorded, data left unfiltered.
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  sess <- make_filter_session(list(
    picky = function() shiny::req(FALSE)
  ))

  res <- expect_no_error(apply_page_filters(df, sess, page_id = "page1"))

  expect_equal(nrow(res$data), 2)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters treats req()/validate() in a custom filter_func as not-restricting", {
  # A custom filter's own function can call req() or validate() to say
  # "nothing to apply yet". Those calls raise the same kind of condition
  # covered above, and reach the same error-catching step when the filter
  # is applied, so they must not be reported as a failure here either.
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  sess <- make_filter_session(list(
    picky = list(id = "picky", column = "Board", operator = "custom",
                 value = TRUE,
                 filter_func = function(df, v) {
                   shiny::validate(shiny::need(FALSE, "not ready"))
                   df
                 })
  ))

  res <- expect_no_error(apply_page_filters(df, sess, page_id = "page1"))

  expect_equal(nrow(res$data), 2)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters records nothing for a NULL spec", {
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  sess <- make_filter_session(list(inactive = function() NULL))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 2)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters returns the bundle shape when there are no filters", {
  df  <- data.frame(Board = c("A", "B"))
  res <- apply_page_filters(df, list(userData = list()), page_id = "page1")

  expect_equal(res$data, df)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters returns the empty bundle when the requested filter ids match none of the discovered keys", {
  # make_filtered_reactive() hits this path whenever a component names
  # specific filter ids (`filters = c("some_id")`) that don't correspond
  # to any registered filter - a live production path, not a hypothetical.
  df   <- data.frame(Board = c("A", "B", "A"), Value = 1:3)
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  res <- apply_page_filters(df, sess, filters = "not_a_real_filter_id",
                            page_id = "page1")

  expect_equal(res$data, df)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters returns the bundle shape for a NULL data frame", {
  res <- apply_page_filters(NULL, list(userData = list()), page_id = "page1")

  expect_null(res$data)
  expect_length(res$outcomes, 0)
})

test_that("apply_page_filters filters a zero-row source frame and still records an applied outcome", {
  # Governance requirement: the caption discloses what shaped the numbers
  # even when there are no numbers. A zero-row source is not a reason to
  # skip the apply loop - the columns are still present, so the filter
  # classifies (and applies) exactly as it would on a non-empty frame.
  df   <- data.frame(Board = character(0), Value = integer(0))
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  res <- apply_page_filters(df, sess, page_id = "page1")

  expect_equal(nrow(res$data), 0)
  expect_length(res$outcomes, 1)
  expect_equal(res$outcomes[[1]]$id, "board")
  expect_equal(res$outcomes[[1]]$outcome, "applied")
})

test_that("apply_component_filters returns the same bundle shape", {
  df   <- data.frame(Board = c("A", "B", "A"), Value = 1:3)
  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  ud$comp1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "A")
  }
  phsshiny:::record_filter_key(
    sess, "comp1_filter_board", "board",
    list(scope = "component", component_id = "comp1")
  )

  res <- apply_component_filters(df, sess, "comp1")

  expect_equal(nrow(res$data), 2)
  expect_equal(res$outcomes[[1]]$outcome, "applied")
})

test_that("apply_component_filters records an absent column as skipped and leaves data unfiltered", {
  df   <- data.frame(Value = 1:3)
  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  ud$comp1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "A")
  }
  phsshiny:::record_filter_key(
    sess, "comp1_filter_board", "board",
    list(scope = "component", component_id = "comp1")
  )

  res <- apply_component_filters(df, sess, "comp1")

  expect_equal(nrow(res$data), 3)
  expect_equal(res$outcomes[[1]]$outcome, "skipped")
  expect_match(res$outcomes[[1]]$reason, "Board")
})

test_that("apply_component_filters records a throwing filter as failed, not skipped", {
  df   <- data.frame(Board = c("A", "B"), Value = 1:2)
  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  ud$comp1_filter_boom <- function() {
    list(id = "boom", column = "Board", operator = "custom", value = TRUE,
         filter_func = function(df, v) stop("upstream exploded"))
  }
  phsshiny:::record_filter_key(
    sess, "comp1_filter_boom", "boom",
    list(scope = "component", component_id = "comp1")
  )

  res <- apply_component_filters(df, sess, "comp1")

  expect_equal(nrow(res$data), 2)
  expect_equal(res$outcomes[[1]]$outcome, "failed")
  expect_match(res$outcomes[[1]]$reason, "upstream exploded")
})

test_that("apply_component_filters returns the bundle shape for a NULL data frame", {
  res <- apply_component_filters(NULL, list(userData = list()), "comp1")

  expect_null(res$data)
  expect_length(res$outcomes, 0)
})

test_that("apply_component_filters filters a zero-row source frame and still records an applied outcome", {
  df   <- data.frame(Board = character(0), Value = integer(0))
  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  ud$comp1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "A")
  }
  phsshiny:::record_filter_key(
    sess, "comp1_filter_board", "board",
    list(scope = "component", component_id = "comp1")
  )

  res <- apply_component_filters(df, sess, "comp1")

  expect_equal(nrow(res$data), 0)
  expect_length(res$outcomes, 1)
  expect_equal(res$outcomes[[1]]$id, "board")
  expect_equal(res$outcomes[[1]]$outcome, "applied")
})


# --- Bundle reactive --------------------------------------------------------

test_that("make_filtered_reactive still yields a bare data frame", {
  df   <- data.frame(Board = c("A", "B", "A"), Value = 1:3)
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  r <- make_filtered_reactive(df, "all", list(page_id = "page1"))(sess)
  out <- shiny::isolate(r())

  expect_s3_class(out, "data.frame")
  expect_equal(nrow(out), 2)
})

test_that("make_filtered_bundle yields data and outcomes together", {
  df   <- data.frame(Value = 1:3)
  sess <- make_filter_session(list(
    board = list(id = "board", column = "Board", operator = "==", value = "A")
  ))

  r <- phsshiny:::make_filtered_bundle(df, "all", list(page_id = "page1"))(sess)
  out <- shiny::isolate(r())

  expect_named(out, c("data", "outcomes"))
  expect_equal(nrow(out$data), 3)
  expect_equal(out$outcomes[[1]]$outcome, "skipped")
})

test_that("make_filtered_bundle still records component-scoped outcomes when page filters reduce data to zero rows", {
  # The apply_page_filters() narrows the frame to zero rows, then hands 
  # that empty frame to apply_component_filters(). If the component-level
  # function bails on an empty frame, the component's own filter silently
  # disappears from the outcome record (and therefore the caption) even
  # though it really is active.
  df <- data.frame(Board = c("A", "B"), Region = c("North", "South"),
                    Value = 1:2)

  ud   <- new.env(parent = emptyenv())
  sess <- list(userData = ud)

  # Page-scoped filter that matches nothing -> zero rows downstream.
  ud$page1_filter_board <- function() {
    list(id = "board", column = "Board", operator = "==", value = "Nonexistent")
  }
  phsshiny:::record_filter_key(sess, "page1_filter_board", "board",
                               list(page_id = "page1"))

  # Component-scoped filter that is still active on the (now empty) frame.
  ud$comp1_filter_region <- function() {
    list(id = "region", column = "Region", operator = "==", value = "North")
  }
  phsshiny:::record_filter_key(
    sess, "comp1_filter_region", "region",
    list(scope = "component", component_id = "comp1")
  )

  r <- phsshiny:::make_filtered_bundle(
    df, "all", list(page_id = "page1", component_id = "comp1")
  )(sess)
  out <- shiny::isolate(r())

  expect_equal(nrow(out$data), 0)
  outcome_ids <- vapply(out$outcomes, function(o) o$id, character(1))
  expect_true("board" %in% outcome_ids)
  expect_true("region" %in% outcome_ids)
  expect_equal(
    out$outcomes[[which(outcome_ids == "region")]]$outcome,
    "applied"
  )
})

# --- Caption reads the record ----------------------------------------------

test_that("caption lists an applied filter from the outcome record", {
  outcomes <- list(list(
    id      = "board",
    spec    = list(id = "board", column = "Board", operator = "==",
                   value = "NHS Lothian"),
    outcome = "applied",
    reason  = NULL
  ))

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "all",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  html <- as.character(shiny::isolate(caption()))
  expect_match(html, "Filtered by")
  expect_match(html, "Health Board")
  expect_match(html, "NHS Lothian")
})

test_that("caption discloses a skipped filter as not applied", {
  outcomes <- list(list(
    id      = "board",
    spec    = list(id = "board", column = "Board", operator = "==",
                   value = "NHS Lothian"),
    outcome = "skipped",
    reason  = 'column "Board" absent from this dataset'
  ))

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "all",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  html <- as.character(shiny::isolate(caption()))
  expect_match(html, "not applied")
  expect_match(html, "absent from this dataset")
  expect_false(grepl("Filtered by", html))
})

test_that("caption distinguishes a failed filter from a skipped one", {
  outcomes <- list(list(
    id      = "board",
    spec    = list(id = "board", column = "Board", operator = "custom",
                   value = TRUE),
    outcome = "failed",
    reason  = "upstream exploded"
  ))

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "all",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  html <- as.character(shiny::isolate(caption()))
  expect_match(html, "could not be applied")
  expect_false(grepl("absent from this dataset", html))
  # Keeping internal error text out of user-facing output is the entire
  # reason the `failed` branch renders a fixed phrase rather than
  # interpolating `outcome$reason` - assert the raw reason itself never
  # reaches the rendered HTML, not just that the "skipped" phrasing is
  # absent.
  expect_false(grepl("upstream exploded", html, fixed = TRUE))
})

test_that("caption never leaks a realistic apply_single_filter() error into rendered HTML", {
  # A live hazard: apply_single_filter()'s own "column not found" error
  # interpolates the data frame's other column names verbatim. None of
  # that internal detail may reach the caption.
  reason <- "Column 'Board' not found in data. Available columns: a, b, c"
  outcomes <- list(list(
    id      = "board",
    spec    = list(id = "board", column = "Board", operator = "=="),
    outcome = "failed",
    reason  = reason
  ))

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "all",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  html <- as.character(shiny::isolate(caption()))
  expect_false(grepl(reason, html, fixed = TRUE))
  expect_false(grepl("Available columns", html, fixed = TRUE))
  expect_false(grepl("\\ba\\b, \\bb\\b, \\bc\\b", html))
})

test_that("caption falls back to a stock phrase when a skipped outcome's reason is NULL", {
  # sprintf("%s not applied - %s", label, reason) silently returns
  # character(0) when `reason` is NULL, which would drop the whole
  # disclosure line rather than just the reason text. Not reachable via
  # apply_filter_set() today (it always sets a reason for "skipped"), but
  # this locks the fallback so the caption stays a governance disclosure
  # even if a future outcome producer ever omits it.
  outcomes <- list(list(
    id      = "board",
    spec    = list(id = "board", column = "Board", operator = "==",
                   value = "NHS Lothian"),
    outcome = "skipped",
    reason  = NULL
  ))

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "all",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  html <- as.character(shiny::isolate(caption()))
  expect_match(html, "not applied", fixed = TRUE)
})

test_that("caption discloses a component-scoped outcome not named in component_filters", {
  # A component can narrow its data in two ways at once: by opting into
  # page or global filters (`component_filters`, e.g.
  # `phs_chart(filters = c("year"))`), and by declaring its own inline
  # filters (`controls = phs_control_panel(...)`). These are separate
  # lists, so a filter declared inline is never named in
  # `component_filters`. Both lists genuinely narrow the data, so both
  # must be listed in the caption, not only the one named in
  # `component_filters`.
  outcomes <- list(
    list(id = "year", spec = list(id = "year", column = "Year",
                                   operator = "==", value = "2024"),
         outcome = "applied", reason = NULL),
    list(id = "region", spec = list(id = "region", column = "Region",
                                     operator = "==", value = "North"),
         outcome = "applied", reason = NULL)
  )

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = c("year"),
    filter_descriptors = list(list(id = "year", label = "Year")),
    outcomes_r         = function() outcomes,
    component_filter_descriptors = list(list(id = "region", label = "Region"))
  )

  html <- as.character(shiny::isolate(caption()))
  expect_match(html, "Year", fixed = TRUE)
  expect_match(html, "Region", fixed = TRUE)
})

test_that("caption does not error when an outcome carries a NULL id", {
  # `desc_map[[filter_id]]` errors ("attempt to select less than one
  # element") for a NULL/zero-length filter_id, rather than returning
  # NULL - guarded explicitly in the render loop. This should never
  # happen in practice (every producer in apply_filter_set() sets a real
  # id), but the caption must stay robust rather than crash.
  outcomes <- list(
    list(id = NULL, spec = NULL, outcome = "applied", reason = NULL),
    list(id = "board", spec = list(id = "board", column = "Board",
                                    operator = "==", value = "NHS Lothian"),
         outcome = "applied", reason = NULL)
  )

  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = "board",
    filter_descriptors = list(list(id = "board", label = "Health Board")),
    outcomes_r         = function() outcomes
  )

  result <- NULL
  expect_no_error(result <- shiny::isolate(caption()))
  html <- as.character(result)
  expect_match(html, "Health Board", fixed = TRUE)
})

test_that("caption returns NULL when the component opts out of filters", {
  caption <- phsshiny:::build_component_filter_caption(
    session            = list(userData = new.env(parent = emptyenv())),
    component_filters  = NULL,
    filter_descriptors = list(),
    outcomes_r         = function() list()
  )

  expect_null(shiny::isolate(caption()))
})
