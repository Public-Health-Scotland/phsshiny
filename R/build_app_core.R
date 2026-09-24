#' Core app builder
#'
#' @description
#' Internal pipeline that assembles a complete PHS app from content
#' descriptors. Both \code{build_publication_app()} and
#' \code{build_data_explorer_app()} delegate here.
#'
#' The build flow is, in order:
#' \enumerate{
#'   \item Assemble content pages (home + user pages)
#'   \item Read publication-state files
#'   \item Pre-check which system pages will exist
#'   \item Collect the declared datasets into the registry
#'   \item Build base context and materialise content pages
#'   \item Build the combined "More" dropdown
#'   \item Build the navbar brand
#'   \item Build the banner
#'   \item Build the footer
#'   \item Assemble UI
#'   \item Build server
#'   \item Return the \code{shiny::shinyApp} object
#' }
#'
#' @param title Character. Application title.
#' @param subtitle Character or \code{NULL}.
#' @param home_page A \code{phs_page} descriptor for the landing page,
#'   or \code{NULL}.
#' @param pages List of \code{phs_page} or \code{phs_topic} descriptors.
#' @param metadata Named list. Application metadata.
#' @param config List. Merged configuration, as returned by
#'   \code{phs_config()}. \code{NULL} uses the configuration currently in
#'   force, which is the defaults when the app has not loaded its own.
#' @param theme_mode Logical. Include theme mode toggle.
#' @param ... Additional arguments (currently unused).
#'
#' @return A \code{shiny::shinyApp} object.
#'
#' @keywords internal
build_app_core <- function(title, subtitle = NULL,
                           home_page = NULL,
                           pages = list(),
                           global_controls = NULL,
                           metadata = list(),
                           config = NULL,
                           theme_mode = TRUE,
                           banner = NULL,
                           app_type = NULL,
                           ...) {
  config <- config %||% current_config()

  # ==========================================================================
  # Step 1: Assemble content pages (home + user pages)
  # ==========================================================================

  content_pages <- pages
  if (!is.null(home_page)) {
    content_pages <- c(list(home_page), content_pages)
  }

  # ==========================================================================
  # Step 2: Read publication-state files
  # ==========================================================================
  # State files (meta/phs-app-history.yml, meta/phs-data-history.yml) are
  # read once here. Both reads are tolerant of missing files and return
  # an empty list; only malformed YAML or schema mismatches raise.
  #
  # The reads happen before the system-page pre-check below so a non-
  # empty history is itself a sufficient reason to render the about-data
  # page even when the consumer hasn't supplied any data metadata.
  app_release_history <- phs_read_app_history()
  data_release_history <- phs_read_data_history()
  current_data_release <- resolve_current_data_release(data_release_history)

  # Soft warning: a publication subtype implies data governance, but the
  # data-history file was missing.
  if (!is.null(metadata$publication_subtype) &&
    length(data_release_history) == 0L &&
    !isTRUE(getOption("phsshiny.suppress_state_file_warnings"))) {
    warning(
      "Publication subtype is set but `meta/phs-data-history.yml` was not found. ",
      "The header meta-strip will fall back to `metadata$publication_date`. ",
      "Suppress this warning by adding the file (see `phs_create_data_release`) ",
      "or setting `options(phsshiny.suppress_state_file_warnings = TRUE)`.",
      call. = FALSE
    )
  }

  # ==========================================================================
  # Step 3: Pre-check which system pages will exist
  # ==========================================================================
  # Determine this before materialising content pages so that
  # has_about_data_page can be passed in context (used by
  # materialise.phs_table to conditionally show "About this data" links).
  # The about-data page now also takes the data-release history so the
  # "Update history" section is included when the file exists.

  about_data_enabled <- phs_config_get(
    "compliance.about_data.enabled",
    config = config
  )

  data_pg <- NULL
  has_about_data_page <- FALSE
  if (isTRUE(about_data_enabled)) {
    data_pg <- about_data_page(pages, metadata,
      data_release_history = data_release_history
    )
    has_about_data_page <- !is.null(data_pg)
  }

  # ==========================================================================
  # Step 4: Collect the declared datasets into the registry
  # ==========================================================================
  # Every declaration the pages hold is gathered once here, keyed by id,
  # and each origin is checked so an unreachable file stops the start
  # rather than the first render. No rows are read.

  # A reactive context here means the application is being assembled
  # inside a server function, which loses the once-per-process read.
  if (!is.null(shiny::getDefaultReactiveDomain())) {
    dev_inform(c(
      "!" = "The application is being built inside a running session.",
      "i" = "Build it at the top level of app.R so data is read once per process."
    ), .id = "phs_build_in_session")
  }

  app_data <- collect_data_declarations(content_pages)
  for (declaration in app_data) {
    check_origin_exists(declaration)
    # A frame is already in memory, so checking it here costs nothing and
    # reports before the first page renders. Every other origin is
    # checked on the read that fills the process store.
    if (identical(declaration$origin, "frame")) {
      check_declared_data(declaration$source, declaration, config = config)
    }
  }

  # What the application is made of, counted by a walk of its own over
  # the page tree. The gate reads the result rather than walking the tree
  # itself, and a reader of the summary can see how far the application
  # has moved through the data layer without opening it.
  app_summary <- summarise_app_data(content_pages, app_data)

  # ==========================================================================
  # Step 5: Build core app context + materialise content pages
  # ==========================================================================
  # The base_context carries app-level data into per-page materialise calls.
  # Pages own their own headers and read app-level context from this single source.

  home_page_id <- if (!is.null(home_page)) {
    home_page$id %||% PAGE_ID_HOME
  } else {
    NULL
  }

  base_context <- list(
    config = config,
    has_about_data_page = has_about_data_page,
    app_data = app_data,
    global_controls = global_controls,
    app_title = title,
    app_subtitle = subtitle,
    app_meta = metadata,
    app_type = app_type,
    publication_subtype = metadata$publication_subtype,
    home_page_id = home_page_id,
    app_release_history = app_release_history,
    data_release_history = data_release_history,
    current_data_release = current_data_release,
    content_page_count = count_content_pages(content_pages)
  )

  page_results <- lapply(seq_along(content_pages), function(i) {
    materialise(
      content_pages[[i]],
      context = utils::modifyList(base_context, list(page_index = i))
    )
  })

  # Validate page IDs immediately after materialisation, before the UI is
  # assembled. IDs are only known at this point because auto-generation
  # (generate_nav_id) runs during materialise(). Stops with a clear error on:
  #   - duplicate IDs (two pages share a URL -> second is unreachable)
  #   - reserved ID conflicts (user page shadows a compliance page)
  validate_page_ids(page_results)

  # Route registry: id-safe page_id -> URL route, delivered to the JS router
  # so it translates URL <-> id by lookup. Seeded from content pages here,
  # system/compliance pages are added as they are materialised below.
  route_registry <- build_route_registry(page_results)

  content_uis <- lapply(page_results, function(r) r$ui)

  # Keep track of page_id for each content page server (for module scoping)
  # Topics don't have their own server but return child_pages that need wrapping
  content_page_servers <- list()
  for (result in page_results) {
    if (!is.null(result$child_pages)) {
      # This is a topic - add its child pages individually
      for (child in result$child_pages) {
        if (!is.null(child$server)) {
          content_page_servers <- c(content_page_servers, list(child))
        }
      }
    } else if (!is.null(result$server)) {
      # Regular page with server
      content_page_servers <- c(content_page_servers, list(result))
    }
  }

  # ==========================================================================
  # Step 6: Build combined "More" dropdown (theme mode + about + compliance)
  # ==========================================================================

  more_items <- list()
  about_page_index <- length(content_pages)

  # Section 1: Theme mode selector (FIRST)
  # The selector includes its own label span (aria-labelledby) - no separate
  # label nav_item needed. One nav_item avoids the double-announcement that
  # occurred when the label and selector were in separate <li> elements.
  if (theme_mode) {
    more_items <- c(more_items, list(
      bslib::nav_item(phs_theme_mode_selector()),
      bslib::nav_item(htmltools::tags$hr(class = "dropdown-divider"))
    ))
  }

  # Section 2: About pages
  # Define system pages as config-driven list: each entry has a config key,
  # a generator function, and a section label (for separator logic).
  # The closures capture the histories so they're available without
  # threading through every generator's signature.
  about_pages <- list(
    list(
      key = "compliance.about_app.enabled",
      gen = function() {
        about_app_page(config, metadata,
          app_release_history = app_release_history
        )
      },
      section = "about"
    ),
    list(
      key = NULL, # Pre-checked in Step 3
      page = data_pg, # May be NULL if disabled
      enabled = has_about_data_page,
      section = "about"
    ),
    list(
      key = "compliance.about_statistics.enabled",
      gen = function() about_statistics_page(metadata),
      section = "about"
    )
  )

  compliance_pages_spec <- list(
    list(
      key = "compliance.accessibility_statement.enabled",
      gen = function() compliance_accessibility_page(config, metadata),
      section = "compliance"
    ),
    list(
      key = "compliance.privacy_notice.enabled",
      gen = function() compliance_privacy_page(config, metadata),
      section = "compliance"
    ),
    list(
      key = "compliance.cookies.enabled",
      gen = function() compliance_cookies_page(config, metadata),
      section = "compliance"
    ),
    list(
      key = "compliance.terms_and_conditions.enabled",
      gen = function() compliance_terms_page(config, metadata),
      section = "compliance"
    ),
    list(
      key = "compliance.contact.enabled",
      gen = function() compliance_contact_page(config, metadata),
      section = "compliance"
    )
  )

  all_system_pages <- c(about_pages, compliance_pages_spec)

  # Materialise system pages, tracking which sections have content
  sections_with_content <- character(0)
  system_page_servers <- list()

  for (spec in all_system_pages) {
    # Determine if this page is enabled
    enabled <- if (!is.null(spec$key)) {
      isTRUE(phs_config_get(spec$key, config = config))
    } else {
      isTRUE(spec$enabled)
    }
    if (!enabled) next

    # Generate or reuse page descriptor
    pg <- if (!is.null(spec$page)) spec$page else spec$gen()
    if (is.null(pg)) next

    # Add separator before compliance section starts
    if (spec$section == "compliance" &&
      !"compliance" %in% sections_with_content &&
      length(sections_with_content) > 0) {
      divider <- htmltools::tags$hr(class = "dropdown-divider")
      more_items <- c(more_items, list(bslib::nav_item(divider)))
    }

    # System pages (about / compliance) opt out of the control panel.
    pg$controls <- FALSE

    # System pages share the same base_context and per-page header chrome
    about_page_index <- about_page_index + 1L
    result <- materialise(
      pg,
      context = utils::modifyList(
        base_context,
        list(page_index = about_page_index)
      )
    )
    more_items <- c(more_items, list(result$ui))
    if (!is.null(result$page_id)) {
      route_registry[[result$page_id]] <- result$route %||% result$page_id
    }
    if (!is.null(result$server)) {
      # Keep track of page_id for system pages too
      system_page_servers <- c(system_page_servers, list(result))
    }

    sections_with_content <- unique(c(sections_with_content, spec$section))
  }

  # ==========================================================================
  # Step 7: Build navbar brand (logo only - title/subtitle live in the header)
  # ==========================================================================

  navbar_brand <- phs_navbar_internal(
    theme_mode = theme_mode
  )

  # ==========================================================================
  # Step 8: Build banner
  # ==========================================================================
  # Banner sits directly below the navbar across all pages. Page-level
  # headers are emitted per-page inside their nav_panel content.

  banner_ui <- NULL

  # A banner passed to the app builder wins. Failing that, configuration
  # can switch one on per environment.
  if (!is.null(banner)) {
    banner_ui <- banner
  } else if (isTRUE(phs_config_get("app.banner.enabled", config = config))) {
    banner_ui <- phs_banner(
      type = phs_config_get("app.banner.type", config = config) %||% "test",
      message = phs_config_get("app.banner.message", config = config),
      dismissible = phs_config_get("app.banner.dismissible", config = config) %||% FALSE
    )
  }

  # ==========================================================================
  # Step 9: Build footer
  # ==========================================================================

  footer <- phs_footer_internal(
    metadata = metadata,
    config = config
  )

  # ==========================================================================
  # Step 10: Assemble UI
  # ==========================================================================

  nav_items <- content_uis

  # Add spacer and the combined More menu
  right_items <- list()

  if (length(more_items) > 0) {
    more_menu <- do.call(
      bslib::nav_menu,
      c(
        list(
          title = "More",
          icon = bsicons::bs_icon("three-dots"),
          align = "right"
        ),
        more_items
      )
    )
    right_items <- c(right_items, list(more_menu))
  }

  # The gap that pushes the menu to the right-hand end of the bar is a list
  # item, because a list may only hold list items. bslib::nav_spacer() would
  # put a plain element there instead, which makes assistive technology
  # announce the wrong number of items and read the gap as though it were a
  # destination. The item is hidden from that technology because it is a space
  # rather than a destination, and the stylesheet gives it the automatic left
  # margin that moves everything after it across.
  if (length(right_items) > 0) {
    nav_spacer <- bslib::nav_item(
      class = "phs-nav-spacer",
      `aria-hidden` = "true"
    )
    nav_items <- c(
      nav_items,
      list(nav_spacer),
      right_items
    )
  }

  # Skip link targets the home tab's <main> as the safe non-JS fallback.
  # When JS is available, phs-navbar.js intercepts, prevents the URL change,
  # and moves focus to the active page's H1.
  skip_link <- htmltools::tags$a(
    href = paste0("#main-content-", PAGE_ID_HOME),
    class = "skip-to-main",
    "Skip to main content"
  )

  # Build page_navbar arguments
  navbar_args <- list(
    title = navbar_brand,
    window_title = title,
    id = NAV_ID,
    theme = phs_theme(),
    fillable = FALSE,
    lang = "en",
    # Directly below the navbar: the optional application banner, then the
    # region the disconnect banner fills if the connection drops.
    header = htmltools::tagList(banner_ui, phs_disconnect_ui()),
    footer = footer
  )

  # Build the page_navbar
  ui <- do.call(
    bslib::page_navbar,
    c(navbar_args, nav_items)
  )

  # bslib records what makes this object a whole page, rather than a piece of
  # one, in attributes on the object itself. The language is one of them.
  # Every markup correction below rebuilds the object and hands back a plain
  # list of tags, which drops those attributes, so they are kept here and put
  # back once the corrections are done. A further correction belongs above
  # that restoring step, not below it.
  page_attrs <- attributes(ui)
  page_attrs$names <- NULL

  # Skip link must be prepended to <body> BEFORE the <nav> so it is the first
  # focusable element in tab order (WCAG 2.4.1 Bypass Blocks, Level A).
  # Inserting before .navbar (the first element inside body) is reliable.
  ui <- htmltools::tagQuery(ui)$find(".navbar")$before(skip_link)$allTags()

  # Add aria-label to the main <nav> element so screen readers announce the
  # navigation landmark on page load (WCAG 2.4.6 Headings and Labels).
  ui <- htmltools::tagQuery(ui)$
    find("nav.navbar")$
    addAttrs(`aria-label` = "Main")$
    allTags()

  # The Filters control is the last child of the navbar's own
  # `.container-fluid`, after `.navbar-collapse`, rather than inside it.
  # The collapse is display:none until a narrow-screen reader opens the
  # menu, so a control placed there would be unreachable at the widths
  # that need it most. As the row's last child it lands at the right-hand
  # end, beside the More menu on a wide screen and beside the brand once
  # the collapse drops out of the row. One instance, added only when some
  # page would actually render a sidebar. phs-filter-sidebar.js shows and
  # hides it per page and points it at whichever page is open.
  if (isTRUE(app_has_filters(content_pages, global_controls))) {
    ui <- htmltools::tagQuery(ui)$
      find("nav.navbar")$
      children(".container-fluid")$
      append(build_navbar_filters_control())$
      allTags()
  }

  # The download dialog is shared by every chart and table, so it is added
  # once, and only when some component offers a download.
  if (app_summary$downloads > 0L) {
    ui <- htmltools::tagQuery(ui)$find("nav.navbar")$after(build_export_dialog())$allTags()
  }

  for (attr_name in names(page_attrs)) {
    attr(ui, attr_name) <- page_attrs[[attr_name]]
  }

  # Browsers look for the icon at "/favicon.ico", the site root, but
  # .onLoad() registers the package's www/ under the "phsshiny/" resource
  # prefix, so the file 404s unless a <link rel="icon"> tag names the path.
  # It reaches the page as the head of a dependency rather than by wrapping
  # the page in a list, because a wrapped page is no longer a page and the
  # attributes bslib set on it, the language among them, are dropped.
  favicon_dep <- htmltools::htmlDependency(
    name = "phs-favicon",
    version = as.character(utils::packageVersion("phsshiny")),
    package = "phsshiny",
    src = "www",
    head = paste0(
      '<link rel="icon" type="image/x-icon" ',
      'href="phsshiny/favicon.ico">'
    ),
    all_files = FALSE
  )

  # Attach dependencies
  deps <- list(
    phs_router_dependency(route_registry),
    phs_navbar_dependency(),
    phs_form_validation_dependency(),
    phs_select_input_dependency(),
    phs_busy_state_dependency(),
    phs_disconnect_dependency(),
    favicon_dep
  )

  # Add theme mode dependency if enabled
  if (theme_mode) {
    deps <- c(deps, list(phs_theme_mode_dependency()))
  }

  ui <- htmltools::attachDependencies(
    ui,
    deps,
    append = TRUE
  )

  # ==========================================================================
  # Step 11: Build server
  # ==========================================================================

  # Raw R error text (object names, column names, server paths) must not
  # reach end users of a deployed app, though app producers working
  # locally still need the full text. Setting this inside onStart,
  # rather than at shinyApp() construction, means the option is set
  # freshly each time the app is actually run, evaluated live from
  # phs_dev_mode(), consistent with dev_inform().

  on_start <- function() {
    options(shiny.sanitize.errors = !phs_dev_mode())
  }

  server <- function(input, output, session) {
    # The client switched to the entry page at document-ready, before Shiny
    # bound any output, so the tab it reports here normally already matches
    # the hash. Selecting the tab from the server only when the two disagree
    # covers a client where that switch did not happen, without a round trip
    # to select the tab that is already selected.
    entry_page_id <- resolve_entry_page(
      shiny::isolate(session$clientData$url_hash_initial),
      route_registry
    )
    if (!is.null(entry_page_id) &&
      !identical(shiny::isolate(input[[NAV_ID]]), entry_page_id)) {
      bslib::nav_select(NAV_ID, entry_page_id, session = session)
    }

    # Internal link navigation observer
    shiny::observeEvent(input[[NAV_GOTO_INPUT]], {
      bslib::nav_select(NAV_ID, input[[NAV_GOTO_INPUT]])
    })

    # Route params reactive - available to any server function via session$userData
    route_params_rv <- shiny::reactiveValues(params = list(), query = list())
    shiny::observeEvent(input[[ROUTE_PARAMS_INPUT]],
      {
        msg <- input[[ROUTE_PARAMS_INPUT]]
        route_params_rv$params <- if (!is.null(msg$params)) msg$params else list()
        route_params_rv$query <- if (!is.null(msg$query)) msg$query else list()
      },
      ignoreNULL = TRUE,
      ignoreInit = TRUE
    )
    session$userData$route_params <- shiny::reactive({
      list(params = route_params_rv$params, query = route_params_rv$query)
    })

    # Expose the nav input as a reactive in userData so module servers can read
    # it without relying on session$rootScope() (which is Shiny >= 1.8 only).
    session$userData$nav_rv <- shiny::reactive(input[[NAV_ID]])

    # The browser asks for a file, the server checks the settings and
    # writes it, and the reply tells the browser it may fetch.
    shiny::observeEvent(input$phs_export_prepare, {
      reply <- prepare_export(input$phs_export_prepare, session)
      session$sendCustomMessage("phs-export-ready", reply)
    })

    # Set up shared reactiveValues for global filter state.
    # Each page that includes global filters materialises its own copies of the
    # inputs, but all write to this single store (gated by active nav tab) so
    # values persist across page navigation. session$userData[["global_filter_*"]]
    # reactives read from here - the consumer side (apply_page_filters etc.) is
    # unchanged.
    if (!is.null(global_controls) && length(global_controls) > 0) {
      global_filter_rv <- shiny::reactiveValues()
      session$userData$global_filter_rv <- global_filter_rv
      session$userData$global_filter_descriptors <- global_controls
      session$userData$global_filter_ids <- vapply(
        Filter(function(f) !inherits(f, "phs_switch"), global_controls),
        `[[`, character(1), "id"
      )
      for (f in global_controls) {
        local({
          fid <- f$id
          fkey <- paste0("global_filter_", fid)
          global_filter_rv[[fid]] <- NULL # NULL = no active filter (default state)
          session$userData[[fkey]] <- shiny::reactive({
            global_filter_rv[[fid]]
          })
        })
      }
    }

    # Wrap each content page server in moduleServer() for proper namespace scoping
    # This ensures that filter inputs (created with ns("filter_id")) can be read
    # correctly by filter servers (using input[["filter_id"]])
    for (page_result in content_page_servers) {
      page_id <- page_result$page_id
      page_srv <- page_result$server

      if (!is.null(page_id) && !is.null(page_srv)) {
        shiny::moduleServer(page_id, page_srv)
      }
    }

    # Wrap each system page server in moduleServer() as well
    for (page_result in system_page_servers) {
      page_id <- page_result$page_id
      page_srv <- page_result$server

      if (!is.null(page_id) && !is.null(page_srv)) {
        shiny::moduleServer(page_id, page_srv)
      }
    }
  }

  # ==========================================================================
  # Step 12: Return app
  # ==========================================================================

  app <- shiny::shinyApp(
    ui      = ui,
    server  = server,
    onStart = on_start
  )

  # What the build learned, carried on the application object so a
  # deployment pipeline can ask about an application without starting
  # one. See phs_check_app().
  attr(app, "phs_app_info") <- list(
    data = app_data,
    summary = app_summary
  )
  app
}


# Pages a reader can open, counting each page inside a topic.
count_content_pages <- function(pages) {
  sum(vapply(pages, function(p) {
    if (inherits(p, "phs_topic")) length(p$children) else 1L
  }, integer(1)))
}
