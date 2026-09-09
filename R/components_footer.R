#' Internal PHS Footer
#'
#' @description
#' Creates the standard PHS footer with app version, compliance links,
#' social media icons, OGL license information, and copyright notice.
#' The footer structure matches PHS design standards with three rows:
#' \enumerate{
#'   \item App name/version (left) and compliance links (right)
#'   \item PHS website link (left) and social media icons (right)
#'   \item OGL logo/license (left) and copyright (right)
#' }
#'
#' This is an internal component used by app template builders.
#'
#' @param metadata Named list. Application metadata with optional keys:
#'   \describe{
#'     \item{title}{Character. Application title.}
#'     \item{version}{Character. Application version number.}
#'     \item{contact}{List with \code{name} and/or \code{email}.}
#'   }
#' @param config List or \code{NULL}. Configuration to read compliance
#'   settings from. If \code{NULL}, uses \code{phs_config()}.
#' @param custom_content List or \code{NULL}. Optional custom content to
#'   append or replace default content. Can include:
#'   \describe{
#'     \item{compliance_links}{List of additional compliance links.}
#'     \item{social_media}{Named list of social media URLs to override defaults.}
#'   }
#'
#' @return An \code{htmltools::tags$footer} element.
#'
#' @keywords internal
phs_footer_internal <- function(metadata = list(),
                                config = NULL,
                                custom_content = list()) {
  config <- config %||% phs_config()

  app_title <- metadata$title %||% "Application"
  app_version <- metadata$version %||% NULL
  show_app_version <- phs_config_get(
    "footer.show_app_version",
    default = TRUE,
    config = config
  )

  # ==========================================================================
  # Row 1: App name/version (left) + Compliance links (right)
  # ==========================================================================

  # Left: App name and version badge
  row1_left_items <- list(
    htmltools::tags$span(
      class = "phs-footer-app-title",
      app_title
    )
  )

  if (show_app_version && !is.null(app_version)) {
    # Version badge links to "About this app" page if enabled
    version_badge <- if (isTRUE(phs_config_get(
      "compliance.about_app.enabled",
      config = config
    ))) {
      phs_internal_link(
        app_version,
        PAGE_ID_ABOUT,
        class = "phs-footer-version-badge"
      )
    } else {
      htmltools::tags$span(
        class = "phs-footer-version-badge",
        app_version
      )
    }

    row1_left_items <- c(row1_left_items, list(version_badge))
  }

  row1_left <- htmltools::tags$div(
    class = "phs-footer-row1-left",
    htmltools::tagList(!!!row1_left_items)
  )

  # Right: Compliance links
  compliance_links <- list()

  if (isTRUE(phs_config_get(
    "compliance.accessibility_statement.enabled",
    config = config
  ))) {
    compliance_links <- c(compliance_links, list(
      phs_internal_link(
        "Accessibility",
        PAGE_ID_ACCESSIBILITY,
        class = "phs-footer-compliance-link"
      )
    ))
  }

  if (isTRUE(phs_config_get(
    "compliance.cookies.enabled",
    config = config
  ))) {
    compliance_links <- c(compliance_links, list(
      phs_internal_link(
        "Cookies",
        PAGE_ID_COOKIES,
        class = "phs-footer-compliance-link"
      )
    ))
  }

  if (isTRUE(phs_config_get(
    "compliance.privacy_notice.enabled",
    config = config
  ))) {
    compliance_links <- c(compliance_links, list(
      phs_internal_link(
        "Privacy",
        PAGE_ID_PRIVACY,
        class = "phs-footer-compliance-link"
      )
    ))
  }

  if (isTRUE(phs_config_get(
    "compliance.terms_and_conditions.enabled",
    config = config
  ))) {
    compliance_links <- c(compliance_links, list(
      phs_internal_link(
        "Terms and Conditions",
        PAGE_ID_TERMS,
        class = "phs-footer-compliance-link"
      )
    ))
  }

  if (isTRUE(phs_config_get(
    "compliance.contact.enabled",
    config = config
  ))) {
    compliance_links <- c(compliance_links, list(
      phs_internal_link(
        "Contact",
        PAGE_ID_CONTACT,
        class = "phs-footer-compliance-link"
      )
    ))
  }

  # Add custom compliance links if provided
  if (!is.null(custom_content$compliance_links)) {
    compliance_links <- c(compliance_links, custom_content$compliance_links)
  }

  row1_right <- htmltools::tags$div(
    class = "phs-footer-row1-right",
    htmltools::tagList(!!!compliance_links)
  )

  row1 <- htmltools::tags$div(
    class = "phs-footer-row phs-footer-row1",
    row1_left,
    row1_right
  )

  # ==========================================================================
  # Row 2: PHS website link (left) + Social media icons (right)
  # ==========================================================================

  phs_url <- phs_config_get(
    "footer.publichealthscotland_url",
    default = "https://publichealthscotland.scot",
    config = config
  )

  row2_left <- htmltools::tags$div(
    class = "phs-footer-row2-left",
    htmltools::tags$a(
      href = phs_url,
      target = "_blank",
      rel = "noopener noreferrer",
      class = "phs-footer-phs-link",
      "publichealthscotland.scot"
    )
  )

  # Social media icons
  social_enabled <- phs_config_get(
    "footer.social_media.enabled",
    default = TRUE,
    config = config
  )

  social_icons <- list()

  if (social_enabled) {
    # Get social media URLs from config or custom content
    social_links <- custom_content$social_media %||% list(
      linkedin = phs_config_get(
        "footer.social_media.links.linkedin",
        default = "https://www.linkedin.com/company/public-health-scotland",
        config = config
      ),
      facebook = phs_config_get(
        "footer.social_media.links.facebook",
        default = "https://www.facebook.com/publichealthscotland",
        config = config
      ),
      instagram = phs_config_get(
        "footer.social_media.links.instagram",
        default = "https://www.instagram.com/publichealthscotland",
        config = config
      ),
      youtube = phs_config_get(
        "footer.social_media.links.youtube",
        default = "https://www.youtube.com/@publichealthscotland",
        config = config
      ),
      github = phs_config_get(
        "footer.social_media.links.github",
        default = "https://github.com/Public-Health-Scotland",
        config = config
      )
    )

    # Map of social media platforms to bsicons icon names
    social_icon_map <- list(
      linkedin = "linkedin",
      facebook = "facebook",
      instagram = "instagram",
      youtube = "youtube",
      github = "github"
    )

    # Create icon links for each enabled platform
    for (platform in names(social_links)) {
      url <- social_links[[platform]]
      icon_name <- social_icon_map[[platform]]

      if (!is.null(url) && nzchar(url) && !is.null(icon_name) &&
        !is.null(safe_href(url))) {
        social_icons <- c(social_icons, list(
          htmltools::tags$a(
            href = safe_href(url),
            target = "_blank",
            rel = "noopener noreferrer",
            class = "phs-footer-social-icon",
            `aria-label` = paste(tools::toTitleCase(platform), "link"),
            bsicons::bs_icon(icon_name)
          )
        ))
      }
    }
  }

  row2_right <- htmltools::tags$div(
    class = "phs-footer-row2-right",
    htmltools::tagList(!!!social_icons)
  )

  row2 <- htmltools::tags$div(
    class = "phs-footer-row phs-footer-row2",
    row2_left,
    row2_right
  )

  # ==========================================================================
  # Row 3: OGL logo/license (left) + Copyright (right)
  # ==========================================================================

  ogl_url <- phs_config_get(
    "footer.ogl_license_url",
    default = "https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/",
    config = config
  )

  # OGL logo with theme mode support (light/dark variants)
  ogl_logo <- tryCatch(
    phs_theme_aware_img(
      asset_light = "ogl-logo.svg",
      asset_dark = "ogl-logo-white.svg",
      alt = "Open Government Licence logo",
      class = "ogl-logo"
    ),
    error = function(e) {
      # Logo files may not exist yet; degrade gracefully
      NULL
    }
  )

  row3_left <- htmltools::tags$div(
    class = "phs-footer-row3-left",
    ogl_logo,
    htmltools::tags$span(
      class = "phs-footer-ogl-text",
      "All content is available under the ",
      htmltools::tags$a(
        href = ogl_url,
        target = "_blank",
        rel = "noopener noreferrer",
        class = "phs-footer-ogl-link",
        "Open Government Licence"
      ),
      ", except where otherwise stated"
    )
  )

  row3_right <- htmltools::tags$div(
    class = "phs-footer-row3-right",
    htmltools::tags$span(
      class = "phs-footer-copyright",
      paste0("\u00a9 ", format(Sys.Date(), "%Y"), " Public Health Scotland")
    )
  )

  row3 <- htmltools::tags$div(
    class = "phs-footer-row phs-footer-row3",
    row3_left,
    row3_right
  )

  # ==========================================================================
  # Assemble footer
  # ==========================================================================

  htmltools::tags$footer(
    class = "phs-footer",
    role = "contentinfo",
    htmltools::tags$div(
      class = "phs-footer-inner",
      row1,
      row2,
      row3
    )
  )
}
