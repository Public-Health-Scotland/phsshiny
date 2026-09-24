// phs-toc.js
//
// Page-level Table of Contents:
//   1. IntersectionObserver active-link tracking (per TOC).
//   2. TOC link click handler: smooth-scroll + URL push (no Shiny
//      round-trip, no flash), and closes the accordion at narrow
//      viewports after navigation.
//   3. ARIA disclosure toggle handler (narrow viewports).
//   4. Breakpoint sync that resets the accordion to closed whenever
//      the viewport transitions into narrow, so user state at narrow
//      always starts collapsed.
//
// The script is attached as an htmlDependency only when at least one
// TOC is rendered, so it's never loaded on pages without TOCs.
//
// Cooperates with phs-router.js via window.__phsRouter:
//   * setSectionForCurrentPage(section) - pushState the URL with a
//     section anchor on the current page (no router round-trip).
//   * scrollToSection(id) - smooth-scroll target into view.

(function () {
  "use strict";

  try {
    var WIDE_QUERIES = {
      992: window.matchMedia("(min-width: 992px)"),
      1400: window.matchMedia("(min-width: 1400px)"),
    };

    // The page grid says at which width its contents list becomes a column.
    // A page with a filter sidebar needs more room before that happens.
    function wideAt(asideEl) {
      var grid = asideEl.closest(".phs-page-grid");
      return (grid && grid.getAttribute("data-phs-toc-wide")) || "992";
    }

    // Per-TOC observer state.
    var observers = new WeakMap();

    // ---------------------------------------------------------------------------
    // 1. IntersectionObserver: highlight the active TOC link
    // ---------------------------------------------------------------------------
    function initObserver(asideEl) {
      if (observers.has(asideEl)) return;

      var links = asideEl.querySelectorAll(".phs-toc__link");
      if (links.length === 0) return;

      var sectionToLink = new Map();
      var sections = [];
      links.forEach(function (link) {
        var targetId = link.getAttribute("data-target-id");
        if (!targetId) return;
        var section = document.getElementById(targetId);
        if (!section) return;
        sectionToLink.set(section, link);
        sections.push(section);
      });
      if (sections.length === 0) return;

      function setActive(link) {
        links.forEach(function (l) {
          if (l === link) {
            l.setAttribute("aria-current", "location");
          } else {
            l.removeAttribute("aria-current");
          }
        });
      }

      // rootMargin places the "active zone" near the top of the viewport,
      // so a section becomes active when its top edge enters the top
      // third. Avoids jittery state-fighting between adjacent sections.
      var observer = new IntersectionObserver(
        function (entries) {
          var visible = entries
            .filter(function (e) {
              return e.isIntersecting;
            })
            .map(function (e) {
              return e.target;
            });
          if (visible.length === 0) return;
          visible.sort(function (a, b) {
            return (
              a.getBoundingClientRect().top - b.getBoundingClientRect().top
            );
          });
          var activeLink = sectionToLink.get(visible[0]);
          if (activeLink) setActive(activeLink);
        },
        { rootMargin: "-100px 0px -70% 0px", threshold: 0 },
      );
      sections.forEach(function (s) {
        observer.observe(s);
      });

      // Seed the first section as active so the TOC isn't blank until
      // the first scroll triggers the observer.
      setActive(sectionToLink.get(sections[0]));

      observers.set(asideEl, observer);
    }

    // ---------------------------------------------------------------------------
    // 2. TOC link click: scroll + push URL + close-on-narrow
    // ---------------------------------------------------------------------------
    // Anchor links normally trigger a browser navigation to the matching
    // element id (setting the hash). That breaks the phs-router contract
    // (#section without #/ prefix routes to home). We intercept the
    // click and do three things ourselves:
    //   * scroll into view (smooth, via the router's helper)
    //   * push the URL with `#/<pageId>#<section>` so back/forward and
    //     bookmarking work
    //   * close the accordion as default at narrow widths
    document.addEventListener("click", function (e) {
      var link = e.target.closest(".phs-toc__link");
      if (!link) return;

      var targetId = link.getAttribute("data-target-id");
      if (!targetId) return;

      e.preventDefault();

      var candidateAside = link.closest(".phs-toc");
      var isNarrow =
        !candidateAside || !WIDE_QUERIES[wideAt(candidateAside)].matches;
      var aside = isNarrow ? candidateAside : null;

      // Mark the clicked link active immediately. This gives instant
      // feedback before the scroll-driven IntersectionObserver fires.
      markActiveInEveryToc(targetId);

      // Order matters at narrow widths: close the accordion first so
      // its height is removed from the layout, then scroll. If we
      // scrolled before closing, the browser would compute the scroll
      // position against the open-accordion layout.
      //
      // requestAnimationFrame defers the scroll one frame, by which
      // point the closed-accordion layout has been applied. At wide
      // widths there's no accordion to close, so we scroll immediately.
      if (aside) {
        closeAccordion(aside);
        window.requestAnimationFrame(function () {
          scrollViaRouter(targetId);
        });
      } else {
        scrollViaRouter(targetId);
      }

      if (window.__phsRouter && window.__phsRouter.setSectionForCurrentPage) {
        window.__phsRouter.setSectionForCurrentPage(targetId);
      }
    });

    function scrollViaRouter(targetId) {
      if (window.__phsRouter && window.__phsRouter.scrollToSection) {
        window.__phsRouter.scrollToSection(targetId);
      } else {
        // Defensive fallback: scroll directly if the router hasn't
        // loaded yet (e.g. dependency-order edge cases).
        var section = document.getElementById(targetId);
        if (section)
          section.scrollIntoView({ behavior: "smooth", block: "start" });
      }
    }

    // ---------------------------------------------------------------------------
    // 3. ARIA disclosure toggle (narrow viewports only)
    // ---------------------------------------------------------------------------
    // Click handler delegated on the document so dynamically-inserted
    // TOCs (e.g. lazy-rendered nav_panels) work without re-binding.
    document.addEventListener("click", function (e) {
      var btn = e.target.closest(".phs-toc__toggle");
      if (!btn) return;

      var navId = btn.getAttribute("aria-controls");
      if (!navId) return;
      var nav = document.getElementById(navId);
      if (!nav) return;

      var isOpen = btn.getAttribute("aria-expanded") === "true";
      if (isOpen) {
        closeAccordion(btn.closest(".phs-toc"));
      } else {
        openAccordion(btn.closest(".phs-toc"));
      }
    });

    function openAccordion(asideEl) {
      if (!asideEl) return;
      var btn = asideEl.querySelector(".phs-toc__toggle");
      var nav = asideEl.querySelector(".phs-toc__nav");
      if (btn) btn.setAttribute("aria-expanded", "true");
      if (nav) nav.removeAttribute("hidden");
    }

    function closeAccordion(asideEl) {
      if (!asideEl) return;
      var btn = asideEl.querySelector(".phs-toc__toggle");
      var nav = asideEl.querySelector(".phs-toc__nav");
      if (btn) btn.setAttribute("aria-expanded", "false");
      if (nav) nav.setAttribute("hidden", "");
    }

    // ---------------------------------------------------------------------------
    // 4. Active-link sync from URL section
    // ---------------------------------------------------------------------------
    // The IntersectionObserver marks links active based on what's in the
    // viewport - which works once the user is scrolling, but on initial
    // page load the observer seeds the first section as active before
    // the URL-driven scroll has settled. If the URL carries
    // `#/page#year-trends`, the user expects the TOC to show "Year
    // trends" as active immediately, not whichever section happens to
    // be at the top.
    //
    // This function reads the URL's section (via the router's parseHash)
    // and explicitly marks the matching link with aria-current="location",
    // clearing it on all other links in the same TOC. It runs:
    //   * once on app init (after observers are set up)
    //   * on popstate (back/forward through TOC history)
    //   * on TOC link click (instant feedback before the scroll-driven
    //     observer fires - see the click handler below)
    //
    // The IntersectionObserver continues to run; once the user scrolls,
    // it takes over the active-link tracking naturally (last writer wins
    // for the aria-current attribute).
    function syncActiveFromUrlSection() {
      var section = "";
      if (window.__phsRouter && window.__phsRouter.parseHash) {
        section = window.__phsRouter.parseHash().section || "";
      } else {
        // Defensive fallback: parse the hash. Mirrors
        // parseHash's section-extraction logic but without the rest of
        // the route resolution.
        var h = window.location.hash;
        if (h && h.charAt(1) === "/") {
          var afterPrefix = h.substring(2);
          var idx = afterPrefix.indexOf("#");
          if (idx >= 0) {
            section = decodeURIComponent(afterPrefix.substring(idx + 1));
          }
        }
      }
      if (!section) return;
      markActiveInEveryToc(section);
    }

    // Mark the link with `data-target-id === sectionId` active and
    // clear the others, on every TOC in the document. Multiple TOCs is
    // rare but the contract is "one active link per TOC at most".
    function markActiveInEveryToc(sectionId) {
      document.querySelectorAll(".phs-toc").forEach(function (aside) {
        var match = aside.querySelector(
          '.phs-toc__link[data-target-id="' +
            (window.CSS && CSS.escape
              ? CSS.escape(sectionId)
              : sectionId.replace(/"/g, '\\"')) +
            '"]',
        );
        if (!match) return;
        aside.querySelectorAll(".phs-toc__link").forEach(function (l) {
          if (l === match) {
            l.setAttribute("aria-current", "location");
          } else {
            l.removeAttribute("aria-current");
          }
        });
      });
    }

    // Browser back/forward through TOC history: the URL section changes
    // but Shiny does not re-navigate (same page). Sync the active link
    // so the TOC stays in lock-step with the URL.
    window.addEventListener("popstate", function () {
      syncActiveFromUrlSection();
    });

    // ---------------------------------------------------------------------------
    // 5. Breakpoint sync: reset to closed on transition into narrow
    // ---------------------------------------------------------------------------
    // The disclosure pattern's state ([hidden] on the nav,
    // aria-expanded on the toggle) only matters at narrow widths - at
    // wide widths CSS force-shows the nav regardless. The contract:
    // every time we cross into narrow, reset to closed so the user's
    // narrow-viewport accordion always starts collapsed. Each TOC's own
    // narrow threshold comes from the page grid (`wideAt()`), so a page
    // with a filter sidebar only closes at the wider of the two queries.
    //
    // Transition into wide is a no-op for the state: the user can
    // leave the accordion open or closed; CSS shows the nav either way.
    // But we don't proactively "open" it on wide either - that keeps
    // the narrow state predictable when they resize back.
    function listenFor(threshold) {
      var query = WIDE_QUERIES[threshold];
      var handler = function (e) {
        if (e && e.matches) return;
        document.querySelectorAll(".phs-toc").forEach(function (aside) {
          if (wideAt(aside) === threshold) closeAccordion(aside);
        });
      };
      if (typeof query.addEventListener === "function") {
        query.addEventListener("change", handler);
      } else if (typeof query.addListener === "function") {
        // Safari < 14 fallback.
        query.addListener(handler);
      }
    }
    listenFor("992");
    listenFor("1400");

    // ---------------------------------------------------------------------------
    // Bootstrap
    // ---------------------------------------------------------------------------
    function initAllTOCs(root) {
      var scope = root || document;
      scope.querySelectorAll(".phs-toc").forEach(initObserver);
      // Sync the active link from the URL section after observers are
      // set up. This overrides the observer's "seed first section as
      // active" so a URL like '#/page#year-trends' arrives with the
      // matching TOC link already highlighted, regardless of how long
      // the page takes to scroll into position.
      syncActiveFromUrlSection();
    }

    if (typeof $ !== "undefined") {
      $(document).on("shiny:connected", function () {
        initAllTOCs();
      });
      $(document).on("shiny:value", function () {
        // Defer one rAF tick so newly-inserted DOM is in place.
        window.requestAnimationFrame(function () {
          initAllTOCs();
        });
      });
    } else {
      if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", function () {
          initAllTOCs();
        });
      } else {
        initAllTOCs();
      }
    }
  } catch (_phs_err) {
    if (window.console && console.error) {
      console.error("[phsshiny:phs-toc] init failed:", _phs_err);
    }
  }
})();
