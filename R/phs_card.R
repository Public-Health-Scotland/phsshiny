# Internal card helper - narrows the bslib::card() override surface.
#
# bslib::card() produces a `<div class="card">` with internal
# `.card-header` / `.card-body` / `.card-footer` children. PHS overrides
# of those internals (overflow, padding, borders) would have to fight
# bslib's defaults via `!important` because the selectors competed at the
# same specificity level. However, `phs_card_internal()` appends a 
# `phs-card` class to the bslib output so our SCSS can target 
# `.phs-card .card-header` (specificity 0,2,0) and beat bslib's 
# `.card .card-header` (specificity 0,2,0 too, but tie goes to the later 
# author rule - and we ship after bslib in `phsshiny.scss`).
# Variant classes (`phs-card--chart`, `phs-card--table`) let SCSS scope
# rules to the right card type without re-introducing the `.phs-chart-*`
# / `.phs-table-*` selector noise.


#' Build a PHS-scoped bslib card
#'
#' @description
#' Thin wrapper around \code{bslib::card()} that appends a
#' \code{phs-card} class (and optionally a variant modifier) to the
#' resulting element. Use this in preference to a direct
#' \code{bslib::card(...)} call so PHS-specific SCSS overrides have a
#' stable, narrower hook than the bare \code{.card} bslib selector.
#'
#' @param variant Optional character. Variant modifier appended as
#'   \code{phs-card--<variant>} (e.g. \code{"chart"}, \code{"table"}).
#' @param ... Arguments forwarded to \code{bslib::card()}.
#'
#' @return The bslib card element with the PHS scope class added.
#' @keywords internal
phs_card_internal <- function(..., variant = NULL) {
  card <- bslib::card(...)
  classes <- "phs-card"
  if (!is.null(variant) && nzchar(variant)) {
    classes <- c(classes, paste0("phs-card--", variant))
  }
  htmltools::tagAppendAttributes(card, class = paste(classes, collapse = " "))
}
