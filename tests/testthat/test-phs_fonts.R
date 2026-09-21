# An application should start on a server with no route to the internet,
# this is a common case in regulated envrionments, include the health service.
# The package therefore carries the faces it uses and doesn't request from
# a font service while a page is being built.

test_that("the package carries a woff2 file for every weight it declares", {
  dir <- system.file("www", "fonts", package = "phsshiny")
  if (!nzchar(dir)) dir <- "../../inst/www/fonts"
  files <- list.files(dir, pattern = "\\.woff2$")
  expect_gt(length(files), 0L)
  for (f in file.path(dir, files)) {
    con <- file(f, "rb")
    on.exit(close(con), add = TRUE)
    expect_identical(rawToChar(readBin(con, "raw", 4L)), "wOF2", label = basename(f))
    close(con)
    on.exit()
  }
})

test_that("the font licence travels with the files", {
  dir <- system.file("www", "fonts", package = "phsshiny")
  if (!nzchar(dir)) dir <- "../../inst/www/fonts"
  expect_true(file.exists(file.path(dir, "OFL.txt")))
})

test_that("a theme used on its own still delivers the packaged face", {
  # phs_theme() is exported and usable outside phs_app(), so a page built
  # straight from it has to get the faces too. The theme therefore carries
  # the stylesheet rather than leaving it to whatever assembles the page.
  ui <- shiny::fluidPage(theme = phs_theme(), shiny::h1("Heading"))
  deps <- htmltools::resolveDependencies(htmltools::findDependencies(ui))
  markup <- paste(
    vapply(
      deps,
      function(d) paste(c(d$head, d$stylesheet), collapse = " "),
      character(1)
    ),
    collapse = " "
  )
  # The stylesheet that declares the faces has to be one the package
  # serves, so nothing is requested from another host while a page loads.
  expect_match(markup, "phsshiny/fonts/phs-fonts.css", fixed = TRUE)
})

test_that("building the theme asks nothing of a font service", {
  # The failure this protects against is an application that cannot start
  # at all when a font host is unreachable, which is worse than one that
  # starts with a different typeface.
  theme_src_path <- "../../R/utils_theme.R"
  skip_if_not(file.exists(theme_src_path), "R/utils_theme.R not found at expected path")
  theme_src <- readLines(theme_src_path, warn = FALSE)
  expect_false(any(grepl("font_google", theme_src, fixed = TRUE)))
})

test_that("the font stack names a fallback after the packaged face", {
  stack <- as.character(sass::as_sass(phs_font_collection("Source Sans 3")))
  expect_match(stack, "Source Sans 3", fixed = TRUE)
  # A reader whose browser refuses the packaged file still gets a
  # readable page rather than whatever the browser picks by default.
  expect_gt(length(strsplit(stack, ",")[[1]]), 1L)
})

test_that("every face the stylesheet declares is a file the package carries", {
  # A stylesheet naming a file that is not there would leave the page
  # silently falling back, which is the failure this task removes.
  dir <- system.file("www", "fonts", package = "phsshiny")
  if (!nzchar(dir)) dir <- "../../inst/www/fonts"
  css <- paste(readLines(file.path(dir, "phs-fonts.css"), warn = FALSE), collapse = "\n")
  declared <- regmatches(css, gregexpr('url\\("([^"]+)"\\)', css))[[1]]
  declared <- sub('^url\\("', "", sub('"\\)$', "", declared))
  expect_gt(length(declared), 0L)
  for (f in declared) {
    expect_true(file.exists(file.path(dir, f)), label = f)
  }
  # Nothing in the stylesheet may point at another host.
  expect_false(grepl("https?://", css))
})
