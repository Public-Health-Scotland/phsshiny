/**
 * PHS Navbar Enhancement
 *
 * Provides mobile navbar UX improvements:
 * - Adds backdrop overlay when navbar is open
 * - Click outside to close
 * - Click nav link to close
 * - Escape key to close
 *
 * Corrects the ARIA semantics of bslib's page_navbar() output
 */
(function() {
  'use strict';

  function updateNavbarOnScroll() {
    const nav = document.querySelector('.navbar');
    if (!nav) return;
    const body = document.body;
    const banner = document.querySelector('.phs-banner');
    const tab_content = document.querySelector('.tab-content');

    const observer = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) {
          nav.classList.add('shrunk');
          body.classList.add('shrunk');
          banner.classList.add('shrunk');
          tab_content.classList.add('shrunk');
        } else {
          nav.classList.remove('shrunk');
          body.classList.remove('shrunk');
          banner.classList.remove('shrunk');
          tab_content.classList.remove('shrunk');
        }
      },
      { threshold: [1.0] }
    );

    const sentinel = document.createElement('div');
    sentinel.style.position = 'absolute';
    sentinel.style.top = '0';
    sentinel.style.width = '100%';
    sentinel.style.height = '1px';
    
    document.body.appendChild(sentinel);

    observer.observe(sentinel);
  }

  function closeNavbar() {
    var collapse = document.querySelector('.navbar-collapse');
    if (!collapse || !collapse.classList.contains('show')) return;

    // Check if Bootstrap is loaded
    if (typeof bootstrap !== 'undefined' && bootstrap.Collapse) {
      var bsCollapse = bootstrap.Collapse.getInstance(collapse);
      if (bsCollapse) bsCollapse.hide();
    }
  }

  function isMobileView() {
    return window.innerWidth < 992; // Bootstrap's lg breakpoint
  }

  /**
   * Prevent dropdowns from auto-opening when navigating to pages inside them.
   * bslib adds .show class directly (doesn't fire Bootstrap events), so we need
   * to watch the DOM for class changes using MutationObserver.
   */
  function preventAutoOpenDropdowns(navbar) {
    var userClickedToggle = null;
    var clickTimestamp = 0;

    // Track user-initiated dropdown opens (mouse, keyboard, touch)
    function markUserInteraction(toggle) {
      if (toggle && toggle.closest('.navbar')) {
        userClickedToggle = toggle;
        clickTimestamp = Date.now();
      }
    }

    // Track mouse clicks
    document.addEventListener('mousedown', function(e) {
      var toggle = e.target.closest('.dropdown-toggle');
      if (toggle) markUserInteraction(toggle);
    }, true);

    // Track keyboard navigation (Enter and Space keys)
    document.addEventListener('keydown', function(e) {
      if (e.key === 'Enter' || e.key === ' ') {
        var toggle = e.target.closest('.dropdown-toggle');
        if (toggle) markUserInteraction(toggle);
      }
    }, true);

    // Track touch events for mobile
    document.addEventListener('touchstart', function(e) {
      var toggle = e.target.closest('.dropdown-toggle');
      if (toggle) markUserInteraction(toggle);
    }, true);

    // Watch for .show class being added to dropdown menus using MutationObserver
    var observer = new MutationObserver(function(mutations) {
      mutations.forEach(function(mutation) {
        if (mutation.type === 'attributes' && mutation.attributeName === 'class') {
          var element = mutation.target;

          // Check if this is a dropdown menu that just got .show class
          if (element.classList.contains('dropdown-menu') &&
              element.classList.contains('show') &&
              element.closest('.navbar')) {

            // Find the toggle for this dropdown
            var dropdown = element.closest('.dropdown');
            var toggle = dropdown ? dropdown.querySelector('.dropdown-toggle') : null;

            // Check if user interacted with this specific toggle recently (within 500ms)
            // Increased from 200ms to give more time for click events to propagate
            var isRecentUserClick = toggle === userClickedToggle &&
                                   (Date.now() - clickTimestamp) < 500;

            // Also check if dropdown is in desktop mode (not collapsed mobile navbar)
            // In desktop mode, dropdowns should be allowed to open
            var isDesktopMode = !isMobileView();

            if (!isRecentUserClick && !isDesktopMode) {
              // Auto-opened dropdown in mobile collapsed navbar - close it immediately
              element.classList.remove('show');
              if (dropdown) {
                dropdown.classList.remove('show');
              }

              // Also close via Bootstrap API if instance exists
              if (toggle && typeof bootstrap !== 'undefined' && bootstrap.Dropdown) {
                var bsDropdown = bootstrap.Dropdown.getInstance(toggle);
                if (bsDropdown) {
                  bsDropdown.hide();
                }
              }
            } else {
              // User-initiated dropdown OR desktop mode - allow it to stay open
              setTimeout(function() {
                userClickedToggle = null;
              }, 250);
            }
          }
        } else if (mutation.type === 'childList') {
          // New nodes added - check if any are dropdown menus and observe them
          mutation.addedNodes.forEach(function(node) {
            if (node.nodeType === 1) { // Element node
              // Check if the node itself is a dropdown menu
              if (node.classList && node.classList.contains('dropdown-menu')) {
                observer.observe(node, {
                  attributes: true,
                  attributeFilter: ['class']
                });
              }
              // Check if the node contains dropdown menus
              if (node.querySelectorAll) {
                var newMenus = node.querySelectorAll('.dropdown-menu');
                newMenus.forEach(function(menu) {
                  observer.observe(menu, {
                    attributes: true,
                    attributeFilter: ['class']
                  });
                });
              }
            }
          });
        }
      });
    });

    // Observe all existing dropdown menus
    var dropdownMenus = navbar.querySelectorAll('.dropdown-menu');
    dropdownMenus.forEach(function(menu) {
      observer.observe(menu, {
        attributes: true,
        attributeFilter: ['class']
      });
    });

    // Also observe the navbar for new dropdowns being added (handles dynamic content)
    observer.observe(navbar, {
      childList: true,
      subtree: true
    });
  }

  function updateCollapsePosition() {
    var navbar = document.querySelector('.navbar');
    var collapse = document.querySelector('.navbar-collapse');

    if (!navbar || !collapse) return;

    // Get navbar height (always from top of viewport, not current scroll position)
    var navbarRect = navbar.getBoundingClientRect();
    var navbarHeight = navbarRect.height;
    var navbarTop = navbarRect.top + window.pageYOffset; // Account for scroll

    // For fixed positioning, use the height directly (not scroll-adjusted position)
    collapse.style.top = navbarHeight + 'px';

    // Calculate max height for collapse (viewport - navbar - small buffer)
    var maxHeight = window.innerHeight - navbarHeight - 20; // 20px buffer
    collapse.style.maxHeight = maxHeight + 'px';

    // Set CSS custom property for backdrop positioning
    navbar.style.setProperty('--phs-navbar-height', navbarHeight + 'px');
  }

  /**
   * Move keyboard focus to the H1 heading of the newly-active page.
   *
   * Called only from genuine user-navigation events (click listener, shown.bs.tab).
   * NOT called from shiny:inputchanged to avoid triggering on the initial binding
   * event or URL hash restore on reload.
   *
   * Checks window.__phsSuppressFocusMove (set by phs-router.js) before acting.
   * This suppresses focus movement for the initial hash restore on page load while
   * still allowing it for back/forward button navigation.
   *
   * WCAG 2.4.3: keyboard users must receive focus at the new page content after SPA
   * navigation so they do not have to hunt for where the content changed.
   */
  function moveFocusToActivePage() {
    if (window.__phsSuppressFocusMove) {
      window.__phsSuppressFocusMove = false;
      return;
    }
    requestAnimationFrame(function() {
      var activePane = document.querySelector('.tab-pane.show.active');
      if (!activePane) return;
      var heading = activePane.querySelector(
        'h1, [role="heading"][aria-level="1"]'
      );
      if (!heading) return;
      // tabindex="-1" makes the heading programmatically focusable without
      // inserting it into the Tab order (screen readers still discover it via
      // document structure traversal).
      heading.setAttribute('tabindex', '-1');
      heading.focus({ preventScroll: false });
    });
  }

/**
 * Override bslib's tablist ARIA pattern with proper navigation semantics.
 *
 * bslib's page_navbar() generates Bootstrap tab components which produce
 * role="tablist" / role="tab" / role="tabpanel" ARIA attributes. For a
 * primary navigation bar these are semantically incorrect — navigation
 * should use a navigation landmark with standard link semantics.
 *
 * Bootstrap's tab.js only manages tabindex on [role="tab"] elements.
 * By removing role="tab", Bootstrap will never re-apply tabindex="-1" on
 * inactive links, so our one-time tabindex="0" assignment is permanent.
 *
 * Bootstrap's data-bs-toggle="tab" and Shiny's .shiny-tab-input are left
 * intact so visual pane switching and server-side input tracking work as
 * before.
 */
  function initAccessibleNavbar() {
    var navUl = document.getElementById('phs-nav');
    if (!navUl) return;

    // Remove tablist role — the <nav> element is already the navigation landmark; 
    // the <ul> needs no additional ARIA role.
    navUl.removeAttribute('role');

    // Fix every top-level nav link (pages and dropdown toggles):
    // - Remove role="tab" (Bootstrap tab.js only manages tabindex on [role="tab"]
    //   elements; removing it makes our tabindex="0" below permanent)
    // - Remove aria-selected (only valid on role="tab" or role="option")
    // - Set tabindex="0" so all items are reachable by tab, not just the active one
    navUl.querySelectorAll(':scope > li > a.nav-link').forEach(function(link) {
      link.removeAttribute('role');
      link.removeAttribute('aria-selected');
      link.setAttribute('tabindex', '0');
    });

    // Mark the currently active link with aria-current="page".
    // This replaces aria-selected as the correct indicator for navigation.
    var activeLink = navUl.querySelector('a.active[data-value]');
    if (activeLink) {
      activeLink.setAttribute('aria-current', 'page');
    }

    // Remove tabpanel roles from content panes.
    // Each pane wraps a <main role="main"> element which already provides
    // the content landmark. The outer .tab-pane div doesn't need an ARIA role.
    document.querySelectorAll('.tab-pane').forEach(function(pane) {
      pane.removeAttribute('role');
      pane.removeAttribute('aria-labelledby');
    });

    // Permanently guard against post-init re-application of tablist attributes.
    //
    // Shiny's bslib binding or Bootstrap's Tab plugin may re-apply role="tab" and
    // tabindex="-1" on inactive links after shiny:sessioninitialized (e.g. during
    // the first server round-trip). Rather than tracing every code path that might
    // cause this, a MutationObserver on each link immediately corrects any reversion.
    var attrObserver = new MutationObserver(function(mutations) {
      mutations.forEach(function(mutation) {
        var el = mutation.target;
        if (mutation.attributeName === 'tabindex' && el.getAttribute('tabindex') === '-1') {
          el.setAttribute('tabindex', '0');
        }
        if (mutation.attributeName === 'role' && el.getAttribute('role') === 'tab') {
          el.removeAttribute('role');
        }
      });
    });
    navUl.querySelectorAll(':scope > li > a.nav-link').forEach(function(link) {
      attrObserver.observe(link, { attributes: true, attributeFilter: ['tabindex', 'role'] });
    });
    // Also guard the nav ul itself against role="tablist" being re-added
    attrObserver.observe(navUl, { attributes: true, attributeFilter: ['role'] });

    // Update aria-current on user-initiated navigation (direct click).
    //
    // Shiny's tabset binding intercepts [data-bs-toggle="tab"] clicks and handles
    // the tab switch itself (directly manipulating CSS classes). This prevents
    // Bootstrap's show/hide sequence from completing, so shown.bs.tab never fires
    // for user clicks. A click listener gives reliable, immediate aria-current
    // tracking for all user-initiated navigation.
    navUl.addEventListener('click', function(e) {
      var link = e.target.closest('a[data-value]');
      // Skip dropdown toggles — clicking them opens the menu, not a page
      if (!link || link.matches('.dropdown-toggle')) return;
      setTimeout(function() {
        navUl.querySelectorAll('a[aria-current]').forEach(function(l) {
          l.removeAttribute('aria-current');
        });
        link.setAttribute('aria-current', 'page');
      }, 0);
      // Move focus to the new page's H1 (WCAG 2.4.3).
      // requestAnimationFrame inside moveFocusToActivePage() waits for the tab
      // pane to become active before searching for the heading.
      moveFocusToActivePage();
    });

    // Also handle server-initiated navigation (bslib nav_select()) which calls
    // Bootstrap's Tab API directly and DOES fire shown.bs.tab.
    // setTimeout defers cleanup until after Shiny's binding has also processed
    // the event (Shiny's listener fires synchronously before ours).
    navUl.addEventListener('shown.bs.tab', function(e) {
      var newLink = e.target;
      setTimeout(function() {
        // Re-run full cleanup in case Shiny's binding re-applied role/tabindex
        navUl.removeAttribute('role');
        navUl.querySelectorAll(':scope > li > a.nav-link').forEach(function(link) {
          link.removeAttribute('role');
          link.removeAttribute('aria-selected');
          link.setAttribute('tabindex', '0');
        });
        navUl.querySelectorAll('a[aria-current]').forEach(function(l) {
          l.removeAttribute('aria-current');
        });
        if (newLink) newLink.setAttribute('aria-current', 'page');
        // Move focus to the new page's H1 for server-initiated navigation
        // (back/forward button, bslib nav_select() calls). The suppressFocusMove
        // flag prevents this from firing during the initial URL hash restore.
        moveFocusToActivePage();
      }, 0);
    });
  }

  function init() {
    var navbar = document.querySelector('.navbar');
    var collapse = document.querySelector('.navbar-collapse');

    if (!navbar || !collapse) return;

    // Wait for Bootstrap to be loaded before initializing
    if (typeof bootstrap === 'undefined') {
      // Bootstrap not loaded yet, retry after a short delay
      setTimeout(init, 50);
      return;
    }

    // Prevent dropdowns from auto-opening on navigation (only open on user click)
    preventAutoOpenDropdowns(navbar);

    // Handle navbar shrink on scroll
    updateNavbarOnScroll();

    // Update collapse position when opening
    collapse.addEventListener('show.bs.collapse', function() {
      updateCollapsePosition();
    });

    // Add/remove backdrop class when navbar opens/closes
    collapse.addEventListener('shown.bs.collapse', function() {
      navbar.classList.add('has-open-collapse');
      updateCollapsePosition(); // Update again after animation
    });

    collapse.addEventListener('hidden.bs.collapse', function() {
      navbar.classList.remove('has-open-collapse');
    });

    // Update position on window resize
    window.addEventListener('resize', function() {
      if (collapse.classList.contains('show')) {
        updateCollapsePosition();
      }
    });

    // Close on backdrop click (clicking outside navbar)
    document.addEventListener('click', function(e) {
      if (!collapse.classList.contains('show')) return;

      // Check if click is outside collapse and not on the toggler button
      if (!collapse.contains(e.target) &&
          !e.target.closest('.navbar-toggler')) {
        closeNavbar();
      }
    });

    // Close on nav link click (but NOT dropdown toggles)
    collapse.addEventListener('click', function(e) {
      // Close if clicking:
      // 1. A nav-link that is NOT a dropdown toggle
      // 2. A dropdown-item (menu item within dropdown)
      if ((e.target.matches('.nav-link') &&
           !e.target.matches('.dropdown-toggle') &&
           !e.target.closest('.dropdown-toggle')) ||
          e.target.matches('.dropdown-item')) {
        closeNavbar();
      }
    });

    // Close on Escape key
    document.addEventListener('keydown', function(e) {
      if (e.key === 'Escape' && collapse.classList.contains('show')) {
        closeNavbar();
      }
    });

    // Note: Bootstrap 5's default behavior is that dropdowns do NOT auto-open
    // when child items become active. They only open when the user clicks the toggle.
    // If dropdowns are auto-opening on navigation, check for custom code that might
    // be explicitly opening them.
  }

  // Initialize mobile UX when DOM is ready (backdrop, collapse, scroll shrink)
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }

  // Fix ARIA semantics after all Shiny/bslib client-side bindings have run.
  //
  // initAccessibleNavbar() must run AFTER bslib's tabset binding initialises
  // (which happens during shiny:sessioninitialized, not DOMContentLoaded). The
  // tabset binding re-applies role="tab", aria-selected, and roving tabindex,
  // so calling during init() would be overwritten. shiny:sessioninitialized
  // guarantees all bindings — including bslib's — are complete.
  //
  // setTimeout(fn, 0) defers the call by one event-loop tick. Shiny's post-init
  // flush cycle (first server round-trip that sends initial input values back to
  // the client) may re-apply tablist attributes synchronously within the same
  // tick as shiny:sessioninitialized. Deferring ensures we run after that flush.
  // The MutationObserver set up inside initAccessibleNavbar() then guards
  // permanently against any subsequent re-application.
  //
  // jQuery ($) is available here because Shiny includes it as a dependency
  // before any user JS files are loaded.
  $(document).on('shiny:sessioninitialized', function() {
    setTimeout(initAccessibleNavbar, 0);
  });
})();
