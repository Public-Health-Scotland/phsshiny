# The registry of declared datasets.
#
# Every declaration a page tree holds is collected once when the
# application is built, so a dataset named in two places is one entry and
# an origin that cannot be reached stops the start rather than the first
# render.

frame <- data.frame(hb = c("A", "B"), n = 1:2)

# A leaf descriptor that records the app_data it was materialised with.
capture_app_data <- function(store) {
  structure(
    list(store = store),
    class = c("phs_data_probe", "phs_content")
  )
}

materialise.phs_data_probe <- function(x, ns = shiny::NS(NULL),
                                       context = list(), ...) {
  x$store$seen <- context$app_data
  phsshiny:::materialised(htmltools::tags$div(), NULL)
}

test_that("collect_data_declarations() finds every declaration a page tree holds, once each", {
  adm <- phs_data("Admissions", frame)
  ref <- phs_data("Boards", frame, role = "reference")
  pages <- list(
    phs_page("One", phs_section(
      "S",
      phs_table(adm),
      phs_kpi(adm, column = "n", calc = "sum", title = "N")
    )),
    phs_topic("T", phs_page("Two", phs_section(
      "S",
      phs_chart(ref, function(d) plot(d$n), alt_text = "x")
    ))),
    phs_page("Three", phs_section(
      "S",
      phs_custom(ui = htmltools::div(), data = ref)
    ))
  )

  reg <- phsshiny:::collect_data_declarations(pages)

  expect_equal(names(reg), c("admissions", "boards"))
  expect_identical(reg$admissions, adm)
})

test_that("plain frames and functions are not declarations and are skipped", {
  pages <- list(
    phs_page("One", phs_section("S", phs_table(frame))),
    phs_page("Two", phs_section("S", phs_table(function() frame)))
  )

  expect_length(phsshiny:::collect_data_declarations(pages), 0L)
})

test_that("two different declarations sharing an id is an error naming the id", {
  a <- phs_data("Adm", frame, id = "adm")
  b <- phs_data("Adm again", frame, id = "adm")

  expect_error(phsshiny:::validate_data_layer_ids(list(a, b)), "'adm'")
  expect_silent(phsshiny:::validate_data_layer_ids(list(a, a)))
})

test_that("an app carrying declarations exposes them to every page as app_data", {
  store <- new.env(parent = emptyenv())
  registerS3method("materialise", "phs_data_probe", materialise.phs_data_probe,
    envir = asNamespace("phsshiny")
  )
  adm <- phs_data("Admissions", frame)

  app <- phs_app(
    title = "T",
    home_page = phs_home_page(phs_text("hi")),
    pages = list(
      phs_page("One", phs_section("S", phs_table(adm), capture_app_data(store)))
    )
  )

  expect_s3_class(app, "shiny.appobj")
  expect_equal(names(store$seen), "admissions")
  expect_identical(store$seen$admissions, adm)
})

test_that("a missing file origin stops the build with the declaration named", {
  gone <- phs_data("Gone", "/no/such/adm.rds")

  expect_error(
    phs_app(
      title = "T",
      home_page = phs_home_page(phs_text("hi")),
      pages = list(phs_page("One", phs_section("S", phs_table(gone))))
    ),
    "Gone"
  )
})

test_that("an app declaring nothing builds unchanged", {
  app <- phs_app(
    title = "T",
    home_page = phs_home_page(phs_text("hi")),
    pages = list(phs_page("One", phs_section("S", phs_table(frame))))
  )

  expect_s3_class(app, "shiny.appobj")
})
