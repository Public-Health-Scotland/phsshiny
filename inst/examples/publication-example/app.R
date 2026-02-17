# Publication Example
#
# A minimal PHS publication app demonstrating the phsshiny toolkit.
# Run with: shiny::runApp(system.file("examples/publication-example", package = "phsshiny"))

library(phsshiny)
library(ggplot2)
library(phsstyles)
library(ggpattern)

# -- Sample data ---------------------------------------------------------------

trend_data <- data.frame(
  Year = 2018:2024,
  Admissions = c(12000, 12500, 11800, 10200, 11500, 12800, 13100),
  `Bed Days` = c(95000, 98000, 92000, 78000, 88000, 96000, 99000),
  check.names = FALSE
)

ward_data <- data.frame(
  Ward = c("Cardiology", "Oncology", "Orthopaedics", "General Medicine"),
  Admissions = c(3200, 2800, 4100, 3000),
  `Average Stay (days)` = c(4.2, 6.8, 5.1, 3.5),
  `Bed Occupancy (%)` = c(87, 92, 78, 85),
  check.names = FALSE
)


# -- Build the app -------------------------------------------------------------

app <- phs_publication(
  title = "Hospital Activity in Scotland",
  subtitle = "Annual publication, 2024",

  home_page = phs_home_page(
    phs_section("Key Findings", layout = "columns", columns = 4,
      phs_kpi("Total Admissions", "13,100",
        trend = "+2.3%", trend_direction = "up",
        icon = "activity", theme = "primary"
      ),
      phs_kpi("Bed Days", "99,000",
        trend = "+3.1%", trend_direction = "up",
        icon = "hospital", theme = "info"
      ),
      phs_kpi("Average Stay", "4.9 days",
        trend = "-0.2 days", trend_direction = "down",
        icon = "clock", theme = "success"
      ),
      phs_kpi("Occupancy Rate", "86%",
        trend = "+1%", trend_direction = "up",
        icon = "bar-chart", theme = "warning"
      )
    ),
    phs_section("Overview",
      phs_text(paste(
        "Hospital activity in Scotland has continued to recover following",
        "the disruption caused by the COVID-19 pandemic. Total admissions in",
        "2024 reached 13,100, exceeding pre-pandemic levels for the first time.",
        "\n\n",
        "Bed days have also increased, reflecting both higher admission volumes",
        "and ongoing pressures on discharge planning. Average length of stay",
        "has decreased slightly, suggesting improved patient flow."
      ))
    )
  ),

  pages = list(

    # Page 1: Trends
    phs_page("Trends", icon = "graph-up",
      phs_section("Admissions Over Time",
        phs_chart(
          function () {
            ggplot(trend_data, aes(x = Year, y = Admissions)) +
              geom_area_pattern(
                data = trend_data,
                pattern = "gradient",
                fill = "#00000000",
                pattern_fill  = "#00000000",
                pattern_fill2 = phsstyles::phs_colors("phs-purple")
              ) +
              ylim(0, max(trend_data$Admissions) + 2000) +
              theme_minimal(base_size = 16)
          },
          title = "Hospital admissions",
          subtitle = "Number of admissions to hospital by year",
          data = trend_data,
          show_data_tab = TRUE,
          download = TRUE,
          metadata = list(
            source = "Scottish Morbidity Records (SMR)",
            data_period = "2018 - 2024"
          )
        )
      ),
      phs_section("Commentary",
        phs_text(paste(
          "Admissions dipped sharply in 2020 due to the COVID-19 pandemic,",
          "reaching a low of 10,200. Recovery has been steady since 2021,",
          "with 2024 marking a return to above pre-pandemic levels."
        ))
      )
    ),

    # Page 2: Data Tables
    phs_page("Data", icon = "table",
      phs_section("Trend Data",
        phs_table(
          trend_data,
          caption = "Table 1: Hospital admissions and bed days, 2018-2024",
          metadata = list(
            source = "SMR01",
            coverage = "Scotland",
            date_range = "2018-2024"
          )
        )
      ),
      phs_section("Ward Data",
        phs_table(
          ward_data,
          caption = "Table 2: Activity by ward type, 2024",
          metadata = list(
            source = "SMR01",
            coverage = "Scotland",
            date_range = "2024"
          ),
          page_length = 25
        )
      )
    )
  ),

  metadata = list(
    description = paste(
      "This publication provides annual statistics on hospital activity",
      "in Scotland, including admissions, bed days, and length of stay."
    ),
    contact = list(
      name = "Hospital Activity Team",
      email = "phs.hospitalactivity@phs.scot"
    ),
    publication_date = "2024-06-15",
    publication_type = "Statistical Release",
    next_update = "2025-06-15",
    data_sources = c("SMR01", "SMR04")
  )
)

shiny::runApp(app)
