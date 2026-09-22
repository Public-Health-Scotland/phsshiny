# Get started with phsshiny

## Overview

The idea for phsshiny is to serve as a development toolkit that
simplifies building standardised Shiny applications within Public Health
Scotland. This is done by describing your content (the charts and
narrative), rather than writing Shiny UI and server code. Providing
content, phsshiny assembles a complete, branded, accessible application.

This approach is “declarative”. You say what to show, and everything
else is determined by the package. This means that every app meets the
same design, accessibility, and governance standards without having to
directly implement them each time. This also means that we can be
consistent within and across applications, include complex
functionality, boost performance, and maintain detailed quality
assurance because the efforts are agreed and applied once and then made
available for everyone to benefit.

The development toolkit is currently in early development and classed as
“experimental”. There is lots of work still to do, including working
with areas across the business to ensure requirements and ongoing
responsibilities. With this in mind, much of the package may change, and
the active testing needs to be completed before the package can be used
for products that will be shared with external users.

## Installation

Until version 0.1.0 is tagged, `main` is the in-development branch, and
the package installs from there. The repository is private, so
authenticate with GitHub first, as the
[README](https://github.com/public-health-scotland/phsshiny#installation)
describes.

``` r
remotes::install_git(url = "git@github.com:public-health-scotland/phsshiny")
```

## Structure

A phsshiny app starts with an app-type (see
[`vignette("app-types")`](https://code.publichealthscotland.scot/phsshiny/articles/app-types.md)),
such as
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md).
This includes a number of fields that are required, like a title, which
will populate areas in the app and start to build up the metadata that
is required. The app is then given some structure with pages and
sections which take components for content (see
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md)).
These components include
[`phs_chart()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_chart.md)
that takes standard visualisation code - keeping the app’s content
entirely under your control. It is also possible to define
interactivity, such as using filters for controlling the content in some
way (see
[`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)).

The content provided is then built into a fully functional app, with
some standard features and various aspects of compliance covered
automatically. Additional features and automations for app development,
but also deployment, will be added over time.

## Where the data comes from

A component can be handed a data frame directly, and the first
publication below does exactly that. Once the same data feeds several
components, or arrives as a file a pipeline publishes, name it once with
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
and hand that to each component instead.

``` r
activity <- phs_data("Activity", "data/activity.rds")

phs_table(activity)
phs_kpi(activity, column = "Count", calc = "sum", title = "Total count")
```

[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
is a **declaration** (a small record naming a dataset and saying where
its rows come from), not the data itself. The file is read once however
many components hold it, and not until a page that shows it is opened.
Where the pipeline has published a data contract (a written description
of the columns the data should have) beside the file, as
`data/activity.contract.yml`, it is found automatically, and the rows
are checked against it when they are read.

Before deploying,
[`phs_check_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_check_app.md)
reports what the application declares and which datasets carry a
contract, and can read each dataset to compare it against its contract,
all without starting the application.
[`vignette("data-contracts")`](https://code.publichealthscotland.scot/phsshiny/articles/data-contracts.md)
covers both halves, writing a contract in the pipeline and checking an
application against it.

## Your first publication in 5 minutes

Create an R file, let’s call it `app.R` and add the following content:

``` r
library(phsshiny)

# Your data
my_data <- data.frame(
  Area = c("NHS Orkney", "NHS Shetland", "NHS Western Isles"),
  Count = c(1200, 1800, 950),
  Rate = c(45.2, 52.1, 38.7)
)

# Build the app
app <- phs_publication(
  title = "My first publication",

  home_page = phs_home_page(
    phs_section("Key findings", layout = "columns",
      phs_kpi(title = "Total count", value = sum(my_data$Count)),
      phs_kpi(title = "Areas", value = nrow(my_data))
    ),
    phs_section("Overview",
      phs_text("Welcome to my first PHS publication.")
    )
  ),

  pages = list(
    phs_page("Data",
      phs_section("Full data",
        phs_table(my_data, caption = "Activity by area")
      )
    )
  ),

  metadata = list(
    description = "My first publication.",
    contact = list(email = "phs.team@phs.scot")
  )
)

shiny::runApp(app)
```

Running that with `shiny::runApp("app.R")` will show a complete
PHS-branded app. The KPI cards and data page are there as the described
content, but also includes the styling, and sorting, searching, and
download functionality across all the components. There is also a navbar
and logo, an automatic “About” menu, footer, and a theme toggle. This is
all generated automatically through the package from the code above, so
no Shiny UI or server code.

## What just happened

[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md)
is a function that creates an app to the agreed specification from all
the details and content provided.

``` mermaid
flowchart LR
  D["content descriptors<br/>phs_home_page() / phs_section() / phs_kpi()"] --> T["phs_publication()"]
  T --> B["build_app_core()"]
  B --> A["rendered Shiny app"]
```

1.  Validates content, highlighting issues while building rather than a
    broken UI element that needs to be discovered.
2.  Materialises each component into Shiny UI and server code.
3.  Generates about pages from the metadata and adds the compliance
    pages you enabled.
4.  Assembles all the above into a themed
    [`bslib::page_navbar()`](https://rstudio.github.io/bslib/reference/page_navbar.html)
    with the server functions and framework for wider compliance.

This process is usually repeated for every application developed,
creating a significant burden to capture every necessary element. This
is where accessibility and styling issues can vary or be missed. This
package and the wider toolkit are designed as the core point where the
approach is agreed, implemented, and maintained. Using the package will
avoid the decisions and implementation details being duplicated, and
where updates are required, can be rolled out through the package and
minimise efforts for all app producers to benefit.

## Where to go next

| You want to                                                                       | Read                                                                                                                                   |
|-----------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------|
| Build a publication step by step                                                  | [`vignette("tutorial-build-a-publication")`](https://code.publichealthscotland.scot/phsshiny/articles/tutorial-build-a-publication.md) |
| See every component in one place                                                  | [`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md)                   |
| Structure pages, dashboards, and routing                                          | [`vignette("navigation-and-routing")`](https://code.publichealthscotland.scot/phsshiny/articles/navigation-and-routing.md)             |
| Add filters, switches, and interactivity                                          | [`vignette("filters-and-interactivity")`](https://code.publichealthscotland.scot/phsshiny/articles/filters-and-interactivity.md)       |
| Declare data once, check it against a contract, and check an app before deploying | [`vignette("data-contracts")`](https://code.publichealthscotland.scot/phsshiny/articles/data-contracts.md)                             |
| Understand metadata, about, and compliance pages                                  | [`vignette("metadata-and-compliance")`](https://code.publichealthscotland.scot/phsshiny/articles/metadata-and-compliance.md)           |
| Document data refreshes and app releases                                          | [`vignette("publication-state")`](https://code.publichealthscotland.scot/phsshiny/articles/publication-state.md)                       |
| Customise theme, colours, and fonts                                               | [`vignette("customisation")`](https://code.publichealthscotland.scot/phsshiny/articles/customisation.md)                               |
| Change a default setting                                                          | [`vignette("configuration")`](https://code.publichealthscotland.scot/phsshiny/articles/configuration.md)                               |

The package is designed to be open and encourages contributions. If
you’re interested in developing or extending the package itself, there
is specific documentation available, with the
[`vignette("architecture")`](https://code.publichealthscotland.scot/phsshiny/articles/architecture.md)
being the best place to start.
