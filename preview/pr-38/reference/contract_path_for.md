# Find the contract file beside a data file

A contract can be found next to the data file it describes, by replacing
that file's extension with `.contract.yml`. Used by data-loading code
that wants to check a dataset against its contract automatically,
without the app author naming the contract file explicitly.

`source` is often not a file at all (a data frame already held in
memory, or a database connection), in which case there is no file beside
it to find. That is not treated as an error, since an in-memory data
source simply has nothing to look beside. Only a length-one character
path is considered.

## Usage

``` r
contract_path_for(source)
```

## Arguments

- source:

  The data source to look beside. Only a length-one character path is
  examined, anything else returns `NULL`.

## Value

The contract's path, if a file exists there, otherwise `NULL`.
