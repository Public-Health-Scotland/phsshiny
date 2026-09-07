#!/usr/bin/env python3
"""Markup what's changed in a pull request (PR) with documentation changes

The preview workflow builds the site for a PR and publishes it under a
preview folder. This script runs between the build and the publish step.
It compares the fresh build with the site currently published and
annotates the fresh build in place, so a reviewer can see at a glance what
the pull request touches:

- Every page gets a link in the navigation bar to a summary page listing
  the pages added, changed and removed.
- Navigation links to added or changed pages carry a coloured dot.
- Added and changed pages open with a banner saying so.
- Changed pages carry a "Show changes" button that swaps the content for a
  marked-up copy, with added text highlighted and removed text struck
  through.

Only the main content column of each page is compared, so the version
number in the navigation bar and the footer never count as a change.
Comparison is on the words of the page, so a change to markup alone does
not count either.

Usage:
    preview_changes.py --new docs --baseline baseline --pr 42

The baseline is a checkout of the branch the site is published from. Its
own preview folders are ignored.
"""

import argparse
import posixpath
import re
import sys
from pathlib import Path

from lxml import etree, html
from lxml.html.diff import htmldiff

# Folders inside a site that are never pages worth comparing.
SKIP_PREFIXES = ("preview/", "deps/")

# Pages whose main content is itself a list of links to other pages, so
# their content links deserve dots as much as navigation links do.
INDEX_PAGES = ("index.html", "reference/index.html", "articles/index.html")

SUMMARY_PAGE = "preview-changes.html"

STYLE = """
<style>
  /* Preview-only chrome. None of this exists on the published site. */
  .preview-dot {
    display: inline-block; width: 0.6em; height: 0.6em; border-radius: 50%;
    margin-left: 0.35em; vertical-align: middle;
  }
  .preview-dot-added { background: #1a7f37; }
  .preview-dot-changed { background: #d29922; }
  .preview-banner {
    border-left: 4px solid; padding: 0.6rem 1rem; margin: 0 0 1.25rem 0;
    border-radius: 0.25rem; display: flex; gap: 1rem; align-items: center;
    flex-wrap: wrap;
  }
  .preview-banner-added { border-color: #1a7f37; background: #e9f5ec; }
  .preview-banner-changed { border-color: #d29922; background: #fbf3e0; }
  .preview-banner button {
    font: inherit; padding: 0.25rem 0.75rem; border-radius: 0.25rem;
    border: 1px solid currentColor; background: white; cursor: pointer;
  }
  .preview-banner button[aria-pressed="true"] { background: #333; color: white; }
  #main-diff ins { background: #d3f2dc; text-decoration: underline; }
  #main-diff del { background: #fadada; text-decoration: line-through; }
  .preview-summary li { margin-bottom: 0.35rem; }
  .preview-visually-hidden {
    position: absolute; width: 1px; height: 1px; overflow: hidden;
    clip: rect(0 0 0 0); white-space: nowrap;
  }
</style>
"""

SCRIPT = """
<script>
  // Swap the page content for the marked-up copy and back.
  document.addEventListener("click", function (event) {
    var button = event.target.closest("[data-preview-toggle]");
    if (!button) return;
    var plain = document.getElementById("main");
    var diff = document.getElementById("main-diff");
    if (!plain || !diff) return;
    var showing = !diff.hidden;
    diff.hidden = showing;
    plain.hidden = !showing;
  });
</script>
"""


def site_pages(root):
    """Relative paths of every page in a site, skipping folders that are not pages."""
    pages = []
    for path in root.rglob("*.html"):
        rel = path.relative_to(root).as_posix()
        if rel.startswith(SKIP_PREFIXES):
            continue
        pages.append(rel)
    return sorted(pages)


def parse(path):
    return html.parse(str(path)).getroot()


def main_element(tree):
    found = tree.xpath("//main[@id='main']")
    return found[0] if found else None


def words(element):
    """The words of an element, so whitespace and markup differences do not count."""
    return element.text_content().split()


def classify(new_root, base_root):
    """Sort every page into added, changed, removed or unchanged."""
    new_pages = set(site_pages(new_root))
    base_pages = set(site_pages(base_root))
    status = {}
    for rel in sorted(new_pages):
        if rel not in base_pages:
            status[rel] = "added"
            continue
        new_main = main_element(parse(new_root / rel))
        base_main = main_element(parse(base_root / rel))
        if new_main is None or base_main is None:
            status[rel] = "unchanged"
        elif words(new_main) != words(base_main):
            status[rel] = "changed"
        else:
            status[rel] = "unchanged"
    removed = sorted(base_pages - new_pages)
    return status, removed


def drop_noise_marks(element):
    """Remove marks that carry no visible change.

    Empty marks come from markup-only differences. Marks whose text starts
    with "Link:" are the diff library reporting that a link's address
    changed while its text did not. The source link on every reference
    page does exactly that between a preview build and the published site,
    because it points at the branch the build came from, so those marks
    would appear on every changed reference page and mean nothing.
    """
    for mark in element.xpath(".//ins | .//del"):
        text = mark.text_content().strip()
        if not text or text.startswith("Link:"):
            # drop_tree removes the mark and its contents but keeps any
            # text that follows it, so the surrounding sentence survives.
            mark.drop_tree()


def build_diff_main(new_main, base_main):
    """A copy of the page content with additions and deletions marked."""
    marked = htmldiff(
        html.tostring(base_main, encoding="unicode"),
        html.tostring(new_main, encoding="unicode"),
    )
    element = html.fromstring(marked)
    drop_noise_marks(element)
    element.set("id", "main-diff")
    element.set("hidden", "hidden")
    return element


def page_title(tree, rel):
    title = tree.xpath("//title")
    text = title[0].text_content().strip() if title else rel
    # pkgdown titles end with the site name, which adds nothing in a list.
    return re.sub(r"\s+[•·-]\s+phsshiny.*$", "", text) or rel


def relative_href(from_rel, to_rel):
    """A link from one page to another, as the browser will resolve it."""
    return posixpath.relpath(to_rel, posixpath.dirname(from_rel) or ".")


def resolve_href(from_rel, href):
    """The site path a link on a page points at, or None for external links."""
    if re.match(r"^[a-z]+:", href) or href.startswith("#") or href.startswith("//"):
        return None
    href = href.split("#", 1)[0].split("?", 1)[0]
    if not href:
        return None
    joined = posixpath.normpath(posixpath.join(posixpath.dirname(from_rel), href))
    if joined.endswith("/") or joined == ".":
        joined = posixpath.join(joined, "index.html")
    return joined


def add_navigation_dots(tree, rel, status):
    """Mark navigation and sidebar links that lead to added or changed pages."""
    query = "//nav//a[@href] | //aside//a[@href]"
    if rel in INDEX_PAGES:
        query += " | //main//a[@href]"
    for link in tree.xpath(query):
        target = resolve_href(rel, link.get("href"))
        state = status.get(target)
        if state not in ("added", "changed"):
            continue
        dot = html.Element("span")
        dot.set("class", f"preview-dot preview-dot-{state}")
        dot.set("title", f"Page {state} in this pull request")
        hidden = html.Element("span")
        hidden.set("class", "preview-visually-hidden")
        hidden.text = f" ({state} in this pull request)"
        dot.append(hidden)
        link.append(dot)


def add_summary_link(tree, rel, count):
    """A navigation bar entry pointing at the summary page."""
    for nav in tree.xpath("//ul[contains(@class, 'navbar-nav')]")[:1]:
        if nav.xpath(f".//a[contains(@href, '{SUMMARY_PAGE}')]"):
            return
        item = html.Element("li")
        item.set("class", "nav-item")
        link = etree.SubElement(item, "a")
        link.set("class", "nav-link")
        link.set("href", relative_href(rel, SUMMARY_PAGE))
        link.text = f"Changes in this pull request ({count})"
        nav.append(item)


def add_banner(main, state, pr, showing_changes=False):
    """A banner at the top of the content column.

    The marked copy gets its own banner, because the plain content and its
    banner are hidden while the marked copy is showing.
    """
    banner = html.Element("div")
    banner.set("class", f"preview-banner preview-banner-{state}")
    banner.set("role", "note")
    text = etree.SubElement(banner, "span")
    if state == "added":
        text.text = f"This page is new in pull request #{pr}."
    else:
        text.text = f"This page is changed by pull request #{pr}."
        button = etree.SubElement(banner, "button")
        button.set("type", "button")
        button.set("data-preview-toggle", "")
        button.set("aria-pressed", "true" if showing_changes else "false")
        button.text = "Hide changes" if showing_changes else "Show changes"
    main.insert(0, banner)


def is_page(tree):
    """A full page has a head and a body. Fragments copied beside articles do not."""
    return tree is not None and bool(tree.xpath("//head")) and bool(tree.xpath("//body"))


def inject_assets(tree):
    tree.xpath("//head")[0].append(html.fromstring(STYLE))
    tree.xpath("//body")[0].append(html.fromstring(SCRIPT))


def write(tree, path):
    path.write_text(html.tostring(tree, encoding="unicode", doctype="<!DOCTYPE html>"), encoding="utf-8")


def build_summary_page(new_root, status, removed, pr, titles):
    """Reuse the home page as a shell so the summary matches the site."""
    tree = parse(new_root / "index.html")
    main = main_element(tree)
    for child in list(main):
        main.remove(child)
    header = etree.SubElement(main, "div")
    header.set("class", "page-header")
    heading = etree.SubElement(header, "h1")
    heading.text = f"Changes in pull request #{pr}"
    intro = etree.SubElement(main, "p")
    intro.text = (
        "Pages are compared on their words with the site as currently published. "
        "Changed pages carry a button to show added and removed text."
    )
    groups = [
        ("Added pages", [p for p, s in status.items() if s == "added"]),
        ("Changed pages", [p for p, s in status.items() if s == "changed"]),
        ("Removed pages", removed),
    ]
    for label, pages in groups:
        h2 = etree.SubElement(main, "h2")
        h2.text = f"{label} ({len(pages)})"
        if not pages:
            p = etree.SubElement(main, "p")
            p.text = "None."
            continue
        ul = etree.SubElement(main, "ul")
        ul.set("class", "preview-summary")
        for rel in pages:
            li = etree.SubElement(ul, "li")
            if label == "Removed pages":
                li.text = rel
            else:
                a = etree.SubElement(li, "a")
                a.set("href", relative_href(SUMMARY_PAGE, rel))
                a.text = titles.get(rel, rel)
                small = etree.SubElement(li, "small")
                small.text = f"  {rel}"
    title = tree.xpath("//title")
    if title:
        title[0].text = f"Changes in pull request #{pr}"
    return tree


def annotate(new_root, base_root, pr):
    status, removed = classify(new_root, base_root)
    affected = {p: s for p, s in status.items() if s != "unchanged"}
    count = len(affected) + len(removed)
    titles = {}

    for rel in status:
        tree = parse(new_root / rel)
        if not is_page(tree):
            # Leave fragments exactly as built. Rewriting them would wrap
            # them in a document they are not meant to be.
            continue
        titles[rel] = page_title(tree, rel)
        main = main_element(tree)
        state = status[rel]
        if main is not None and state == "changed":
            base_main = main_element(parse(base_root / rel))
            diff_main = build_diff_main(main, base_main)
            main.addnext(diff_main)
            add_banner(diff_main, state, pr, showing_changes=True)
        if main is not None and state in ("added", "changed"):
            add_banner(main, state, pr)
        add_navigation_dots(tree, rel, status)
        add_summary_link(tree, rel, count)
        inject_assets(tree)
        write(tree, new_root / rel)

    summary = build_summary_page(new_root, status, removed, pr, titles)
    add_summary_link(summary, SUMMARY_PAGE, count)
    inject_assets(summary)
    write(summary, new_root / SUMMARY_PAGE)

    return status, removed


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--new", required=True, help="folder holding the fresh build")
    parser.add_argument("--baseline", required=True, help="checkout of the published site")
    parser.add_argument("--pr", required=True, help="pull request number")
    args = parser.parse_args()

    status, removed = annotate(Path(args.new), Path(args.baseline), args.pr)
    added = sum(1 for s in status.values() if s == "added")
    changed = sum(1 for s in status.values() if s == "changed")
    print(f"added {added}, changed {changed}, removed {len(removed)}, "
          f"unchanged {len(status) - added - changed}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
