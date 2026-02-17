# Publication Example
#
# A minimal PHS publication app demonstrating the phsshiny toolkit.
# Run with: shiny::runApp(system.file("examples/publication-example", package = "phsshiny"))

library(phsshiny)
library(ggplot2)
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
  banner = phs_banner(type = "development", dismissible = FALSE),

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

    phs_topic("Hospital Activity", icon = "hospital",
      phs_page(
        "Admissions",
        phs_section(
          "Admissions Over Time",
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
      phs_page(
        "Outpatients",
        phs_section(
          "Outpatient activity",
          phs_chart(
            render_func = function() {
              plot(
                trend_data$Year, trend_data$Admissions,
                type = "b", pch = 19, col = "#3F3685",
                xlab = "Year", ylab = "Admissions",
                main = "Total Admissions by Year",
                las = 1
              )
              grid(col = "#E0E0E0")
            },
            title = "Figure 1: Total Admissions",
            alt_text = "Line chart showing hospital admissions from 2018 to 2024"
          )
        ),
        phs_section(
          "Commentary",
          phs_text(paste(
            "Nearly 1 million Scottish residents (one in six of the population) visited an outpatient department in 2024/25 as a new outpatient. Of these, nearly a quarter of patients had more than one new outpatient attendance.",
            "There were just over 4 million total outpatient attendances (around 1.3 million new and 2.8 million returns) in 2024/25 – a 0.2% decrease on the previous year (2023/24) and a 5.3% decrease compared to five years ago (2019/20).",
            "During the same period, 8.2% (363,545) of all outpatient appointments were not kept without prior notification by the patient (‘Did Not Attends’)."
          ))
        )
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
    data_sources = c("SMR00", "SMR01"),
    app_github_url = "https://github.com/public-health-scotland"
  )
)

shiny::runApp(app)
