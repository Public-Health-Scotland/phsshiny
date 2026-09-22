# PHS Shiny Development Toolkit

A comprehensive development toolkit to simplify and standardise Shiny
application development and delivery. This package works from the
foundations, providing PHS theming across reusable components to full
app templates, with compliance features, performance optimisation, and
more.

## Extending the package

[`phs_custom()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_custom.md)
is the supported way to add UI or server logic the descriptors do not
cover. The
[`materialise()`](https://code.publichealthscotland.scot/phsshiny/reference/materialise.md)
function converts descriptors into Shiny output and is internal by
design, this is so that the rendering layer can be updated and make
changes without breaking apps.
