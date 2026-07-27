# Deployed apps must not show raw R error text to end users. Analysts
# iterating locally must still see it, so the switch is phs_dev_mode().
#
# The `shiny.sanitize.errors` option is set when the app actually starts
# running (see the comment above Step 10 in build_app_core.R), not when
# the app object is first built. So the tests below check the real option
# at the point it takes effect, by calling `app$onStart()`, rather than at
# the moment `phs_app()` returns.

test_that("constructing an app does not mutate shiny.sanitize.errors", {
  withr::local_options(list(shiny.sanitize.errors = NULL))
  withr::with_options(list(phsshiny.dev_mode = FALSE), {
    phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("hello")))
    )
  })
  expect_null(getOption("shiny.sanitize.errors"))
})

test_that("app sets shiny.sanitize.errors when dev mode is off", {
  withr::with_options(list(phsshiny.dev_mode = FALSE), {
    app <- phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("hello")))
    )

    withr::local_options(list(shiny.sanitize.errors = NULL))
    app$onStart()
    expect_true(isTRUE(getOption("shiny.sanitize.errors")))
  })
})

test_that("app leaves errors unsanitised when dev mode is on", {
  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    app <- phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("hello")))
    )

    withr::local_options(list(shiny.sanitize.errors = TRUE))
    app$onStart()
    expect_false(getOption("shiny.sanitize.errors"))
  })
})

test_that("onStart re-reads phs_dev_mode() live rather than trusting a build-time value", {
  # Build while dev mode is off, then flip dev mode on before the app is
  # actually started. onStart must reflect the *current* dev mode at the
  # moment it runs, not whatever phs_dev_mode() evaluated to at build time.
  app <- withr::with_options(list(phsshiny.dev_mode = FALSE), {
    phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("hello")))
    )
  })

  withr::local_options(list(phsshiny.dev_mode = TRUE, shiny.sanitize.errors = TRUE))
  app$onStart()
  expect_false(getOption("shiny.sanitize.errors"))
})

# build_app_core() emits a soft warning (Step 2) when a publication
# subtype is set but `meta/phs-data-history.yml` is absent, controlled by
# the `phsshiny.suppress_state_file_warnings` option. That option has
# three meaningful states: unset, TRUE and FALSE. Only TRUE should
# suppress the warning, so FALSE must still show it, the same as leaving
# the option unset. All three states are checked below.

test_that("state-file warning fires unless the suppress option is TRUE", {
  build_with_subtype <- function() {
    phs_app(
      type = "data_explorer",
      title = "Test",
      pages = list(phs_page("Summary", phs_text("hello"))),
      metadata = list(publication_subtype = "official_stats")
    )
  }
  # A path that is guaranteed not to exist, so data_release_history is
  # empty regardless of the working directory the suite runs from.
  missing_history_file <- tempfile("phs-data-history-", fileext = ".yml")

  # Unset: warns (the default behaviour).
  withr::with_options(
    list(
      phsshiny.suppress_state_file_warnings = NULL,
      phsshiny.data_history_file            = missing_history_file
    ),
    {
      expect_warning(build_with_subtype(), "phs-data-history.yml")
    }
  )

  # TRUE: suppressed.
  withr::with_options(
    list(
      phsshiny.suppress_state_file_warnings = TRUE,
      phsshiny.data_history_file            = missing_history_file
    ),
    {
      expect_no_warning(build_with_subtype())
    }
  )

  # FALSE: still warns. Only TRUE is a request to suppress the warning,
  # so FALSE must behave the same as unset.
  withr::with_options(
    list(
      phsshiny.suppress_state_file_warnings = FALSE,
      phsshiny.data_history_file            = missing_history_file
    ),
    {
      expect_warning(build_with_subtype(), "phs-data-history.yml")
    }
  )
})
