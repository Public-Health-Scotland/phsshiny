# Tests for the publication subtype wrappers (phs_accredited_official_stats,
# phs_official_stats, phs_official_stats_in_dev). These wrap phs_publication
# with a fixed publication_type label and a machine-readable subtype key.

# Helper: minimal home page so phs_publication accepts the call without
# tripping on a missing home_page.
test_home <- function() {
  phs_home_page(phs_section("Overview", phs_text("Test app.")))
}

# Helper: shadow phs_publication with a stub that captures its arguments,
# run `thunk` (a zero-arg function that calls one of the subtype wrappers),
# and return the captured args.
capture_publication_call <- function(thunk) {
  captured <- new.env(parent = emptyenv())
  testthat::with_mocked_bindings(
    thunk(),
    phs_publication = function(...) {
      args <- list(...)
      captured$metadata <- args$metadata
      captured$banner <- args$banner
      captured$title <- args$title
      "ok"  # sentinel; real return value irrelevant
    },
    .package = "phsshiny"
  )
  as.list(captured)
}

test_that("phs_accredited_official_stats sets fixed publication_type + subtype", {
  result <- capture_publication_call(function() {
    phs_accredited_official_stats(
      title = "Test app",
      home_page = test_home()
    )
  })
  expect_equal(
    result$metadata$publication_type, "Accredited official statistics"
  )
  expect_equal(
    result$metadata$publication_subtype, "accredited_official_stats"
  )
})

test_that("phs_official_stats sets the right label and subtype", {
  result <- capture_publication_call(function() {
    phs_official_stats(title = "Test app", home_page = test_home())
  })
  expect_equal(result$metadata$publication_type, "Official statistics")
  expect_equal(result$metadata$publication_subtype, "official_stats")
})

test_that("phs_official_stats_in_dev sets the right label, subtype, and banner", {
  result <- capture_publication_call(function() {
    phs_official_stats_in_dev(title = "Test app", home_page = test_home())
  })
  expect_equal(
    result$metadata$publication_type, "Official statistics in development"
  )
  expect_equal(result$metadata$publication_subtype, "official_stats_in_dev")
  # Default development banner is auto-injected when banner = NULL.
  expect_s3_class(result$banner, "phs_banner")
})

test_that("phs_official_stats_in_dev respects a consumer-supplied banner", {
  custom <- phs_banner(type = "beta", message = "Bespoke notice.")
  result <- capture_publication_call(function() {
    phs_official_stats_in_dev(
      title = "Test app",
      home_page = test_home(),
      banner = custom
    )
  })
  # Consumer banner wins; no auto-injection of development banner.
  expect_identical(result$banner, custom)
})

test_that("phs_accredited_official_stats accepts banners (e.g. PRA)", {
  custom <- phs_banner(type = "prerelease", message = "Pre-release access.")
  result <- capture_publication_call(function() {
    phs_accredited_official_stats(
      title = "Test app",
      home_page = test_home(),
      banner = custom
    )
  })
  expect_identical(result$banner, custom)
})

test_that("subtypes reject consumer-supplied metadata$publication_type", {
  expect_error(
    phs_accredited_official_stats(
      title = "Test app",
      home_page = test_home(),
      metadata = list(publication_type = "Custom Label")
    ),
    "publication_type cannot be supplied"
  )
  expect_error(
    phs_official_stats(
      title = "Test app",
      home_page = test_home(),
      metadata = list(publication_type = "Custom Label")
    ),
    "publication_type cannot be supplied"
  )
  expect_error(
    phs_official_stats_in_dev(
      title = "Test app",
      home_page = test_home(),
      metadata = list(publication_type = "Custom Label")
    ),
    "publication_type cannot be supplied"
  )
})

# ==============================================================================
# Input validation
# ==============================================================================

test_that("subtypes reject a non-character title", {
  expect_error(
    phs_official_stats(title = 123, home_page = test_home()),
    "title"
  )
  expect_error(
    phs_accredited_official_stats(title = list("bad"), home_page = test_home()),
    "title"
  )
})

test_that("subtypes reject a non-character subtitle", {
  expect_error(
    phs_official_stats(
      title = "Test app", subtitle = 123, home_page = test_home()
    ),
    "subtitle"
  )
})

test_that("subtypes reject non-list metadata", {
  expect_error(
    phs_official_stats(
      title = "Test app", home_page = test_home(), metadata = "not-a-list"
    ),
    "metadata"
  )
})

test_that("subtypes reject a non-logical theme_mode", {
  expect_error(
    phs_official_stats_in_dev(
      title = "Test app", home_page = test_home(), theme_mode = "yes"
    ),
    "theme_mode"
  )
})

test_that("subtypes accept valid input unchanged", {
  result <- capture_publication_call(function() {
    phs_official_stats(
      title = "Test app",
      subtitle = "A subtitle",
      home_page = test_home(),
      metadata = list(publication_date = "2026-04-28"),
      theme_mode = TRUE
    )
  })
  expect_equal(result$title, "Test app")
  expect_equal(result$metadata$publication_type, "Official statistics")
})

test_that("subtypes preserve other metadata keys", {
  result <- capture_publication_call(function() {
    phs_accredited_official_stats(
      title = "Test app",
      home_page = test_home(),
      metadata = list(
        publication_date = "2026-03-14",
        period_covered = "Q4 2025",
        next_update = "2026-06-13",
        contact = list(name = "Team", email = "team@phs.scot")
      )
    )
  })
  expect_equal(result$metadata$publication_date, "2026-03-14")
  expect_equal(result$metadata$period_covered, "Q4 2025")
  expect_equal(result$metadata$next_update, "2026-06-13")
  expect_equal(result$metadata$contact$email, "team@phs.scot")
  # Subtype-set keys are still present.
  expect_equal(
    result$metadata$publication_type, "Accredited official statistics"
  )
})
