# Packaged fonts

The package carries the faces an application sets its pages in, rather than fetching them from a font service while a page is built. Areas within the wider organisation may have no route out to the internet, and a fetch at build time fails the whole application rather than just the typeface, so the reader would see an error page instead of a page in a different font.

## What is here

| File | Family | Version | Weight axis |
|------|--------|---------|-------------|
| `source-sans-3-variable.woff2` | Source Sans 3 | 3.052 | 200 to 900 |
| `source-code-pro-variable.woff2` | Source Code Pro | 1.026 | 200 to 900 |

Both are variable fonts, which means one file covers the whole range of weights rather than needing a separate file per weight. `phs-fonts.css` declares each one across that range, so the regular, semibold and bold text on a page all come out of the same file.

Each file is the Latin subset, which is what Google Fonts serves for the character ranges these applications use. Cyrillic, Greek and Vietnamese are not carried.

## Where they came from

Both files were taken from the Google Fonts service, which builds and hosts the subsets:

- Source Sans 3, Latin subset, from `https://fonts.googleapis.com/css2?family=Source+Sans+3:wght@200..900&display=swap`
- Source Code Pro, Latin subset, from `https://fonts.googleapis.com/css2?family=Source+Code+Pro:wght@200..900&display=swap`

The upstream projects are [adobe-fonts/source-sans](https://github.com/adobe-fonts/source-sans) and [adobe-fonts/source-code-pro](https://github.com/adobe-fonts/source-code-pro).

## Licence

Both families are published by Adobe under the SIL Open Font License version 1.1, which allows the files to be bundled inside other software as long as the licence travels with them. The full text, with the copyright notice from each family, is in `OFL.txt` beside the files.

Neither family is sold on its own here, and neither is renamed, which are the two things the licence asks of anyone redistributing them.
