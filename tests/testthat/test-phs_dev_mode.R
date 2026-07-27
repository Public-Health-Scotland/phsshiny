# Dev-mode resolution: explicit option wins, then env var, then
# interactive() fallback. Tests run non-interactively so the
# fallback path resolves to FALSE.

test_that("phs_dev_mode() defaults to FALSE in non-interactive sessions", {
  withr::with_options(list(phsshiny.dev_mode = NULL), {
    withr::with_envvar(c(PHSSHINY_DEV_MODE = NA), {
      expect_false(phs_dev_mode())
    })
  })
})

test_that("explicit option overrides everything", {
  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    withr::with_envvar(c(PHSSHINY_DEV_MODE = "0"), {
      expect_true(phs_dev_mode())
    })
  })

  withr::with_options(list(phsshiny.dev_mode = FALSE), {
    expect_false(phs_dev_mode())
  })
})

test_that("environment variable resolves to logical", {
  withr::with_options(list(phsshiny.dev_mode = NULL), {
    for (on_val in c("1", "TRUE", "true", "yes", "on")) {
      withr::with_envvar(c(PHSSHINY_DEV_MODE = on_val), {
        expect_true(phs_dev_mode(), info = sprintf("env=%s should be TRUE", on_val))
      })
    }
    for (off_val in c("0", "FALSE", "false", "no", "off")) {
      withr::with_envvar(c(PHSSHINY_DEV_MODE = off_val), {
        expect_false(phs_dev_mode(), info = sprintf("env=%s should be FALSE", off_val))
      })
    }
  })
})

test_that("phs_dev_mode_set() round-trips and accepts NULL to clear", {
  withr::with_options(list(phsshiny.dev_mode = NULL), {
    prev <- phs_dev_mode_set(TRUE)
    expect_null(prev)
    expect_identical(getOption("phsshiny.dev_mode"), TRUE)

    prev2 <- phs_dev_mode_set(NULL)
    expect_identical(prev2, TRUE)
    expect_null(getOption("phsshiny.dev_mode"))
  })
})

test_that("phs_dev_mode_set() rejects non-logical input", {
  expect_error(phs_dev_mode_set("yes"))
  expect_error(phs_dev_mode_set(1))
  expect_error(phs_dev_mode_set(NA))
})

test_that("dev_inform() is silent when dev mode is off", {
  withr::with_options(list(phsshiny.dev_mode = FALSE), {
    expect_silent(dev_inform("should not appear"))
  })
})

test_that("dev_inform() emits when dev mode is on", {
  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    expect_message(
      dev_inform("diagnostic visible"),
      "diagnostic visible"
    )
  })
})

test_that("dev_inform() limits repeated messages separately for each call site, not shared globally", {
  # A second call must still emit even though the first call already used
  # up its own repeat-limit window, because each call site is tracked on
  # its own rather than sharing one window between them.
  #
  # Reset both derived ids first so this test doesn't depend on whether an
  # earlier test in the suite happened to emit either literal message.
  rlang::reset_message_verbosity(rlang::hash(list("first distinct diagnostic")))
  rlang::reset_message_verbosity(rlang::hash(list("second distinct diagnostic")))

  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    expect_message(dev_inform("first distinct diagnostic"),
                   "first distinct diagnostic")
    expect_message(dev_inform("second distinct diagnostic"),
                   "second distinct diagnostic")
  })
})

test_that("dev_inform()'s explicit .id overrides the default for identical templates", {
  # Two call sites that pass the exact same literal template (as
  # apply_filter_set()'s "could not be read" / "failed and was not
  # applied" sites do, both literally "{msg}") would hash to the same
  # default id and incorrectly share one repeat-limit window between them.
  # An explicit `.id` is the documented way around exactly this - confirm
  # it actually gives each call its own window even though the template
  # text is identical.
  rlang::reset_message_verbosity("phs_dev_mode_test_explicit_id_a")
  rlang::reset_message_verbosity("phs_dev_mode_test_explicit_id_b")

  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    msg <- "first payload"
    expect_message(
      dev_inform("{msg}", .id = "phs_dev_mode_test_explicit_id_a"),
      "first payload"
    )
    msg <- "second payload"
    expect_message(
      dev_inform("{msg}", .id = "phs_dev_mode_test_explicit_id_b"),
      "second payload"
    )
  })
})
