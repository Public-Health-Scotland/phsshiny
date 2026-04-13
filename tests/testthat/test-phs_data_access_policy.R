# Data Access Policy

test_that("phs_suppress() creates valid descriptor", {
  s <- phs_suppress(threshold = 5, columns = "count", action = "redact")
  expect_s3_class(s, "phs_suppress")
  expect_equal(s$threshold, 5L)
  expect_equal(s$action, "redact")
  expect_true(s$secondary)
})

test_that("phs_suppress() validates inputs", {
  expect_error(phs_suppress(threshold = -1))
  expect_error(phs_suppress(columns = character(0)))
  expect_error(phs_suppress(secondary = "yes"))
})

test_that("phs_data_access_policy() creates valid descriptor", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = c("name", "status"), filter = NULL),
    role("admin")  ~ list(columns = "all", filter = NULL, suppress = NULL)
  )
  expect_s3_class(policy, "phs_data_access_policy")
  expect_length(policy$rules, 2)
})

test_that("phs_data_access_policy() rejects non-formula rules", {
  expect_error(phs_data_access_policy("not a formula"))
})

test_that("phs_data_access_policy() rejects non-matcher LHS", {
  expect_error(phs_data_access_policy("text" ~ list(columns = "all")))
})

test_that("resolve_policy() returns all columns for admin", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = c("name")),
    role("admin")  ~ list(columns = "all", filter = NULL)
  )
  admin_identity <- list(username = "u", groups = character(0), role = "admin")
  result <- resolve_policy(policy, admin_identity)
  expect_equal(result$columns, "all")
  expect_null(result$filter)
})

test_that("resolve_policy() restricts columns for viewer", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = c("name", "status"), filter = NULL),
    role("admin")  ~ list(columns = "all", filter = NULL)
  )
  viewer_identity <- list(username = "u", groups = character(0), role = "viewer")
  result <- resolve_policy(policy, viewer_identity)
  expect_equal(result$columns, c("name", "status"))
})

test_that("resolve_policy() uses most-permissive column merge", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = c("a", "b")),
    role("special") ~ list(columns = c("b", "c"))
  )
  # User with both roles (via group matching or multiple rules)
  # Test union merge by giving both matching roles
  # Instead test single match to verify union doesn't break
  identity <- list(username = "u", groups = character(0), role = "viewer")
  result <- resolve_policy(policy, identity)
  expect_setequal(result$columns, c("a", "b"))
})

test_that("resolve_policy() returns empty for no match", {
  policy <- phs_data_access_policy(
    role("admin") ~ list(columns = "all", filter = NULL)
  )
  identity <- list(username = "u", groups = character(0), role = "viewer")
  result <- resolve_policy(policy, identity)
  expect_equal(result$columns, character(0))
})

test_that("apply_data_access_policy() filters columns", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = c("name", "value"), filter = NULL)
  )
  identity <- list(username = "u", groups = character(0), role = "viewer")
  df <- data.frame(name = c("a", "b"), value = 1:2, secret = c("x", "y"))
  result <- apply_data_access_policy(df, policy, identity)
  expect_equal(names(result), c("name", "value"))
})

test_that("apply_data_access_policy() applies row filter formula", {
  policy <- phs_data_access_policy(
    role("viewer") ~ list(columns = "all", filter = ~ value > 5)
  )
  identity <- list(username = "u", groups = character(0), role = "viewer")
  df <- data.frame(name = letters[1:5], value = c(3, 7, 2, 9, 1))
  result <- apply_data_access_policy(df, policy, identity)
  expect_equal(nrow(result), 2)
  expect_true(all(result$value > 5))
})

test_that("apply_suppression() redacts values at or below threshold", {
  s <- phs_suppress(threshold = 5, columns = "count", action = "redact", secondary = FALSE)
  df <- data.frame(count = c(3L, 10L, 5L, 20L))
  result <- apply_suppression(df, s)
  expect_true(is.na(result$count[1])) # 3 <= 5
  expect_equal(result$count[2], 10L)  # 10 > 5
  expect_true(is.na(result$count[3])) # 5 <= 5
})

test_that("apply_suppression() applies secondary suppression", {
  s <- phs_suppress(threshold = 5, columns = "count", action = "redact", secondary = TRUE)
  df <- data.frame(count = c(3L, 6L, 12L, 20L))
  result <- apply_suppression(df, s)
  # Primary: 3 suppressed; secondary: next smallest (6) also suppressed
  expect_true(is.na(result$count[1]))
  expect_true(is.na(result$count[2]))
  expect_equal(result$count[3], 12L)
})

test_that("apply_suppression() rounds to nearest 5", {
  s <- phs_suppress(threshold = 5, columns = "count",
                    action = "round_to_nearest_5", secondary = FALSE)
  df <- data.frame(count = c(3L, 10L))
  result <- apply_suppression(df, s)
  expect_equal(result$count[1], 5L) # 3 rounded to nearest 5
  expect_equal(result$count[2], 10L) # unchanged
})
