#' Auto-generated Compliance Pages
#'
#' @description
#' Internal functions that generate compliance page descriptors
#' (accessibility statement, privacy notice, data dictionary) from
#' configuration and application metadata. These are injected into
#' app templates automatically based on config settings.
#'
#' @name compliance-pages
#' @keywords internal
NULL


#' Generate an accessibility statement page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing the accessibility
#' statement. Content is read from a Markdown template in
#' \code{inst/templates/} with placeholder substitution, or generated
#' from defaults.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata (title, contact, etc.).
#'
#' @return A \code{phs_page} descriptor.
#'
#' @keywords internal
compliance_accessibility_page <- function(config = NULL,
                                          metadata = list()) {
  config <- config %||% phs_config()

  contact_email <- phs_config_get(
    "compliance.accessibility_statement.contact_email",
    default = "phs.otherformats@phs.scot",
    config = config
  )
  compliance_status <- phs_config_get(
    "compliance.accessibility_statement.compliance_status",
    default = "partially",
    config = config
  )
  app_title <- metadata$title %||% "this application"

  # Try to load template
  template_path <- system.file(
    "templates", "accessibility.md",
    package = "phsshiny"
  )

  if (template_path != "" && file.exists(template_path)) {
    md_content <- paste(
      readLines(template_path, warn = FALSE),
      collapse = "\n"
    )
    # Interpolate placeholders
    md_content <- gsub(
      "{{app_title}}", app_title, md_content, fixed = TRUE
    )
    md_content <- gsub(
      "{{contact_email}}", contact_email, md_content, fixed = TRUE
    )
    md_content <- gsub(
      "{{compliance_status}}", compliance_status,
      md_content, fixed = TRUE
    )
  } else {
    # Fallback: generate content inline
    md_content <- paste0(
      "# Accessibility Statement\n\n",
      "This accessibility statement applies to **", app_title, "**.\n\n",
      "## Compliance status\n\n",
      "This application is ", compliance_status,
      " compliant with the ",
      "Web Content Accessibility Guidelines (WCAG) version 2.1 AA ",
      "standard.\n\n",
      "## Feedback and contact information\n\n",
      "If you need information in a different format, or have any ",
      "feedback on the accessibility of this application, please ",
      "contact us at [", contact_email, "](mailto:", contact_email,
      ").\n\n",
      "## Enforcement procedure\n\n",
      "The Equality and Human Rights Commission (EHRC) is responsible ",
      "for enforcing the Public Sector Bodies (Websites and Mobile ",
      "Applications) (No. 2) Accessibility Regulations 2018. If you ",
      "are not happy with how we respond to your complaint, contact ",
      "the [Equality Advisory Support Service (EASS)]",
      "(https://www.equalityadvisoryservice.com/)."
    )
  }

  phs_page(
    "Accessibility",
    phs_text(md_content),
    icon = "universal-access",
    id = PAGE_ID_ACCESSIBILITY
  )
}


#' Generate a privacy notice page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing the privacy notice.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata.
#'
#' @return A \code{phs_page} descriptor.
#'
#' @keywords internal
compliance_privacy_page <- function(config = NULL,
                                    metadata = list()) {
  app_title <- metadata$title %||% "this application"

  template_path <- system.file(
    "templates", "privacy.md",
    package = "phsshiny"
  )

  if (template_path != "" && file.exists(template_path)) {
    md_content <- paste(
      readLines(template_path, warn = FALSE),
      collapse = "\n"
    )
    md_content <- gsub(
      "{{app_title}}", app_title, md_content, fixed = TRUE
    )
  } else {
    md_content <- paste0(
      "# Privacy Notice\n\n",
      "## About this application\n\n",
      "This privacy notice applies to **", app_title, "**, provided ",
      "by Public Health Scotland (PHS).\n\n",
      "## What data we collect\n\n",
      "This application does not collect, store, or process any ",
      "personal data from users.\n\n",
      "## Cookies\n\n",
      "This application may use essential cookies to maintain your ",
      "session and remember your display preferences (such as light ",
      "or dark mode). These cookies do not track your activity.\n\n",
      "## Contact\n\n",
      "For questions about this privacy notice, contact ",
      "[phs.otherformats@phs.scot]",
      "(mailto:phs.otherformats@phs.scot)."
    )
  }

  phs_page(
    "Privacy",
    phs_text(md_content),
    icon = "shield-check",
    id = PAGE_ID_PRIVACY
  )
}


#' Generate a cookies page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing information about
#' cookie usage in the application.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata.
#'
#' @return A \code{phs_page} descriptor.
#'
#' @keywords internal
compliance_cookies_page <- function(config = NULL,
                                    metadata = list()) {
  app_title <- metadata$title %||% "this application"

  template_path <- system.file(
    "templates", "cookies.md",
    package = "phsshiny"
  )

  if (template_path != "" && file.exists(template_path)) {
    md_content <- paste(
      readLines(template_path, warn = FALSE),
      collapse = "\n"
    )
    md_content <- gsub(
      "{{app_title}}", app_title, md_content, fixed = TRUE
    )
  } else {
    md_content <- paste0(
      "# Cookies\n\n",
      "## How we use cookies\n\n",
      "**", app_title, "** uses essential cookies to maintain your ",
      "session and remember your display preferences (such as light ",
      "or dark mode). These cookies do not track your activity.\n\n",
      "## Contact\n\n",
      "For questions about cookies, contact ",
      "[phs.otherformats@phs.scot](mailto:phs.otherformats@phs.scot)."
    )
  }

  phs_page(
    "Cookies",
    phs_text(md_content),
    icon = "cookie",
    id = PAGE_ID_COOKIES
  )
}


#' Generate a terms and conditions page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing terms and
#' conditions for using the application.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata.
#'
#' @return A \code{phs_page} descriptor.
#'
#' @keywords internal
compliance_terms_page <- function(config = NULL,
                                  metadata = list()) {
  app_title <- metadata$title %||% "this application"

  template_path <- system.file(
    "templates", "terms.md",
    package = "phsshiny"
  )

  if (template_path != "" && file.exists(template_path)) {
    md_content <- paste(
      readLines(template_path, warn = FALSE),
      collapse = "\n"
    )
    md_content <- gsub(
      "{{app_title}}", app_title, md_content, fixed = TRUE
    )
  } else {
    md_content <- paste0(
      "# Terms and Conditions\n\n",
      "## About this application\n\n",
      "**", app_title, "** is provided by Public Health Scotland (PHS) ",
      "for informational purposes.\n\n",
      "## Full terms and conditions\n\n",
      "For complete terms and conditions, please visit: ",
      "[Public Health Scotland Terms and Conditions]",
      "(https://publichealthscotland.scot/terms-and-conditions/)\n\n",
      "## Contact\n\n",
      "For questions, contact [phs.otherformats@phs.scot]",
      "(mailto:phs.otherformats@phs.scot)."
    )
  }

  phs_page(
    "Terms and Conditions",
    phs_text(md_content),
    icon = "file-text",
    id = PAGE_ID_TERMS
  )
}


#' Generate a contact page
#'
#' @description
#' Creates a \code{phs_page} descriptor containing contact information
#' for the application. Uses structured contact data from metadata
#' and additional information from the template.
#'
#' @param config List or \code{NULL}. App configuration.
#' @param metadata Named list. App metadata including \code{contact}
#'   with \code{name} and \code{email} fields.
#'
#' @return A \code{phs_page} descriptor.
#'
#' @keywords internal
compliance_contact_page <- function(config = NULL,
                                    metadata = list()) {
  app_title <- metadata$title %||% "this application"
  contact_name <- metadata$contact$name %||% ""
  contact_email <- metadata$contact$email %||% ""

  template_path <- system.file(
    "templates", "contact.md",
    package = "phsshiny"
  )

  if (template_path != "" && file.exists(template_path)) {
    md_content <- paste(
      readLines(template_path, warn = FALSE),
      collapse = "\n"
    )

    # Simple template interpolation
    md_content <- gsub(
      "{{app_title}}", app_title, md_content, fixed = TRUE
    )

    # Build contact info section
    contact_info <- if (nzchar(contact_email)) {
      if (nzchar(contact_name)) {
        paste0(
          "**", contact_name, "**\n\n",
          "**Email:** [", contact_email, "](mailto:", contact_email, ")"
        )
      } else {
        paste0(
          "**Email:** [", contact_email, "](mailto:", contact_email, ")"
        )
      }
    } else {
      "Contact information is available through the general PHS contact details below."
    }

    md_content <- gsub(
      "{{contact_info}}", contact_info, md_content, fixed = TRUE
    )

    # Contact fallback for feedback section
    contact_fallback <- if (nzchar(contact_email)) {
      paste0("[", contact_email, "](mailto:", contact_email, ")")
    } else {
      "[phs.otherformats@phs.scot](mailto:phs.otherformats@phs.scot)"
    }

    md_content <- gsub(
      "{{contact_fallback}}", contact_fallback, md_content, fixed = TRUE
    )
  } else {
    contact_info <- if (nzchar(contact_email)) {
      paste0(
        if (nzchar(contact_name)) paste0("**", contact_name, "**\n\n") else "",
        "**Email:** [", contact_email, "](mailto:", contact_email, ")"
      )
    } else {
      "Contact information not available."
    }

    md_content <- paste0(
      "# Contact\n\n",
      "## About this application\n\n",
      "For questions or feedback about **", app_title, "**:\n\n",
      contact_info, "\n\n",
      "## Public Health Scotland\n\n",
      "**Email:** [phs.otherformats@phs.scot]",
      "(mailto:phs.otherformats@phs.scot)\n\n",
      "**Website:** [publichealthscotland.scot]",
      "(https://publichealthscotland.scot)"
    )
  }

  phs_page(
    "Contact",
    phs_text(md_content),
    icon = "envelope",
    id = PAGE_ID_CONTACT
  )
}


#' Extract table metadata from a page hierarchy
#'
#' @description
#' Recursively traverses the page/section tree to find all
#' \code{phs_table} descriptors that have non-NULL metadata.
#'
#' @param pages List of \code{phs_page} descriptors.
#'
#' @return A list of lists, each with \code{caption} and \code{metadata}.
#'
#' @keywords internal
extract_table_metadata <- function(pages) {
  result <- list()

  extract_from_children <- function(children) {
    for (child in children) {
      if (inherits(child, "phs_table") && !is.null(child$metadata)) {
        result <<- c(result, list(list(
          caption = child$caption,
          metadata = child$metadata
        )))
      } else if (inherits(child, "phs_section")) {
        extract_from_children(child$children)
      }
    }
  }

  for (page in pages) {
    if (inherits(page, "phs_page")) {
      extract_from_children(page$children)
    } else if (inherits(page, "phs_topic")) {
      for (subpage in page$children) {
        extract_from_children(subpage$children)
      }
    }
  }

  result
}


#' Format table metadata as Markdown
#'
#' @description
#' Converts a table metadata list into a Markdown bullet list.
#'
#' @param tm List with \code{caption} and \code{metadata} elements.
#'
#' @return Character string of Markdown.
#'
#' @keywords internal
format_table_metadata <- function(tm) {
  if (is.null(tm$metadata) || length(tm$metadata) == 0) {
    return("No metadata available.")
  }

  lines <- vapply(names(tm$metadata), function(key) {
    paste0(
      "- **", tools::toTitleCase(gsub("_", " ", key)), "**: ",
      tm$metadata[[key]]
    )
  }, character(1))

  paste(lines, collapse = "\n")
}
