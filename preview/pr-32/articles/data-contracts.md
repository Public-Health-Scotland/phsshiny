# Data contracts - describing and checking pipeline data

This article is for anyone who builds or maintains a pipeline (the
script or workflow that produces a dataset), rather than the Shiny app
that later reads it. Nothing here needs an app to exist first. A
contract can be written, filled in, and checked against a file on disk
before any Shiny code is written at all.

## What a contract is

A data contract is a short, written description of a dataset. It states
what columns the dataset has, what a single row represents, the smallest
geographical area the data may be shown at, and whether disclosure
control (adjusting or withholding values so no individual can be
identified from published figures) has been applied to it. A contract
holds none of the data itself, only its shape.

The question a contract answers is whether a dataset still looks like
what everyone expects it to look like. A pipeline writes a contract
once, alongside the dataset it describes. Anyone reading that dataset
afterwards, whether that is a Shiny app, a later stage of the same
pipeline, or a person opening the file by hand, can check it against the
same contract without needing to ask the pipeline’s author anything
first.

This matters most at the boundary between two pieces of work built by
different people, or by the same person at different times. A column
quietly disappearing, a health board name changing from a code to a full
name, or a count that used to be rounded arriving unrounded, are all
changes a contract makes visible, rather than something a reader has to
notice by eye.

A contract is assembled from a handful of building blocks:

- [`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
  describes the whole product
- [`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md)
  describes a single column
- [`phs_disclosure_control()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_disclosure_control.md)
  records the disclosure control statement
- [`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md)
  records a product’s official statistics status
- [`phs_data_source()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_source.md)
  records where the data came from (optional)
- [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md)
  notes a standardised description (optional)

Most contracts are never typed out using these building blocks directly.
The rest of this article follows the practical route instead, starting
from a dataset that already exists.

## Drafting a contract from data you already have

Writing every column out by hand repeats work a computer can already do,
so
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md)
takes a data frame and creates the starting-point, a contract file to
sit beside it. Each column’s type, and whether it allows a missing
value, is read straight from the values the column holds. A grain (the
column or columns that together identify a single row, the general term
for this is a primary key) is proposed too, by looking for the smallest
set of columns with no duplicate combination of values. That proposal is
written as a real answer rather than left blank, since it is often
right, but it carries a comment above it saying it was inferred rather
than confirmed, so it gets checked against what one row of the product
actually represents.

``` r
library(phsshiny)

admissions <- data.frame(
  year       = c(2021L, 2021L, 2022L, 2022L),
  hb_name    = c("NHS A", "NHS B",
                 "NHS A", "NHS B"),
  admissions = c(1050L, 1050L, 1102L, 1401L)
)

draft_data_contract(admissions, "admissions.contract.yml")
```

Two questions in the written file are left blank rather than answered
with a guess: the smallest geographical area the data may be shown at,
and whether disclosure control has been applied. Neither can be worked
out from the data on its own.

- **Smallest geography** is a rule about how the finished product may be
  presented, not something to infer from values
- **Disclosure control** is a flag on where this has been applied and is
  a decision a person made, not a fact the numbers carry with them.

A column’s type can come back blank too, when every row it has is
missing. R still has to store such a column as something, most often a
logical vector, but that is an effect of the column holding nothing, not
a fact about what it is meant to hold, so it is left for a person to
state rather than written as a guess. A column with no rows at all is
not treated this way. Its storage type was fixed when the column was
created, and that declared type is written as normal.

Each blank sits under a comment explaining what it is for. Opening
`admissions.contract.yml` in a text editor shows something close to
this.

``` yaml
contract_version: 1
name: admissions
columns:
  year:
    type: integer
    required: yes
    'null': ''
  hb_name:
    type: string
    required: yes
    'null': ''
  admissions:
    type: integer
    required: yes
    'null': ''
# This grain was inferred from the data, by finding the columns with
# no repeated combination of values across the rows. A column can turn
# up unique by chance in one extract rather than because it genuinely
# identifies a row, so check this against what one row of the product
# actually represents before relying on it.
grain:
- year
- hb_name
# The finest geography this product may be shown at, for example "S08"
# for a health board, or a data zone code for the smallest geography
# Scotland publishes. This is about how the product may be shown, not
# which areas the data covers. Answer "not_applicable" if the product
# has no geography.
lowest_geography: ''
# Whether disclosure control (adjusting or withholding values so no
# individual can be identified from published figures) has been
# applied to this product. Set status to one of "applied",
# "not_required" (the data needs no adjustment, for example because
# it holds no small counts), or "not_applicable" (the product is not
# the kind of output disclosure control applies to). When status is
# "applied", also add a method line stating how it was done, for
# example: method: rounding to 5
disclosure_control:
  status: ''
version: 1
```

[`read_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
refuses to load a file with any of these still blank, naming exactly
which one is missing, so a draft cannot be mistaken for a finished
contract until a person has answered them.

## Filling in the two blanks

Read the draft back before answering either, and it is refused, naming
the answer that is missing rather than leaving the problem to surface
somewhere else later.

``` r
read_data_contract("admissions.contract.yml")
#> Error: 'admissions.contract.yml' is missing an answer for
#> 'lowest_geography'. State the finest geography this product may be
#> shown at, or 'not_applicable' if it has none.
```

A blank column type is refused the same way, naming the column as well
as the file. A column that held no values at all is drafted with its
type left blank, because a type read from nothing would be a guess.

``` r
#> Error: 'measures.contract.yml' is missing a type for column
#> 'discharge_date'. A blank type means the column held no values, so its
#> type could not be read from the data. State the type by hand, as one of
#> "integer", "number", "string", "date", "datetime", "boolean" or "gYear".
```

Both blanks are filled in by editing the file. Say the pipeline that
produces `admissions.contract.yml` never publishes anything finer than
health board, and someone has confirmed that small counts are rounded
before the figures are published. The two blank lines become this.

``` yaml
lowest_geography: S08
```

``` yaml
disclosure_control:
  status: applied
  method: rounding to 5
```

Those are the edits a person makes in a text editor. Applied here in
code so this article runs from start to finish, they are the same two
changes.

``` r
draft <- readLines("admissions.contract.yml")
draft <- sub("^lowest_geography: ''$", "lowest_geography: S08", draft)
draft <- sub("^  status: ''$",
             "  status: applied\n  method: rounding to 5", draft)
writeLines(draft, "admissions.contract.yml")
```

With both answered, the file loads without complaint.

``` r
contract <- read_data_contract("admissions.contract.yml")
```

## Building a contract directly, without a draft

Drafting a file and editing it, as above, is the usual route, especially
when the contract describes data someone else produces. An author who
owns both the data and the application sometimes has no file worth
drafting from, or would rather keep the contract as R code alongside the
rest of the pipeline.
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)
and the building blocks named in “What a contract is” above build the
same kind of object
[`read_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
returns, with no intermediate file at all.

``` r
contract <- phs_data_contract(
  name = "admissions",
  columns = list(
    year       = phs_data_column("integer", required = TRUE),
    hb_name    = phs_data_column("string", required = TRUE),
    admissions = phs_data_column("integer", required = TRUE)
  ),
  grain              = c("year", "hb_name"),
  lowest_geography   = "S08",
  disclosure_control = phs_disclosure_control("applied", method = "rounding to 5")
)
```

Everything from here on (checking, publishing, comparing) works the same
regardless of which way the contract was built. See
[`phs_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_contract.md)’s
own help page for every argument each building block accepts.

## Checking a dataset against its contract

Once a contract exists,
[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md)
compares a data frame against it and reports every disagreement it
finds, rather than stopping at the first one. Running it before
publishing a dataset is how a pipeline catches a problem before a reader
does.

``` r
findings <- check_data_contract(admissions, contract)
findings
```

An empty list means the data matches the contract. Each finding
otherwise names the column, a short code for the kind of problem (a
column the contract expects but the data does not have, a value of the
wrong type, a missing value where none is allowed, and so on), and a
sentence describing what was found.

The type check for an `"integer"` column accepts a whole number however
R happens to store it. Summing or averaging a column commonly hands back
R’s other numeric storage type even when every value is whole, and a
contract should not reject that for a reason unrelated to what the
values actually are.

``` r
row <- function(admissions) {
  data.frame(year = 2023L, hb_name = "NHS Lothian", admissions = admissions)
}

# Both pass the "admissions" column, since the values are whole either way.
check_data_contract(row(120L), contract)  # stored as an integer
check_data_contract(row(120), contract)   # stored as a double

# This does not pass, because the value itself is not a whole number.
check_data_contract(row(120.5), contract)
```

### Stopping a pipeline on a mismatch

[`check_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/check_data_contract.md)
only reports what it finds, it never stops a pipeline on its own. A
pipeline author who wants a mismatch to stop the run, rather than let
the pipeline carry on publishing data that has drifted from its
contract, reads the findings back and stops when there are any.

``` r
findings <- check_data_contract(admissions, contract)
if (length(findings) > 0) {
  stop(
    sprintf(
      "admissions does not match its contract (%d problem(s)): %s",
      length(findings),
      paste(vapply(findings, function(f) f$detail, character(1)),
            collapse = "; ")
    ),
    call. = FALSE
  )
}
```

## Publishing a contract, and where the file goes

[`write_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/write_data_contract.md)
saves a contract as the same kind of YAML file (a plain-text,
human-readable format for structured data) that
[`draft_data_contract()`](https://code.publichealthscotland.scot/phsshiny/reference/draft_data_contract.md)
writes, so the two functions round-trip through each other. It is kept
beside the dataset it describes, using the data file’s own name with its
extension replaced, so `admissions.csv` gets `admissions.contract.yml`
next to it.

``` r
write_data_contract(contract, "admissions.contract.yml")
```

A second, machine-readable file can be published alongside it.
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)
writes a sidecar (a companion file kept next to the data, describing its
shape) following the World Wide Web Consortium’s (W3C) Metadata
Vocabulary for Tabular Data, a published standard for describing the
columns of a data file. Because it follows a published standard rather
than a shape this package invented, a tool that has never heard of
phsshiny can still check a data file against it. It is written at the
data file’s own path with `-metadata.json` appended, so `admissions.csv`
gets `admissions.csv-metadata.json` beside it.

``` r
write_contract_metadata(contract, "admissions.csv")
```

Nobody needs to hand-write the sidecar. It is generated from the same
contract that was already filled in, so the two files never say
different things about the same dataset.

## Pointing an app at a contract

An app producer attaches a contract to a dataset by passing it to
[`phs_data()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data.md)
(the function that names a dataset once and says where its rows come
from, described in
[`vignette("content-descriptors")`](https://code.publichealthscotland.scot/phsshiny/articles/content-descriptors.md)),
alongside the file the contract describes.

``` r
adm <- phs_data("Admissions", "data/admissions.parquet", contract = "data/admissions.contract.yml")
```

With no `contract` argument at all, and a file **origin** (where a
declaration’s rows come from, here a file rather than a data frame, a
function, or a pin), a contract file beside the data with the
`.contract.yml` suffix is used automatically when one exists, so
`admissions.parquet` picks up `admissions.contract.yml` without the
argument being given. The next section describes what the application
does when a dataset’s rows no longer match its contract.

## What the application does with a contract

A dataset that carries a contract is checked against it when its rows
are read. A dataset held as a data frame is checked when the application
is built, because its rows are already in memory. Every other kind of
origin is checked on the read that fills the process store, so the check
is paid for once on each worker rather than once for each person using
the application.

What happens next is a setting rather than a fixed behaviour, because an
application that fails on first use against data nobody has written a
contract for would simply not be adopted, and an unadopted framework
prevents nothing.

| `data.contract_level` | On a mismatch                                                                            |
|-----------------------|------------------------------------------------------------------------------------------|
| `report` (default)    | The developer is told through the developer-mode message, and the application carries on |
| `block`               | The read stops with an error naming the dataset and what did not match                   |

Where that error lands depends on the origin. A dataset held as a data
frame is checked as the application is built, so the whole application
stops before anyone reaches it. Every other origin is read inside the
component that asked for it, so the error fails that component and the
rest of the page carries on. On a deployed application the error text
goes to the log, where a developer reads the name of the dataset, and
the person looking at the page sees only a component that did not
render.

A person reading the application is told nothing about the mismatch
itself at either level. A mismatch is a question for the people who
build and deploy the application, and the place that guarantees it was
asked is the check below, not a note on a page.

## Checking before deploying

[`phs_check_app()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_check_app.md)
answers what an application declares, what carries a contract and what
cannot be reached, without starting it.

``` r
app <- phs_publication(
  title = "Admissions",
  home_page = phs_home_page(phs_table(adm))
)
phs_check_app(app)
```

By default it reads no rows. A declared file still has to exist when the
application is built, because the build stops and names the dataset when
one does not, so run the check where the data files are present. Passing
`read_data = TRUE` reads every declared dataset and compares it against
its contract.

Passing `stop_on = "error"` turns findings into a failure, which fails
the script that called it. That is what a deployment pipeline uses, and
the package carries a workflow that does it, at
`system.file("templates/github-actions/check-app.yml", package = "phsshiny")`.

## What changes between versions

A contract carries a `version`, a whole number a pipeline author
increases whenever the shape of the product changes.
[`compare_data_contracts()`](https://code.publichealthscotland.scot/phsshiny/reference/compare_data_contracts.md)
reads two contract objects, an older one and a newer one, and reports
every place they describe the product differently, so a pipeline does
not rely on someone remembering to write the change down by hand.

Each change reported carries a short code for what kind of change it is,
the column it is about (or a blank when the change is not about any one
column, such as a change to the grain), and a severity. `"breaking"`
means a reader relying on the old contract could be affected by the
change. `"informational"` means the change is worth knowing about but
nothing that worked before stops working.

Renaming a column is reported as one column removed and one column
added, never as a rename. Nothing in either file says that the column
which vanished and the column which appeared are the same one under a
new name, and guessing that would be exactly the kind of assumption a
contract is meant to avoid making. Say a health board column named
`hb_name` in `admissions-v1.contract.yml` was renamed to `board_name` in
`admissions-v2.contract.yml`, and that column was also part of the
grain. Comparing the two reports the rename as a removal and an
addition, plus a separate change to the grain, because the grain now
names a column that no longer exists in the new contract.

``` r
old <- phs_data_contract(
  name    = "admissions",
  columns = list(
    year       = phs_data_column("integer", required = TRUE),
    hb_name    = phs_data_column("string", required = TRUE),
    admissions = phs_data_column("integer", required = TRUE)
  ),
  grain              = c("year", "hb_name"),
  lowest_geography   = "S08",
  disclosure_control = phs_disclosure_control("applied", method = "rounding to 5")
)
write_data_contract(old, "admissions-v1.contract.yml")

new <- phs_data_contract(
  name    = "admissions",
  columns = list(
    year       = phs_data_column("integer", required = TRUE),
    board_name = phs_data_column("string", required = TRUE),
    admissions = phs_data_column("integer", required = TRUE)
  ),
  grain              = c("year", "board_name"),
  lowest_geography   = "S08",
  disclosure_control = phs_disclosure_control("applied", method = "rounding to 5")
)
write_data_contract(new, "admissions-v2.contract.yml")
```

``` r
old <- read_data_contract("admissions-v1.contract.yml")
new <- read_data_contract("admissions-v2.contract.yml")

str(compare_data_contracts(old, new))
#> List of 3
#>  $ :List of 3
#>   ..$ change  : chr "column_removed"
#>   ..$ column  : chr "hb_name"
#>   ..$ severity: chr "breaking"
#>  $ :List of 3
#>   ..$ change  : chr "column_added"
#>   ..$ column  : chr "board_name"
#>   ..$ severity: chr "informational"
#>  $ :List of 3
#>   ..$ change  : chr "grain_changed"
#>   ..$ column  : chr NA
#>   ..$ severity: chr "breaking"
```

Reordering the columns, with the same set of columns otherwise
unchanged, is also always `"breaking"`, and easiest to occur without
noticing. So, column order is part of what a contract says. A written
contract keeps its columns in the order they were given rather than
sorting them, and the sidecar
[`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)
writes matches a data file’s columns to the contract’s columns by
position, not by name. A reordered contract points each column at the
wrong position, even though every one is still named correctly. A
reorder is only reported this way when nothing was also added or
removed. Adding or removing a column already shifts the position of
everything after it, and that shift is explained by the addition or
removal itself, not counted again as a separate reorder.

A changed accreditation (see
[`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md))
is judged by what a reader of the old contract could have relied on, not
by a fixed tier among the designations. Moving to a stronger claim, such
as gaining independent review or leaving a developmental state, is
`"informational"`. Moving to a weaker claim, or to no designation at
all, is `"breaking"`, because a specific claim the old contract made no
longer holds.

## Where these terms come from

Several of the words a contract uses are not invented by this package.
They come from standards other tools already read, so a contract written
here can be checked, or read, by something that has never heard of
phsshiny. The table below names, for each field, what standard it is
based on and where to read that standard’s own definition. Read the
standard itself for the full requirement. This table only says where to
find it.

| Field                                                                                                                                                                                                                                                                                                         | Standard it follows                                                                                                                                                                                                                                                                                                                                                                                            |
|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `required`, `null`, and `type` (called `datatype` in the standard) on [`phs_data_column()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_column.md)                                                                                                                                     | [W3C Metadata Vocabulary for Tabular Data](https://www.w3.org/TR/tabular-metadata/)                                                                                                                                                                                                                                                                                                                            |
| `designation` on [`phs_accreditation()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_accreditation.md)                                                                                                                                                                                      | [Code of Practice for Statistics](https://code.statisticsauthority.gov.uk/the-code/), which sets out the three official statistics designations                                                                                                                                                                                                                                                                |
| `title`, `description`, `identifier`, `landing_page`, `contact`, `licence`, `version`, `created` on [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md)                                                                                                   | [Dublin Core Metadata Terms](https://www.dublincore.org/specifications/dublin-core/dcmi-terms/) and the [W3C Data Catalog Vocabulary](https://www.w3.org/TR/vocab-dcat/)                                                                                                                                                                                                                                       |
| the eleven quality fields on [`phs_data_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/phs_data_metadata.md) (`frequency`, `coverage`, `timeliness`, `completeness`, `accuracy`, `continuity`, `concepts`, `disclosure`, `revision_statement`, `statistics_designation`, `relevance`) | the concepts in section 5 of [Open Data Standards for Public Health Scotland, version 1.0](https://www.opendata.nhs.scot/uploads/admin/PHS-Open-Data-Standards-Version-1.0.pdf). That section uses plain-English labels, not field names, so the eleven names above are this package’s own choice. `frequency` and `coverage` also match the general terms `dcterms:accrualPeriodicity` and `dcterms:coverage` |
| the sidecar written by [`write_contract_metadata()`](https://code.publichealthscotland.scot/phsshiny/reference/write_contract_metadata.md)                                                                                                                                                                    | [W3C Metadata Vocabulary for Tabular Data](https://www.w3.org/TR/tabular-metadata/), the standard pointed to by [UK government guidance on publishing tabular data](https://www.gov.uk/guidance/using-csv-file-format)                                                                                                                                                                                         |
