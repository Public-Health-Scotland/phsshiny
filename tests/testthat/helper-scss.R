# Stylesheet helpers shared by every test that asserts a value in the
# package's SCSS. testthat loads a file named helper-*.R before the tests
# themselves, so these are available everywhere without being imported.

# Where the package's stylesheets are. Called with no arguments it gives the
# directory, and with path parts it gives a file inside it, so a test that
# reads a whole stylesheet and a test that builds a path both use this one.
# system.file() resolves to the source tree under devtools::test(), and
# returns nothing at all when the package is not installed, so the repository
# copy is the fallback.
scss_path <- function(...) {
  path <- system.file("sass", ..., package = "phsshiny")
  if (!nzchar(path)) path <- file.path("../../inst/sass", ...)
  normalizePath(path, winslash = "/", mustWork = FALSE)
}

# Every stylesheet the package compiles, components first and then the
# top-level bundles, for a test that has to hold them all to account.
read_scss_files <- function() {
  files <- list.files(file.path(scss_path(), "components"),
    pattern = "\\.scss$", full.names = TRUE
  )
  c(
    files,
    list.files(scss_path(), pattern = "^phs-.*\\.scss$", full.names = TRUE)
  )
}

# The rules in a stylesheet as selector and body pairs, read the way a
# browser reads them rather than line by line. Comments are dropped and
# every run of whitespace becomes one space, so a selector the formatter
# has wrapped across several lines matches exactly as it would written
# on one. Only rules at the top level are returned, which is where every
# rule these tests ask about sits.
audit_rules <- function(lines) {
  lines <- sub("(^|\\s)//.*$", "", lines)
  text <- gsub("\\s+", " ", paste(lines, collapse = " "))
  text <- gsub("/\\*.*?\\*/", "", text, perl = TRUE)
  chars <- strsplit(text, "", fixed = TRUE)[[1]]
  rules <- list()
  depth <- 0L
  start <- 1L
  opened <- NA_integer_
  selector <- ""
  for (i in seq_along(chars)) {
    ch <- chars[[i]]
    if (ch == "{") {
      if (depth == 0L) {
        selector <- trimws(paste(chars[start:(i - 1L)], collapse = ""))
        opened <- i
      }
      depth <- depth + 1L
    } else if (ch == "}") {
      depth <- depth - 1L
      if (depth == 0L) {
        body <- if (i - 1L > opened) paste(chars[(opened + 1L):(i - 1L)], collapse = "") else ""
        rules[[length(rules) + 1L]] <- list(selector = selector, body = body)
        start <- i + 1L
      }
    } else if (ch == ";" && depth == 0L) {
      # A top-level statement such as a variable or an import.
      start <- i + 1L
    }
  }
  rules
}

# The rules in one named stylesheet, so a test names the file it cares
# about rather than building a path to it.
scss_rules <- function(...) {
  audit_rules(readLines(file.path(scss_path(), ...), warn = FALSE))
}

# The body of one named rule. A selector the stylesheet does not carry
# gives NA rather than an empty string, so a test that names a selector
# wrongly is loud about it instead of quietly asserting against nothing.
rule_body <- function(rules, selector) {
  found <- vapply(rules, function(rule) identical(rule$selector, selector), logical(1))
  if (!any(found)) {
    return(NA_character_)
  }
  rules[[which(found)[[1]]]]$body
}
