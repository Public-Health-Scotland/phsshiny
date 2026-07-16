# `{phsshiny}`

Documentation site: <https://public-health-scotland.github.io/phsshiny/>

## Overview

A comprehensive development toolkit to simplify and standardise Shiny
application development and delivery for Public Health Scotland (PHS).

**[phsshiny](https://github.com/public-health-scotland/phsshiny)** works
from the foundations of Shiny, providing a complete framework for
building information products that align to PHS design and governance
standards. This is done using themed reusable components up to full app
templates, with fully compliant feature implementation, optimised
performance, and more.

*The package is in early-development and features may change quickly,
causing previous use-cases to break.* The intention is for the package
to cover:

- **Accessibility** at the core of all user features, building in WCAG
  2.1 AA compliant components, aiming for AAA where possible
- **Branding** integrated with consistent colours, typography, and
  overall visual identity
- **Compliance** covering governance and regulatory requirements, such
  as accessibility statements and metadata
- **Standardisation** of application components, layouts, and usability
  to maximise usability and trust in PHS outputs, but minimise
  development overheads and maintenance

![](reference/figures/README-hero.png)

## What you can build

- **App templates** with
  [`phs_publication()`](https://public-health-scotland.github.io/phsshiny/reference/phs_publication.md),
  [`phs_data_explorer()`](https://public-health-scotland.github.io/phsshiny/reference/phs_data_explorer.md),
  and the official-statistics subtypes.
- **Pages and dashboards** with
  [`phs_page()`](https://public-health-scotland.github.io/phsshiny/reference/phs_page.md),
  [`phs_topic()`](https://public-health-scotland.github.io/phsshiny/reference/phs_topic.md),
  and
  [`phs_dashboard()`](https://public-health-scotland.github.io/phsshiny/reference/phs_dashboard.md),
  plus bookmarkable routing and an optional table of contents.
- **Content** through
  [`phs_kpi()`](https://public-health-scotland.github.io/phsshiny/reference/phs_kpi.md),
  [`phs_chart()`](https://public-health-scotland.github.io/phsshiny/reference/phs_chart.md),
  [`phs_table()`](https://public-health-scotland.github.io/phsshiny/reference/phs_table.md),
  and
  [`phs_text()`](https://public-health-scotland.github.io/phsshiny/reference/phs_text.md).
- **Filters and interactivity** through
  [`phs_control_panel()`](https://public-health-scotland.github.io/phsshiny/reference/phs_control_panel.md)
  and the `phs_filter_*()` family, binding to data components with no
  server code.
- **Forms** with
  [`phs_form()`](https://public-health-scotland.github.io/phsshiny/reference/phs_form.md)
  and composable validation rules.
- **Theming, configuration, metadata, and compliance** handled by the
  framework.

## Installation

During the early development phase, you will need access to the repo
which will require authentication with GitHub as part of the
installation process. The recommended approach for this is to use SSH
authentication with more info on this in the [PHS Git Guide -
authentication for
remotes](https://public-health-scotland.github.io/git-guide/rstudio-setup.html#authentication-for-remotes)
chapter.

With authentication available, you can install the package. This will
need to be from a specific branch, the active branch at the moment is
`epic/prototype`, and this is done like so:

``` r
remotes::install_git(url = "git@github.com:public-health-scotland/phsshiny", ref = "epic/prototype")
```

When the repo is made public, the requirement for authentication will be
removed, which will allow the usual installation process(es) from
GitHub.

You can install the latest released version of
[phsshiny](https://github.com/public-health-scotland/phsshiny) like so:

``` r
# Install from GitHub
remotes::install_github("Public-Health-Scotland/phsshiny")
```

Where network security settings require, it is possible to download a
zip of the repository and install like so:

``` r
# Install from local zip
remotes::install_local("<FILEPATH OF ZIPPED FILE>/phsshiny-main.zip",
  upgrade = "never"
)
```

## Usage

Load [phsshiny](https://github.com/public-health-scotland/phsshiny) like
so:

``` r
library(phsshiny)
```

A minimal publication needs only a title and a home page:

``` r
phs_publication(
  title = "[Topic] incidence in Scotland",
  home_page = phs_home_page(
    phs_section("Key findings", layout = "columns",
      phs_kpi("New cases", 35000, trend = "+2.1%"),
      phs_kpi("Mortality", 15000, trend = "-0.5%", theme = "success")
    ),
    phs_section("Overview",
      phs_text("[Topic] incidence has risen.")
    )
  )
)
```

Review help files for functions with `?<function_name>` in an R console.

## Learn more

- [Getting
  started](https://public-health-scotland.github.io/phsshiny/articles/getting-started.html)
- [App
  types](https://public-health-scotland.github.io/phsshiny/articles/app-types.html)
- [Architecture](https://public-health-scotland.github.io/phsshiny/articles/architecture.html)
- [Full function
  reference](https://public-health-scotland.github.io/phsshiny/reference/)

## Licence

This package is available under the [MIT
Licence](https://public-health-scotland.github.io/phsshiny/LICENSE).
This covers both the codebase and any sample code in the documentation.

© Public Health Scotland, 2026. The documentation in this package is
licensed under the [Open Government Licence
3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3),
except where otherwise stated.
