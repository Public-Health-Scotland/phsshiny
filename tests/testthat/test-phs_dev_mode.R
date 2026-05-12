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

test_that("phs_dev_inform() is silent when dev mode is off", {
  withr::with_options(list(phsshiny.dev_mode = FALSE), {
    expect_silent(phs_dev_inform("should not appear"))
  })
})

test_that("phs_dev_inform() emits when dev mode is on", {
  withr::with_options(list(phsshiny.dev_mode = TRUE), {
    expect_message(
      phs_dev_inform("diagnostic visible"),
      "diagnostic visible"
    )
  })
})
