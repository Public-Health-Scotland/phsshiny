# Contributing to phsshiny

Thanks for checking out phsshiny and potentially being interested in
contributing to it. This package covers a lot, from branding and
accessibility to data handling and policy. This will benefit from many
kinds of skill that will only be possible through collaboration. This
page records how the repository is run, so that contributions stay
consistent and the reasoning behind each rule is easy to find. Guidance
related to the package, including content for developers of the package,
lives on the [repository
site](https://code.publichealthscotland.scot/phsshiny).

Everything here can be improved, from the documentation, the way a
function works, even a rule about how to contribute. If it gets in the
way or could be improved, **open an issue**.

## Branches

As of writing, the package is not yet at its first stable release. Until
version 0.1.0 is tagged, `main` is considered an in-development branch.
Every pull request targets `main`, and every merge lands there. This
keeps installation simple for people trying the package, who only need
to install from `main` without knowing anything about branches.

From 0.1.0 onwards, `main` holds only released code, with:

- `develop` branching from `main` where feature and fix branches merge
  first
- `release/x.y.z` branches are cut from `develop` when a release is
  ready, and merge into `main` through a pull request that carries a
  version label (see below). That pull request is where the release type
  is decided and reviewed.
- Hotfixes to a release branch from `main` and merge back into both
  `main` and `develop`.

Name working branches by purpose:

- `feature/short-description`
- `fix/short-description`
- `docs/short-description`
- `chore/short-description`

Start a branch from the branch it will merge into. When starting from a
remote branch, push it once with `git push -u origin <branch>` so it
tracks its own name rather than the branch it was cut from.

## Versions and releases

Version numbers aren’t managed by hand. A workflow bumps the version
after every merge into `main` or `develop`, updating `DESCRIPTION` and
regenerating `inst/brand/_brand.yml` ensuring the two never disagree.
The logic is recorded at the top of
`.github/workflows/version-bump.yaml`.

The merged pull request’s label chooses the bump:

| Label            | Effect                         | Use it for                                        |
|------------------|--------------------------------|---------------------------------------------------|
| none             | development bump, `x.y.z.9001` | ordinary merges                                   |
| `version: patch` | `x.y.z` to `x.y.(z+1)`         | fixes only                                        |
| `version: minor` | `x.y.z` to `x.(y+1).0`         | new features, or any breaking change before 1.0.0 |
| `version: major` | `x.y.z` to `(x+1).0.0`         | breaking changes once past 1.0.0                  |

A patch, minor or major bump also creates a git tag and a GitHub
release. Merges into `develop` always take a development bump, and the
bump commit is authored by the GitHub Actions bot.

`NEWS.md` is maintained from 0.1.0 onwards. Write entries under the
heading `# phsshiny (development version)` without knowing the next
number. The release bump renames that heading to the released version
and uses the section as the GitHub release notes, then the next
development bump adds a fresh development heading on top.

## Dependency versions

Every version floor in `DESCRIPTION` names a version of that dependency
the package has actually been run against, not a guess at the oldest
version that might happen to work. Raising a floor is a normal part of a
change that relies on behaviour a newer release of that dependency
added, and the pull request that raises it should say what that
behaviour is. A dependency listed with no floor at all has not been
tested against an older release.

## Pull requests

- Keep each pull request to one purpose - unrelated fixes go in their
  own branch.
- Describe what changed and why in the pull request body, using the
  templates provided. If the change alters what app authors write, say
  what they need to change.
- One approving review is required. Resolve every review thread before
  merging.
- Every commit is authored by the person who made it.
- Run `devtools::test()` and, after `devtools::load_all()`,
  `lintr::lint_package()` before opening the pull request. CI runs both,
  plus `R CMD check` on the current and previous R release across Linux,
  macOS and Windows.
- Regenerate help files with `devtools::document()` only when a function
  signature or its roxygen comment changed. Discard regeneration churn
  in files you did not touch.

## Issues

Open an issue for bugs, proposals and documentation gaps. The issue
forms apply the `bug`, `enhancement` and `documentation` labels for you.
Questions about using the package go to
[Discussions](https://github.com/Public-Health-Scotland/phsshiny/discussions),
so issues stay for work that needs doing. For a bug, include the package
version, a small example that shows the problem, and what you expected
instead. For a proposal, describe the need before the solution.

Pull requests that fix an issue should say so in the body with
`Fixes #123`, so the issue closes on merge.

## Style

Layout is owned by styler and everything else by lintr, so the two never
disagree. `styler::style_pkg()` decides indentation and spacing, and the
indentation check in lintr is switched off. `.lintr` keeps lines to 100
characters, `snake_case` names, and S3 methods named `generic.class`.

Files styler does not cover, which are markdown, YAML, SCSS, JavaScript
and CSS, are formatted by Prettier using `.prettierrc.yaml`. Prose is
left as written, never reflowed. `.editorconfig` sets the basics for
every file as you type: two-space indents, line-feed endings, a final
newline and no trailing whitespace.

Generated files are never formatted or edited by hand. Help files in
`man/` come from roxygen, `README.md` is knitted from `README.Rmd`, and
the site is built by pkgdown. Regenerate them instead.

A pre-commit hook in `.githooks/` runs styler and Prettier on the files
in each commit automatically. Enable it once per clone:

``` sh
git config core.hooksPath .githooks
```

styler needs `Rscript` on your path and the styler package installed.
Prettier needs Node, which provides `npx`. Either one missing is skipped
with a message rather than blocking the commit. Skip the hook for one
commit with `git commit --no-verify`.

Before linting, load the package so lintr can see internal functions,
otherwise it reports every recently added function as undefined:

``` r
devtools::load_all()
lintr::lint_package()
```

Comments and documentation are written for someone who is not an active
programmer. Explain a technical term the first time it appears, say why
a decision was made rather than what the code does, and describe only
the current behaviour. Avoid capitals for emphasis, semi-colons, and
notes about history or earlier approaches.

## Tests

Tests use testthat edition 3 and live in `tests/testthat/`. New
behaviour gets its own test file named for the feature, such as
`test-phs_text_links.R`. Test comments say what behaviour is protected
and why it matters. Two files are structural guards rather than
behaviour tests: `test-modular-audit.R` and `test-phs_dev_mode.R`. Read
them before raising any budget they enforce.

## Documentation

Public functions carry roxygen comments with an example. Longer guidance
goes in a vignette. `_pkgdown.yml` lists every exported function under a
heading, so add new exports there. The site rebuilds on every merge to
`main`.

### Previews on pull requests

Every pull request (PR) gets its own copy of the documentation site,
built from the branch and published at
`https://code.publichealthscotland.scot/phsshiny/preview/pr-<number>/`.
A link will be posted to the PR when it’s deployed. Just like the main
site, the preview is public, so reviewers who do not use GitHub can read
it too. The copy is rebuilt on every push and deleted when the PR
closes.

The preview marks what the PR changes, compared with the site as
currently published:

- A “Changes in this pull request” link in the navigation bar opens a
  summary of pages added, changed and removed.
- Navigation and sidebar links to added pages carry a green dot, and to
  changed pages an amber dot. The home, reference and articles index
  pages carry dots on their content links too.
- Added and changed pages open with a banner saying so.
- Changed pages have a “Show changes” button. Added text is highlighted
  and underlined, removed text is struck through. The button swaps back
  to the plain page.

Pages are compared on their words, so markup, the version number and the
footer never count. Expect a few pages to be flagged for small reasons:
the reference index changes whenever a function is added, and articles
that run code can differ in their output between builds. Treat the marks
as a guide to where to look, not as a review in themselves. Nothing from
the preview is ever published to the live site.

If a preview looks wrong, close and reopen the pull request to rebuild
it from scratch. If a preview folder is left behind, delete it from the
`preview/` folder on the `gh-pages` branch. The marking logic lives in
`.github/scripts/preview_changes.py`.
