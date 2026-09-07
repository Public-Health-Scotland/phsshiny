# Unit tests for theme utilities (utils_theme.R)

# ==============================================================================
# Test fixtures
# ==============================================================================

# Minimal SCSS content for testing parse_scss_variables()
scss_minimal <- c(
  "$phs-purple: #3f3685;",
  "$phs-magenta: #9b4394;",
  "$primary: $phs-purple;",
  "$secondary: $phs-magenta;",
  "$background: #ffffff;",
  "$foreground: $phs-purple;",
  "$bg: $background;",
  "$fg: $foreground;"
)

# Real SCSS content pulled from phs-brand.scss (subset)
scss_real <- readLines(
  system.file("sass", "phs-brand.scss", package = "phsshiny"),
  warn = FALSE
)

# ==============================================================================
# parse_scss_variables() tests
# ==============================================================================

test_that("parse_scss_variables() returns expected structure", {
  parsed <- parse_scss_variables(scss_real)

  expect_type(parsed, "list")
  expect_true(all(c(
    "variables", "color_palette", "semantic_colors",
    "spacing", "typography", "layout"
  ) %in% names(parsed)))
})

test_that("parse_scss_variables() extracts colour palette from real SCSS", {
  parsed <- parse_scss_variables(scss_real)

  expect_true("phs-purple" %in% names(parsed$color_palette))
  expect_true("phs-magenta" %in% names(parsed$color_palette))
  expect_true("phs-blue" %in% names(parsed$color_palette))
  expect_true("phs-teal" %in% names(parsed$color_palette))
  expect_true("phs-rust" %in% names(parsed$color_palette))

  # Hex values should be uppercase

  expect_match(parsed$color_palette[["phs-purple"]], "^#[0-9A-F]{6}$")
})

test_that("parse_scss_variables() extracts semantic colours", {
  parsed <- parse_scss_variables(scss_real)

  expect_true("primary" %in% names(parsed$semantic_colors))
  expect_true("secondary" %in% names(parsed$semantic_colors))
  expect_true("success" %in% names(parsed$semantic_colors))
  expect_true("danger" %in% names(parsed$semantic_colors))
})

test_that("parse_scss_variables() extracts typography", {
  parsed <- parse_scss_variables(scss_real)

  expect_type(parsed$typography, "list")
  expect_false(is.null(parsed$typography$base))
  expect_false(is.null(parsed$typography$base$family))
})

test_that("parse_scss_variables() extracts spacing with scale", {
  parsed <- parse_scss_variables(scss_real)

  expect_type(parsed$spacing, "list")
  expect_true("scale" %in% names(parsed$spacing))
  expect_type(parsed$spacing$scale, "double")
  expect_true(length(parsed$spacing$scale) >= 4)
})

test_that("parse_scss_variables() extracts layout", {
  parsed <- parse_scss_variables(scss_real)

  expect_type(parsed$layout, "list")
  expect_false(is.null(parsed$layout$`max-width`))
})

test_that("parse_scss_variables() handles empty input", {
  parsed <- parse_scss_variables(character(0))

  expect_type(parsed, "list")
  expect_equal(length(parsed$color_palette), 0)
})

test_that("parse_scss_variables() handles comment-only input", {
  parsed <- parse_scss_variables(c("// This is a comment", "// Another comment"))

  expect_type(parsed, "list")
  expect_equal(length(parsed$color_palette), 0)
})

# ==============================================================================
# parse_spacing_scale() tests
# ==============================================================================

test_that("parse_spacing_scale() extracts values from real SCSS with comments", {
  scale <- phsshiny:::parse_spacing_scale(scss_real)

  expect_type(scale, "double")
  expect_true(4 %in% scale)
  expect_true(8 %in% scale)
  expect_true(16 %in% scale)
  expect_true(64 %in% scale)
  expect_equal(length(scale), 8)
})

test_that("parse_spacing_scale() returns default for missing map", {
  scale <- phsshiny:::parse_spacing_scale(c("$color: #fff;"))

  expect_equal(scale, c(4, 8, 12, 16, 24, 32, 48, 64))
})

test_that("parse_spacing_scale() falls back to multiplier extraction", {
  # SCSS with multiplier patterns but no comments
  scss_no_comments <- c(
    "$phs-spacing-base: 4px;",
    "$phs-spacing-scale: (",
    "  1: $phs-spacing-base * 1,",
    "  2: $phs-spacing-base * 2,",
    "  4: $phs-spacing-base * 4,",
    ");"
  )

  scale <- phsshiny:::parse_spacing_scale(scss_no_comments)

  expect_type(scale, "double")
  expect_true(4 %in% scale)
  expect_true(8 %in% scale)
  expect_true(16 %in% scale)
})

# ==============================================================================
# resolve_color_to_hex() tests
# ==============================================================================

test_that("resolve_color_to_hex() returns hex passthrough", {
  result <- phsshiny:::resolve_color_to_hex("#3F3685", list())
  expect_equal(result, "#3F3685")
})

test_that("resolve_color_to_hex() resolves direct variable", {
  vars <- list(`phs-purple` = "#3f3685")
  result <- phsshiny:::resolve_color_to_hex("$phs-purple", vars)
  expect_equal(result, "#3F3685")
})

test_that("resolve_color_to_hex() resolves chained variables", {
  vars <- list(
    primary = "$phs-purple",
    `phs-purple` = "#3f3685"
  )
  result <- phsshiny:::resolve_color_to_hex("$primary", vars)
  expect_equal(result, "#3F3685")
})

test_that("resolve_color_to_hex() warns on circular references", {
  vars <- list(
    a = "$b",
    b = "$a"
  )
  expect_warning(
    phsshiny:::resolve_color_to_hex("$a", vars),
    "Circular colour reference"
  )
})

test_that("resolve_color_to_hex() warns on max depth exceeded", {
  # Create a long chain that exceeds max_depth
  vars <- list()
  for (i in 1:15) {
    vars[[paste0("v", i)]] <- paste0("$v", i + 1)
  }
  vars[["v16"]] <- "#000000"

  expect_warning(
    phsshiny:::resolve_color_to_hex("$v1", vars, max_depth = 5),
    "Maximum colour resolution depth"
  )
})

test_that("resolve_color_to_hex() returns original for unresolvable refs", {
  result <- phsshiny:::resolve_color_to_hex("$nonexistent", list())
  expect_equal(result, "$nonexistent")
})

# ==============================================================================
# resolve_color_references() tests
# ==============================================================================

test_that("resolve_color_references() resolves $ references to palette names", {
  # When values are $-prefixed and match phs-* palette vars, the function

  # resolves to the palette *name* (not hex) so YAML can reference by name
  semantic <- list(primary = "$phs-purple", secondary = "$phs-magenta")
  variables <- list(
    `phs-purple` = "#3f3685",
    `phs-magenta` = "#9b4394"
  )

  result <- phsshiny:::resolve_color_references(semantic, variables)

  expect_equal(result$primary, "phs-purple")
  expect_equal(result$secondary, "phs-magenta")
})

test_that("resolve_color_references() preserves non-reference values", {
  semantic <- list(background = "#ffffff")
  variables <- list()

  result <- phsshiny:::resolve_color_references(semantic, variables)
  expect_equal(result$background, "#ffffff")
})

# ==============================================================================
# resolve_scss_functions() tests
# ==============================================================================

test_that("resolve_scss_functions() resolves map-get", {
  result <- phsshiny:::resolve_scss_functions(
    "map-get($phs-spacing-scale, 4)"
  )
  expect_equal(result, "16px")
})

test_that("resolve_scss_functions() passes through plain values", {
  expect_equal(phsshiny:::resolve_scss_functions("1200px"), "1200px")
  expect_equal(phsshiny:::resolve_scss_functions("auto"), "auto")
})

test_that("resolve_scss_functions() handles non-character input", {
  expect_equal(phsshiny:::resolve_scss_functions(42), 42)
  expect_null(phsshiny:::resolve_scss_functions(NULL))
})

test_that("resolve_scss_functions() respects custom spacing_base", {
  result <- phsshiny:::resolve_scss_functions(
    "map-get($phs-spacing-scale, 4)",
    spacing_base = 8
  )
  expect_equal(result, "32px")
})

# ==============================================================================
# generate_brand_yaml() round-trip tests
# ==============================================================================

test_that("generate_brand_yaml() returns valid YAML string", {
  yaml_str <- generate_brand_yaml(output_path = FALSE)
  expect_type(yaml_str, "character")
  expect_true(nchar(yaml_str) > 100)

  # Should be parseable YAML
  parsed <- yaml::yaml.load(yaml_str)
  expect_type(parsed, "list")
})

test_that("generate_brand_yaml() preserves palette colours", {
  yaml_str <- generate_brand_yaml(output_path = FALSE)
  parsed <- yaml::yaml.load(yaml_str)

  expect_true("phs-purple" %in% names(parsed$color$palette))
  expect_match(parsed$color$palette$`phs-purple`, "^#")
})

test_that("generate_brand_yaml() resolves content-padding to pixels", {
  yaml_str <- generate_brand_yaml(output_path = FALSE)
  parsed <- yaml::yaml.load(yaml_str)

  expect_equal(parsed$layout$`content-padding`, "16px")
})

test_that("generate_brand_yaml() stamps the version from the source DESCRIPTION", {
  # A throwaway package root whose DESCRIPTION carries a version that no
  # installed copy could have, so the only way to see it is by reading the
  # file beside the SCSS.
  root <- withr::local_tempdir()
  dir.create(file.path(root, "inst", "sass"), recursive = TRUE)
  file.copy(
    system.file("sass", "phs-brand.scss", package = "phsshiny"),
    file.path(root, "inst", "sass", "phs-brand.scss")
  )
  writeLines(
    c("Package: phsshiny", "Version: 9.9.9", "Title: Throwaway"),
    file.path(root, "DESCRIPTION")
  )

  yaml_str <- withr::with_dir(root, generate_brand_yaml(output_path = FALSE))
  parsed <- yaml::yaml.load(yaml_str)
  expect_equal(parsed$meta$version, "9.9.9")
})

test_that("read_description_version() falls back when no file is available", {
  expect_equal(read_description_version(NULL), "unknown")
  expect_equal(read_description_version(tempfile()), "unknown")
})

test_that("generate_brand_yaml() writes to file when given output_path", {
  temp_file <- tempfile(fileext = ".yml")
  on.exit(unlink(temp_file), add = TRUE)

  result <- generate_brand_yaml(output_path = temp_file)
  expect_true(file.exists(temp_file))

  content <- yaml::read_yaml(temp_file)
  expect_true("meta" %in% names(content))
  expect_true("color" %in% names(content))
})

# ==============================================================================
# build_yaml_structure() tests
# ==============================================================================

test_that("build_yaml_structure() has expected top-level keys", {
  parsed <- parse_scss_variables(scss_real)
  structure <- phsshiny:::build_yaml_structure(parsed)

  expect_true(all(c("meta", "color", "typography", "spacing", "layout") %in%
    names(structure)))
})

test_that("build_yaml_structure() uses default metadata", {
  parsed <- parse_scss_variables(scss_real)
  structure <- phsshiny:::build_yaml_structure(parsed)

  expect_equal(structure$meta$name$short, "PHS")
  expect_equal(structure$meta$name$full, "Public Health Scotland")
})

test_that("build_yaml_structure() accepts custom metadata", {
  parsed <- parse_scss_variables(scss_real)
  custom_meta <- list(name = list(full = "Test Org", short = "TO"))
  structure <- phsshiny:::build_yaml_structure(parsed, meta = custom_meta)

  expect_equal(structure$meta$name$short, "TO")
})

# ==============================================================================
# extract_font_families() tests
# ==============================================================================

test_that("extract_font_families() handles known Google fonts", {
  result <- phsshiny:::extract_font_families("Source Sans 3")

  expect_type(result, "list")
  expect_true(length(result) > 0)
  expect_equal(result[[1]]$family, "Source Sans 3")
})

test_that("extract_font_families() handles comma-separated font stacks", {
  result <- phsshiny:::extract_font_families(
    '"Source Sans 3", "Open Sans", sans-serif'
  )

  expect_type(result, "list")
  expect_true(length(result) > 0)
})

# ==============================================================================
# resolve_asset_path() tests
# ==============================================================================

test_that("resolve_asset_path() returns NULL for NULL input", {
  expect_null(resolve_asset_path(NULL))
})

test_that("resolve_asset_path() returns NULL for empty string", {
  expect_null(resolve_asset_path(""))
})

test_that("resolve_asset_path() returns NULL for non-existent asset", {
  expect_null(resolve_asset_path("definitely-not-a-file-xyz.png"))
})

# ==============================================================================
# phs_theme_aware_img() tests
# ==============================================================================

test_that("phs_theme_aware_img() returns NULL for NULL asset_light", {
  expect_null(phs_theme_aware_img(NULL, alt = "test"))
})

test_that("phs_theme_aware_img() returns NULL for empty asset_light", {
  expect_null(phs_theme_aware_img("", alt = "test"))
})

# ==============================================================================
# extract_first_font_name() tests
# ==============================================================================

test_that("extract_first_font_name() extracts from quoted stack", {
  result <- phsshiny:::extract_first_font_name(
    '"Source Sans 3", "Open Sans", sans-serif'
  )
  expect_equal(result, "Source Sans 3")
})

test_that("extract_first_font_name() extracts from simple name", {
  result <- phsshiny:::extract_first_font_name("Roboto")
  expect_equal(result, "Roboto")
})

test_that("extract_first_font_name() returns default for NULL", {
  result <- phsshiny:::extract_first_font_name(NULL)
  expect_equal(result, "Source Sans 3")
})

test_that("extract_first_font_name() returns default for empty string", {
  result <- phsshiny:::extract_first_font_name("")
  expect_equal(result, "Source Sans 3")
})

# ==============================================================================
# collect_scss_file_paths() tests
# ==============================================================================

test_that("collect_scss_file_paths() returns character vector", {
  paths <- phsshiny:::collect_scss_file_paths()
  expect_type(paths, "character")
})

test_that("collect_scss_file_paths() returns paths in correct order", {
  paths <- phsshiny:::collect_scss_file_paths()

  # Correct order: brand → base → theme-modes → components
  # phs-base.scss MUST come before phs-theme-modes.scss because
  # phs-theme-modes.scss uses $card-radius defined in phs-base.scss
  if (length(paths) >= 4) {
    expect_true(grepl("phs-brand", paths[1]))
    expect_true(grepl("phs-base", paths[2]))
    expect_true(grepl("phs-theme-modes", paths[3]))
    expect_true(grepl("phs-components", paths[4]))
  }
})

test_that("collect_scss_file_paths() only returns existing files", {
  paths <- phsshiny:::collect_scss_file_paths()
  for (p in paths) {
    expect_true(file.exists(p))
  }
})

# ==============================================================================
# resolve_bg_fg_color() tests
# ==============================================================================

test_that("resolve_bg_fg_color() handles hex input", {
  result <- phsshiny:::resolve_bg_fg_color("#ffffff", list())
  expect_equal(result, "#FFFFFF")
})

test_that("resolve_bg_fg_color() handles variable reference", {
  vars <- list(`phs-purple` = "#3f3685")
  result <- phsshiny:::resolve_bg_fg_color("phs-purple", vars)
  expect_equal(result, "#3F3685")
})

test_that("resolve_bg_fg_color() returns default for NULL", {
  result <- phsshiny:::resolve_bg_fg_color(NULL, list())
  expect_equal(result, "#FFFFFF")
})

# ==============================================================================
# extract_theme_tokens() tests
# ==============================================================================

test_that("extract_theme_tokens() returns complete token set", {
  parsed <- parse_scss_variables(scss_real)
  tokens <- phsshiny:::extract_theme_tokens(parsed)

  expected_fields <- c(
    "bg", "fg", "primary", "secondary", "success",
    "warning", "danger", "info", "base_font_name", "heading_font_name"
  )
  expect_true(all(expected_fields %in% names(tokens)))
})

test_that("extract_theme_tokens() resolves primary to PHS purple hex", {
  parsed <- parse_scss_variables(scss_real)
  tokens <- phsshiny:::extract_theme_tokens(parsed)

  expect_equal(tokens$primary, "#3F3685")
})

test_that("extract_theme_tokens() resolves bg to white", {
  parsed <- parse_scss_variables(scss_real)
  tokens <- phsshiny:::extract_theme_tokens(parsed)

  expect_equal(tokens$bg, "#FFFFFF")
})

# ==============================================================================
# extract_theme_tokens_from_yaml() tests
# ==============================================================================

test_that("extract_theme_tokens_from_yaml() returns matching structure", {
  brand_data <- yaml::read_yaml(
    system.file("brand", "_brand.yml", package = "phsshiny")
  )
  tokens <- phsshiny:::extract_theme_tokens_from_yaml(brand_data)

  expected_fields <- c(
    "bg", "fg", "primary", "secondary", "success",
    "warning", "danger", "info", "base_font_name", "heading_font_name"
  )
  expect_true(all(expected_fields %in% names(tokens)))
})

test_that("extract_theme_tokens_from_yaml() resolves primary colour", {
  brand_data <- yaml::read_yaml(
    system.file("brand", "_brand.yml", package = "phsshiny")
  )
  tokens <- phsshiny:::extract_theme_tokens_from_yaml(brand_data)

  # Primary should resolve to PHS purple hex
  expect_match(tokens$primary, "^#[0-9A-F]{6}$")
})

# ==============================================================================
# build_phs_theme() tests
# ==============================================================================

test_that("build_phs_theme() creates a bs_theme object", {
  tokens <- list(
    bg = "#FFFFFF",
    fg = "#333333",
    primary = "#3F3685",
    secondary = "#9B4394",
    success = "#83BB26",
    warning = "#9B4394",
    danger = "#C73918",
    info = "#1E7F84",
    base_font_name = "Source Sans 3",
    heading_font_name = "Source Sans 3"
  )

  theme <- phsshiny:::build_phs_theme(tokens)
  expect_s3_class(theme, "bs_theme")
})

# ==============================================================================
# phs_theme_env caching tests
# ==============================================================================

test_that("phs_theme_env exists as an environment", {
  expect_true(is.environment(phsshiny:::phs_theme_env))
})

test_that("phs_theme_env starts empty", {
  # Clear any cached data from previous tests
  rm(
    list = ls(envir = phsshiny:::phs_theme_env),
    envir = phsshiny:::phs_theme_env
  )

  expect_equal(length(ls(envir = phsshiny:::phs_theme_env)), 0)
})

# ==============================================================================
# expand_scss_imports() tests
# ==============================================================================

test_that("expand_scss_imports() expands component imports", {
  # Test with the actual phs-components.scss file
  components_file <- system.file("sass", "phs-components.scss", package = "phsshiny")
  skip_if(components_file == "", "phs-components.scss not found")

  expanded <- phsshiny:::expand_scss_imports(components_file)

  # Should have expanded content (more lines than the original)
  original_lines <- readLines(components_file, warn = FALSE)
  expect_gt(length(expanded), length(original_lines))

  # Should not contain @import statements for components
  import_lines <- grep("@import\\s+['\"]components/", expanded, value = TRUE)
  expect_equal(length(import_lines), 0)

  # Should contain import markers
  expect_true(any(grepl("// Imported from:", expanded)))
  expect_true(any(grepl("// End import:", expanded)))
})

test_that("expand_scss_imports() handles non-existent files", {
  result <- phsshiny:::expand_scss_imports("/path/that/does/not/exist.scss")
  expect_equal(length(result), 0)
})

test_that("expand_scss_imports() preserves non-import lines", {
  # Create a temporary SCSS file
  temp_file <- tempfile(fileext = ".scss")
  on.exit(unlink(temp_file), add = TRUE)

  writeLines(c(
    "// This is a comment",
    ".my-class {",
    "  color: red;",
    "}"
  ), temp_file)

  expanded <- phsshiny:::expand_scss_imports(temp_file)

  expect_true(any(grepl("// This is a comment", expanded)))
  expect_true(any(grepl(".my-class", expanded)))
  expect_true(any(grepl("color: red;", expanded)))
})

test_that("expand_scss_imports() recursively expands nested imports", {
  # Create temporary SCSS files with nested imports
  temp_dir <- tempdir()
  main_file <- file.path(temp_dir, "main.scss")
  partial_file <- file.path(temp_dir, "_partial.scss")

  on.exit(
    {
      unlink(main_file)
      unlink(partial_file)
    },
    add = TRUE
  )

  # Create a partial with some content
  writeLines(c(
    ".partial-class {",
    "  background: blue;",
    "}"
  ), partial_file)

  # Create main file that imports the partial
  writeLines(c(
    "// Main file",
    "@import 'partial';",
    ".main-class {",
    "  color: red;",
    "}"
  ), main_file)

  expanded <- phsshiny:::expand_scss_imports(main_file)

  # Should contain content from both files
  expect_true(any(grepl("// Main file", expanded)))
  expect_true(any(grepl(".main-class", expanded)))
  expect_true(any(grepl(".partial-class", expanded)))
  expect_true(any(grepl("// Imported from: partial", expanded)))
})
