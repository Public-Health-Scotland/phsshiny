# Auth matchers and identity resolution

test_that("role() creates a phs_auth_matcher", {
  m <- role("admin")
  expect_s3_class(m, "phs_auth_matcher")
  expect_equal(m$type, "role")
  expect_equal(m$value, "admin")
})

test_that("group() creates a phs_auth_matcher", {
  m <- group("nhs-lothian")
  expect_s3_class(m, "phs_auth_matcher")
  expect_equal(m$type, "group")
})

test_that("user() creates a phs_auth_matcher", {
  m <- user("jane.smith")
  expect_s3_class(m, "phs_auth_matcher")
  expect_equal(m$type, "user")
})

test_that("matchers validate inputs", {
  expect_error(role(123))
  expect_error(group(NULL))
  expect_error(user(c("a", "b")))
})

test_that("matcher_matches() checks role correctly", {
  identity <- list(username = "u", groups = c("g1"), role = "admin")
  expect_true(matcher_matches(role("admin"), identity))
  expect_false(matcher_matches(role("viewer"), identity))
})

test_that("matcher_matches() checks group correctly", {
  identity <- list(username = "u", groups = c("nhs-lothian", "staff"), role = "viewer")
  expect_true(matcher_matches(group("nhs-lothian"), identity))
  expect_false(matcher_matches(group("nhs-ggc"), identity))
})

test_that("matcher_matches() checks username correctly", {
  identity <- list(username = "jane.smith", groups = character(0), role = "viewer")
  expect_true(matcher_matches(user("jane.smith"), identity))
  expect_false(matcher_matches(user("john.doe"), identity))
})

test_that("any_matcher_matches() returns TRUE if any match", {
  identity <- list(username = "jane", groups = "staff", role = "owner")
  expect_true(any_matcher_matches(list(role("admin"), role("owner")), identity))
  expect_false(any_matcher_matches(list(role("admin"), role("viewer")), identity))
})

test_that("phs_auth() creates a valid descriptor", {
  auth <- phs_auth(provider = "connect",
                   roles = c("viewer", "admin"),
                   default_role = "viewer")
  expect_s3_class(auth, "phs_auth_config")
  expect_equal(auth$provider, "connect")
  expect_equal(auth$default_role, "viewer")
})

test_that("phs_auth() rejects invalid default_role", {
  expect_error(phs_auth(roles = c("a", "b"), default_role = "c"))
})

test_that("phs_auth() rejects non-function role_source", {
  expect_error(phs_auth(role_source = "not-a-function"))
})

test_that("resolve_identity() returns dev identity for provider=none", {
  auth <- phs_auth(provider = "none", roles = c("viewer", "admin"))
  # Minimal mock session — not testing real session headers
  identity <- resolve_identity(auth, session = NULL)
  # provider=none bypasses session, so pass NULL; but function checks provider first
  # Actually needs to handle NULL session gracefully for "none" provider
  # The implementation returns early for "none" before touching session
  expect_equal(identity$username, "dev.user")
  expect_equal(identity$role, "admin") # last role = most permissive
})

test_that("resolve_identity() returns anonymous for NULL auth_config", {
  identity <- resolve_identity(NULL, session = NULL)
  expect_equal(identity$username, "anonymous")
  expect_equal(identity$role, "viewer")
})
