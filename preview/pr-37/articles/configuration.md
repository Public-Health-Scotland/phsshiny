# Configuration

## How configuration is layered

phsshiny reads configuration in two layers, and the second overrides the
first.

The first layer is the package’s own defaults, held in
`inst/config/default-config.yml`. Every key phsshiny understands has a
default there, so an app that sets nothing still works.

``` yaml
default:
  app:
    banner:
      enabled: false
```

The second layer is the app’s own configuration, passed as `config =` to
[`phs_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_app.md),
[`phs_publication()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_publication.md),
or
[`phs_data_explorer()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_explorer.md).
It can be a plain named list or the path to a yaml file. Only the keys
it sets change, and every key it leaves out keeps the package default.

``` r
app <- phs_publication(
  title = "My publication",
  config = list(
    app = list(banner = list(enabled = TRUE, type = "beta"))
  )
)
```

A yaml file puts its settings under a `default` section, in the same
shape as the package’s own file. That section is the only part of the
file phsshiny reads, so a file whose settings are not inside it changes
nothing.

``` yaml
default:
  app:
    banner:
      enabled: true
      type: beta
```

## Reading and changing values

[`phs_config_get()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_get.md)
reads a single key by its dotted path, such as `"app.banner.type"`.

``` r
phs_config_get("app.banner.type")
```

Called without a `default` argument, an unknown key is treated as a typo
rather than a silent gap. The error names the nearest real key, so the
fix is usually one character.

``` r
phs_config_get("app.baner.enabled")
#> Error: Configuration key 'app.baner.enabled' does not exist. Did you mean 'app.banner.enabled'?
```

Pass `default` when the key is one your own configuration may or may not
define, and a missing key should quietly fall back rather than error.

``` r
phs_config_get("app.banner.type", default = "test")
```

[`phs_config_set()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_config_set.md)
changes a value in the currently loaded configuration at runtime, which
is mostly useful for tests and interactive exploration rather than app
code.

``` r
phs_config_set("app.banner.type", "beta")
```

## Every key

The table below is generated from the comments in
`inst/config/default-config.yml` itself, so it cannot drift out of step
with the file. To add or change a default, edit the yaml and its comment
together. This article and its test both read the same file.

| Key                                                  | Default                                                                      | What it does                                                                                                                                                                                                                      |
|:-----------------------------------------------------|:-----------------------------------------------------------------------------|:----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| app.banner.enabled                                   | false                                                                        | Show the banner. A banner passed directly to an app builder overrides this.                                                                                                                                                       |
| app.banner.type                                      | test                                                                         | One of test, prerelease, beta, development, custom. Chooses the banner’s wording and icon.                                                                                                                                        |
| app.banner.message                                   | null                                                                         | Replaces the default wording for the type. null keeps the default.                                                                                                                                                                |
| app.banner.dismissible                               | false                                                                        | Adds a close button. The choice does not persist across sessions.                                                                                                                                                                 |
| compliance.accessibility_statement.enabled           | true                                                                         | Adds the accessibility statement page to the About dropdown. Read by build_app_core() (R/build_app_core.R).                                                                                                                       |
| compliance.accessibility_statement.contact_email     | <phs.otherformats@phs.scot>                                                  | Contact address shown on the accessibility statement page. Read by compliance_accessibility_page() (R/compliance_pages.R).                                                                                                        |
| compliance.accessibility_statement.compliance_status | TBC                                                                          | How compliant the app is with WCAG 2.2 AA, e.g. “fully” or “partially”. Shown on the accessibility statement page by compliance_accessibility_page() (R/compliance_pages.R).                                                      |
| compliance.privacy_notice.enabled                    | true                                                                         | Adds the privacy notice page to the About dropdown. Read by build_app_core() (R/build_app_core.R) and the footer’s Privacy link (R/components_footer.R).                                                                          |
| compliance.cookies.enabled                           | true                                                                         | Adds the cookies page to the About dropdown. Read by build_app_core() (R/build_app_core.R) and the footer’s Cookies link (R/components_footer.R).                                                                                 |
| compliance.terms_and_conditions.enabled              | true                                                                         | Adds the terms and conditions page to the About dropdown. Read by build_app_core() (R/build_app_core.R) and the footer’s Terms and Conditions link (R/components_footer.R).                                                       |
| compliance.contact.enabled                           | true                                                                         | Adds the contact page to the About dropdown. Read by build_app_core() (R/build_app_core.R) and the footer’s Contact link (R/components_footer.R).                                                                                 |
| compliance.about_app.enabled                         | true                                                                         | Adds the “about this app” page (release history) to the About dropdown, and lets the footer’s version badge link to it. Read by build_app_core() (R/build_app_core.R) and components_footer.R.                                    |
| compliance.about_data.enabled                        | true                                                                         | Adds the “about this data” page (data update history) to the About dropdown, when there is data history to show. Read by build_app_core() (R/build_app_core.R).                                                                   |
| compliance.about_statistics.enabled                  | false                                                                        | Adds the “about the statistics” page to the About dropdown. Read by build_app_core() (R/build_app_core.R).                                                                                                                        |
| data.contract_level                                  | report                                                                       | How strictly a mismatch between a dataset and its contract is treated. “report” tells the developer and lets the app carry on. “block” stops with an error naming the dataset. See contract_level() in R/utils_contract_policy.R. |
| data.process_cache_mb                                | 256                                                                          | Upper bound, in megabytes, on data held in the process-wide store that read_declared_data() fills. Read once when the store is created.                                                                                           |
| footer.show_app_version                              | true                                                                         | Shows the app’s version badge next to its title in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                             |
| footer.publichealthscotland_url                      | <https://publichealthscotland.scot>                                          | Destination of the PHS website link in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                         |
| footer.ogl_license_url                               | <https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/> | Destination of the Open Government Licence link in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                             |
| footer.social_media.enabled                          | true                                                                         | Shows the row of social media icons in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                         |
| footer.social_media.links.linkedin                   | <https://www.linkedin.com/company/public-health-scotland>                    | Destination of the LinkedIn icon in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                            |
| footer.social_media.links.facebook                   | <https://www.facebook.com/publichealthscotland>                              | Destination of the Facebook icon in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                            |
| footer.social_media.links.instagram                  | <https://www.instagram.com/publichealthscotland>                             | Destination of the Instagram icon in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                           |
| footer.social_media.links.youtube                    | <https://www.youtube.com/@publichealthscotland>                              | Destination of the YouTube icon in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                             |
| footer.social_media.links.github                     | <https://github.com/Public-Health-Scotland>                                  | Destination of the GitHub icon in the footer. Read by phs_footer_internal() (R/components_footer.R).                                                                                                                              |
