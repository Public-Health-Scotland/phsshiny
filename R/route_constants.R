#' Route Constants
#'
#' @description
#' Single source of truth for all navigation IDs and Shiny input names
#' used by the routing system. These are internal package constants
#' referenced by builders, components, and content descriptors.
#'
#' @keywords internal
#' @name route-constants
NULL

# Navbar input ID used by bslib::page_navbar() and bslib::nav_select()
NAV_ID <- "phs-nav"

# Shiny input name for internal link navigation
NAV_GOTO_INPUT <- "phs-nav-goto"

# Page IDs for auto-generated system pages
PAGE_ID_HOME <- "home"
PAGE_ID_ABOUT <- "about"
PAGE_ID_DATA <- "about-data"
PAGE_ID_STATISTICS <- "statistics"
PAGE_ID_METADATA <- "metadata"
PAGE_ID_ACCESSIBILITY <- "accessibility"
PAGE_ID_PRIVACY <- "privacy"
PAGE_ID_COOKIES <- "cookies"
PAGE_ID_TERMS <- "terms"
PAGE_ID_CONTACT <- "contact"

# Shiny input name for route parameters (path params + query string)
ROUTE_PARAMS_INPUT <- "phs-route-params"
