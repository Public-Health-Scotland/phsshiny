test_that("a component panel keys its switches by component", {
  panel <- phs_control_panel(phs_switch("view", "View", c("Rate", "Count")))
  result <- materialise(panel, ns = shiny::NS("p-chart1"), context = list(
    page_id = "p", scope = "component", component_id = "comp_chart1"
  ))
  shiny::testServer(result$server, {
    session$setInputs(view = "Count")
    expect_true(is.function(session$userData[["comp_chart1_switch_view"]]))
    expect_null(session$userData[["p_switch_view"]])
  })
})

test_that("phs_get_switch_value reads the current component first", {
  session <- shiny::MockShinySession$new()
  session$userData[["comp_a_switch_view"]] <- function() "Count"
  session$userData[["p_switch_view"]] <- function() "Rate"
  session$userData[["phs_page_id"]] <- "p"

  session$userData[["phs_component_id"]] <- "comp_a"
  expect_identical(phs_get_switch_value("view", session = session), "Count")

  session$userData[["phs_component_id"]] <- NULL
  expect_identical(phs_get_switch_value("view", session = session), "Rate")
})
