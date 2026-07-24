# Unit tests for configuration system (phs_config.R)

# ==============================================================================
# phs_config() tests
# ==============================================================================

test_that("phs_config() returns a list", {
  config <- phs_config()
  expect_type(config, "list")
})

test_that("phs_config() contains expected default sections", {
  config <- phs_config()
  expect_true("theme" %in% names(config))
  expect_true("compliance" %in% names(config))
  expect_true("performance" %in% names(config))
  expect_true("layout" %in% names(config))
  expect_true("metadata" %in% names(config))
})

test_that("phs_config() accepts list configuration", {
  custom_config <- list(
    theme = list(preset = "custom"),
    metadata = list(show_version = FALSE)
  )
  config <- phs_config(config = custom_config)

  expect_equal(config$theme$preset, "custom")
  expect_false(config$metadata$show_version)
})

test_that("phs_config() accepts YAML file path", {
  # Create temporary YAML file
  temp_yaml <- tempfile(fileext = ".yml")
  writeLines(
    c(
      "default:",
      "  theme:",
      "    preset: yaml-test",
      "  custom_value: test123"
    ),
    temp_yaml
  )

  config <- phs_config(config = temp_yaml)
  expect_equal(config$theme$preset, "yaml-test")
  expect_equal(config$custom_value, "test123")

  unlink(temp_yaml)
})

test_that("phs_config() warns for missing config file", {
  expect_warning(
    phs_config(config = "nonexistent-file.yml"),
    "Configuration file not found"
  )
})

test_that("phs_config() warns for invalid config type", {
  expect_warning(
    phs_config(config = 123),
    "Invalid config type"
  )
})

test_that("phs_config() merges app config over defaults", {
  # Default has show_version = TRUE
  default_config <- phs_config()
  expect_true(default_config$metadata$show_version)

  # Override to FALSE
  config <- phs_config(config = list(metadata = list(show_version = FALSE)))
  expect_false(config$metadata$show_version)

  # Other defaults should still be present
  expect_true("compliance" %in% names(config))
})

test_that("phs_config() rejects a non-character env", {
  expect_error(phs_config(env = 123), "env")
  expect_error(phs_config(env = c("default", "production")), "env")
})

test_that("phs_config() supports environment-specific config", {
  temp_yaml <- tempfile(fileext = ".yml")
  writeLines(
    c(
      "default:",
      "  env_name: default",
      "  shared: shared-value",
      "production:",
      "  env_name: production"
    ),
    temp_yaml
  )

  # Load default
  config_default <- phs_config(config = temp_yaml, env = "default")
  expect_equal(config_default$env_name, "default")
  expect_equal(config_default$shared, "shared-value")

  # Load production
  config_prod <- phs_config(config = temp_yaml, env = "production")
  expect_equal(config_prod$env_name, "production")

  unlink(temp_yaml)
})

# ==============================================================================
# phs_config_get() tests
# ==============================================================================

test_that("phs_config_get() retrieves simple keys", {
  phs_config()
  value <- phs_config_get("theme")
  expect_type(value, "list")
})

test_that("phs_config_get() retrieves nested keys with dot notation", {
  phs_config()
  value <- phs_config_get("theme.preset")
  expect_type(value, "character")
})

test_that("phs_config_get() returns default for missing keys", {
  phs_config()
  value <- phs_config_get("nonexistent.key", default = "default-value")
  expect_equal(value, "default-value")
})

test_that("phs_config_get() returns NULL for missing keys without default", {
  phs_config()
  value <- phs_config_get("nonexistent.deeply.nested.key")
  expect_null(value)
})

test_that("phs_config_get() rejects a non-character key", {
  expect_error(phs_config_get(key = 123), "key")
  expect_error(phs_config_get(key = c("a", "b")), "key")
})

test_that("phs_config_get() rejects a non-list config", {
  expect_error(
    phs_config_get("theme.preset", config = "not-a-list"),
    "config"
  )
})

test_that("phs_config_get() accepts external config parameter", {
  external_config <- list(
    custom = list(nested = list(value = "found-it"))
  )

  value <- phs_config_get("custom.nested.value", config = external_config)
  expect_equal(value, "found-it")
})

test_that("phs_config_get() loads defaults if no config loaded", {
  # Clear any existing config
  rm(list = ls(envir = phs_config_env), envir = phs_config_env)

  # Should auto-load defaults
  value <- phs_config_get("theme.preset")
  expect_false(is.null(value))
})

# ==============================================================================
# phs_config_set() tests
# ==============================================================================

test_that("phs_config_set() rejects a non-character key", {
  expect_error(phs_config_set(key = 123, value = "x"), "key")
  expect_error(phs_config_set(key = c("a", "b"), value = "x"), "key")
})

test_that("phs_config_set() sets simple keys", {
  phs_config()
  phs_config_set("new_key", "new_value")

  value <- phs_config_get("new_key")
  expect_equal(value, "new_value")
})

test_that("phs_config_set() sets nested keys", {
  phs_config()
  phs_config_set("metadata.custom_field", "custom_value")

  value <- phs_config_get("metadata.custom_field")
  expect_equal(value, "custom_value")
})

test_that("phs_config_set() creates intermediate keys", {
  phs_config()
  phs_config_set("deeply.nested.new.key", "deep_value")

  value <- phs_config_get("deeply.nested.new.key")
  expect_equal(value, "deep_value")
})

test_that("phs_config_set() returns config invisibly", {
  phs_config()
  result <- phs_config_set("test_key", "test_value")

  expect_invisible(phs_config_set("test_key2", "test_value2"))
  expect_type(result, "list")
  expect_equal(result$test_key, "test_value")
})

# ==============================================================================
# merge_config() tests (internal)
# ==============================================================================

test_that("merge_config() combines two lists", {
  base <- list(a = 1, b = 2)
  override <- list(b = 3, c = 4)

  result <- phsshiny:::merge_config(base, override)

  expect_equal(result$a, 1)
  expect_equal(result$b, 3)  # Overridden

  expect_equal(result$c, 4)  # Added
})

test_that("merge_config() handles nested lists", {
  base <- list(
    theme = list(preset = "default", color = "blue"),
    metadata = list(show = TRUE)
  )
  override <- list(
    theme = list(preset = "custom")
  )

  result <- phsshiny:::merge_config(base, override)

  expect_equal(result$theme$preset, "custom")
  expect_equal(result$theme$color, "blue")  # Preserved
  expect_true(result$metadata$show)  # Preserved
})

test_that("merge_config() handles empty override", {
  base <- list(a = 1, b = 2)

  result <- phsshiny:::merge_config(base, list())
  expect_equal(result, base)

  result2 <- phsshiny:::merge_config(base, NULL)
  expect_equal(result2, base)
})

test_that("merge_config() handles deeply nested structures", {
  base <- list(
    level1 = list(
      level2 = list(
        level3 = list(value = "base")
      )
    )
  )
  override <- list(
    level1 = list(
      level2 = list(
        level3 = list(value = "override", new = "added")
      )
    )
  )

  result <- phsshiny:::merge_config(base, override)

  expect_equal(result$level1$level2$level3$value, "override")
  expect_equal(result$level1$level2$level3$new, "added")
})

# ==============================================================================
# get_builtin_defaults() tests (internal)
# ==============================================================================

test_that("get_builtin_defaults() returns expected structure", {
  defaults <- phsshiny:::get_builtin_defaults()

  expect_type(defaults, "list")
  expect_true("theme" %in% names(defaults))
  expect_true("compliance" %in% names(defaults))
  expect_true("performance" %in% names(defaults))
  expect_true("layout" %in% names(defaults))
  expect_true("metadata" %in% names(defaults))
})

test_that("get_builtin_defaults() theme section is correct", {
  defaults <- phsshiny:::get_builtin_defaults()

  expect_equal(defaults$theme$preset, "phs")
  expect_null(defaults$theme$brand)
})

test_that("get_builtin_defaults() compliance section is correct", {
  defaults <- phsshiny:::get_builtin_defaults()

  expect_true(defaults$compliance$accessibility_statement$enabled)
  expect_true(defaults$compliance$privacy_notice$enabled)
  expect_true(defaults$compliance$about_data$enabled)
})

test_that("get_builtin_defaults() metadata section is correct", {
  defaults <- phsshiny:::get_builtin_defaults()

  expect_true(defaults$metadata$show_version)
  expect_true(defaults$metadata$show_data_updated)
  expect_false(defaults$metadata$show_contact)
})

# ==============================================================================
# Edge cases and error handling
# ==============================================================================

test_that("phs_config() handles malformed YAML gracefully", {
  temp_yaml <- tempfile(fileext = ".yml")
  writeLines(
    c(
      "this is not: valid: yaml: syntax:"
    ),
    temp_yaml
  )

  # Should either warn or error, not crash
  expect_error(phs_config(config = temp_yaml))

  unlink(temp_yaml)
})

test_that("config system maintains state across calls", {
  # Set initial config
  phs_config(config = list(test_state = "initial"))
  expect_equal(phs_config_get("test_state"), "initial")

  # Update via set
  phs_config_set("test_state", "updated")
  expect_equal(phs_config_get("test_state"), "updated")

  # Reload config resets state
  phs_config()
  expect_null(phs_config_get("test_state"))
})
