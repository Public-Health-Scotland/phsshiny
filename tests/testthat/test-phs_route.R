test_that("phs_route() creates a valid descriptor", {
  r <- phs_route("/products/:slug", page = "products")
  expect_s3_class(r, "phs_route")
  expect_s3_class(r, "phs_descriptor")
  expect_equal(r$page, "products")
  # Leading slash stripped during storage
  expect_equal(r$path, "products/:slug")
  expect_null(r$role)
})

test_that("phs_route() accepts role restriction", {
  r <- phs_route("/admin", page = "admin", role = c("admin", "owner"))
  expect_equal(r$role, c("admin", "owner"))
})

test_that("phs_route() validates inputs", {
  expect_error(phs_route(123, "page"))
  expect_error(phs_route("/path", 123))
  expect_error(phs_route("/path", "page", role = 123))
})

test_that("match_route() matches exact paths", {
  routes <- list(
    phs_route("/", page = "home"),
    phs_route("/about", page = "about")
  )
  result <- match_route("about", routes)
  expect_equal(result$route$page, "about")
  expect_equal(result$params, list())
})

test_that("match_route() extracts dynamic params", {
  routes <- list(phs_route("/products/:slug", page = "products"))
  result <- match_route("products/my-app", routes)
  expect_equal(result$route$page, "products")
  expect_equal(result$params$slug, "my-app")
})

test_that("match_route() returns NULL for no match", {
  routes <- list(phs_route("/about", page = "about"))
  result <- match_route("nonexistent", routes)
  expect_null(result$route)
  expect_equal(result$params, list())
})

test_that("match_route() handles multi-segment paths", {
  routes <- list(phs_route("/products/:id/edit", page = "edit"))
  result <- match_route("products/42/edit", routes)
  expect_equal(result$route$page, "edit")
  expect_equal(result$params$id, "42")
})

test_that("extract_route_params() works", {
  params <- extract_route_params("products/my-app", "/products/:slug")
  expect_equal(params$slug, "my-app")
})

test_that("match_route() returns empty list when routes is empty", {
  result <- match_route("anything", list())
  expect_null(result$route)
  expect_equal(result$params, list())
})
