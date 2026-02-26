
<!-- README.md is generated from README.Rmd. Please edit that file -->

# `{phsshiny}`

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

## Overview

A comprehensive development toolkit to simplify and standardise Shiny
application development and delivery for Public Health Scotland (PHS).

**`{phsshiny}`** works from the foundations of Shiny, providing a
complete framework for building information products that align to PHS
design and governance standards. This is done using themed reusable
components up to full app templates, with fully compliant feature
implementation, optimised performance, and more.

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

## Installation

During the early development phase, you will need access to the repo which will require authentication with GitHub as part of the installation process. The recommended approach for this is to use SSH authentication with more info on this in the [PHS Git Guide - authentication for remotes](https://public-health-scotland.github.io/git-guide/rstudio-setup.html#authentication-for-remotes) chapter. 

With authentication available, you can install the package. This will need to be from a specific branch, the active branch at the moment is `epic/prototype`, and this is done like so:

```r
remotes::install_git(url = "git@github.com:public-health-scotland/phsshiny", ref = "epic/prototype")
```
When the repo is made public, the requirement for authentication will be removed, which will allow the usual installation process(es) from GitHub.

You can install the latest released version of `{phsshiny}` like so:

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

Load `{phsshiny}` like so:

``` r
library(phsshiny)
```

Review help files for functions with `?<function_name>` in an R console.

## Licence

This package is available under the [MIT Licence](LICENSE). This covers
both the codebase and any sample code in the documentation.

© Public Health Scotland, 2026. The documentation in this package is
licensed under the [Open Government Licence
3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3),
except where otherwise stated.
