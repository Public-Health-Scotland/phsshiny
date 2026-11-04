# Theme Mode Functions

Functions for managing light, dark, and auto (device preference) mode.
Auto mode follows the device's prefers-color-scheme, while Light and
Dark force an explicit theme.

## Minimal requirements

Theme mode will be enabled by default in application templates with
(`theme_mode = TRUE`). No server code is required: the selector appears
in the 'More' dropdown, the user's choice is stored in the browser, and
standard images (navbar logo `phs-logo.svg`, footer OGL logo
`ogl-logo.svg`) switch to their `-white` variants in dark mode
automatically. To disable the selector, set `theme_mode = FALSE`.
