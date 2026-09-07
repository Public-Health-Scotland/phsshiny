# Documentation lock for form validation rules.
#
# The supported rules are defined once, in rule_specs(). Three other places
# have to agree with it: the reference table users read, the server-side
# checker, and the browser-side checker. Nothing stops those drifting apart
# except these tests, so a rule cannot be added in one place and quietly
# missing from another. A user should never have to guess what is supported.

js_dir <- system.file("www", "js", package = "phsshiny")
if (!nzchar(js_dir)) js_dir <- "../../inst/www/js"

rules_source <- function() {
  candidates <- c("../../R/phs_form_rules.R", "R/phs_form_rules.R")
  hit <- candidates[file.exists(candidates)]
  if (length(hit) == 0) {
    return(NULL)
  }
  readLines(hit[[1]], warn = FALSE)
}

# Rule names from the \tabular reference table in the roxygen block, along with
# whether each is documented as checked in the browser. The header row starts
# with \strong rather than \code, so it is skipped by the same pattern.
documented_rules <- function(lines) {
  rows <- grep("^#'\\s+\\\\code\\{[a-z_]+\\}\\s*\\\\tab", lines, value = TRUE)
  parsed <- lapply(rows, function(row) {
    cells <- trimws(strsplit(row, "\\\\tab")[[1]])
    list(
      name = sub("^#'\\s*\\\\code\\{([a-z_]+)\\}.*$", "\\1", cells[[1]]),
      client = grepl("^yes", cells[[3]])
    )
  })
  list(
    names  = vapply(parsed, function(p) p$name, character(1)),
    client = vapply(parsed, function(p) p$client, logical(1))
  )
}

# Rule names handled by the server-side switch in validate_single_field().
server_checked_rules <- function(lines) {
  start <- grep("^validate_single_field <- function", lines)
  if (length(start) == 0) {
    return(character())
  }
  body <- lines[seq(start[[1]], length(lines))]
  arms <- grep('^      "[a-z_]+" = ', body, value = TRUE)
  gsub('^      "([a-z_]+)" = .*$', "\\1", arms)
}

# Rule names handled by the browser-side switch in phs-form-validation.js.
client_checked_rules <- function() {
  path <- file.path(js_dir, "phs-form-validation.js")
  if (!file.exists(path)) {
    return(NULL)
  }
  lines <- readLines(path, warn = FALSE)
  cases <- grep('^\\s*case "[a-z_]+":', lines, value = TRUE)
  gsub('^\\s*case "([a-z_]+)":.*$', "\\1", cases)
}


test_that("every supported rule is in the reference table", {
  lines <- rules_source()
  skip_if(is.null(lines), "R source not available in this install")

  documented <- documented_rules(lines)
  expect_setequal(documented$names, names(rule_specs()))
})

test_that("the reference table agrees on which rules the browser checks", {
  lines <- rules_source()
  skip_if(is.null(lines), "R source not available in this install")

  documented <- documented_rules(lines)
  documented_client <- sort(documented$names[documented$client])
  expect_equal(documented_client, sort(client_rule_types()))
})

test_that("every supported rule is checked on the server", {
  lines <- rules_source()
  skip_if(is.null(lines), "R source not available in this install")

  expect_setequal(server_checked_rules(lines), names(rule_specs()))
})

test_that("the browser checks exactly the rules marked client-checkable", {
  in_js <- client_checked_rules()
  skip_if(is.null(in_js), "JS not available in this install")

  expect_setequal(in_js, client_rule_types())
})

test_that("a server-only rule is absent from the browser checker", {
  in_js <- client_checked_rules()
  skip_if(is.null(in_js), "JS not available in this install")

  server_only <- setdiff(names(rule_specs()), client_rule_types())
  expect_true(length(server_only) > 0)
  expect_false(any(server_only %in% in_js))
})

test_that("every supported rule builds and carries its default message", {
  # A rule that needs a value gets a representative one, so this also proves
  # each spec's check and message functions run without error.
  sample_values <- list(
    required   = TRUE,
    min_length = 3,
    max_length = 100,
    pattern    = "^[A-Z]",
    email      = TRUE,
    url        = TRUE,
    min_value  = 0,
    max_value  = 100,
    custom     = function(value, all_values) NULL
  )
  for (rule_name in names(rule_specs())) {
    entry <- sample_values[[rule_name]]
    expect_false(
      is.null(entry),
      info = paste("No sample value for documented rule", rule_name)
    )
    built <- build_rules(stats::setNames(list(entry), rule_name))
    expect_length(built, 1)
    expect_equal(built[[1]]$type, rule_name)
    if (!identical(rule_name, "custom")) {
      expect_type(built[[1]]$message, "character")
    }
  }
})
