# Dream ETS 3.1.0 Release Notes

**Release Date:** not released yet

This release adds `table.ets_error_to_error`. It maps an `EtsError` to `dream_errors.Error`, the error type that the Dream packages share. An app that uses several Dream packages can then handle their errors with one type. The release also gives new names to the two functions that read a property of a table.

It is a minor version: it adds functions and a dependency, and the old names still work.

## Key Highlights

- **`table.ets_error_to_error`**: maps each `EtsError` to `dream_errors.Error`, and keeps the `EtsError` as the cause
- **`get_table_name` and `get_table_ref`**: the new names of `table_name` and `table_ref`, which are deprecated
- **New dependency**: `dream_errors`, a small package with the shared error type and no other dependency than `gleam_stdlib`

## What's New

### `table.ets_error_to_error`

`table.ets_error_to_error(error)` gives a `dream_errors.Error(EtsError)`:

- `TableNotFound` gives `NotFound`
- `TableAlreadyExists` gives `Conflict`
- `InvalidKey` and `InvalidValue` give `Invalid`
- `DecodeError` and `OperationFailed` give `Failed`

Each error keeps the `EtsError` as the cause, `NotFound` too. The message is text for developers and logs. Do not show it to the users of an app.

#### Map a lookup error to the shared error <a href="https://github.com/TrustBound/dream_ets/blob/3.1.0/test/snippets/doc_to_error.gleam#L5-L17"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

```gleam
import dream_errors.{type Error}
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError, type Table, ets_error_to_error}
import gleam/option.{type Option}
import gleam/result.{map_error}

pub fn find_name(
  users: Table(String, String),
  user_id: String,
) -> Result(Option(String), Error(EtsError)) {
  get(users, user_id)
  |> map_error(ets_error_to_error)
}
```

### `get_table_name` and `get_table_ref`

`table.get_table_name(table)` and `table.get_table_ref(table)` do what `table.table_name` and `table.table_ref` did. A function that reads a property starts with `get_` in every Dream package.

The old names still work. They are deprecated, so the compiler warns where your code calls them.

### The table reference type is public

`EtsTableRef` is now in the public module `dream_ets/table_reference`. `table.get_table_ref`, `table.new_table` and `operations.load_from_file` use it, and before this release their docs showed a hidden type. The values are the same.

## Testing

- 344 tests run, 0 failed, in 0.60 to 0.63 seconds over two runs with the coverage report on, and 100% line coverage of `src/` (380/380 lines) (Apple M1 Max, 10 cores, 64 GB, macOS 27.2.1, OTP 29, Gleam 1.19.2)

## Upgrading

Update your dependencies:

```toml
[dependencies]
dream_ets = ">= 3.1.0 and < 4.0.0"
```

Then run:

```bash
gleam deps update dream_ets
```

### Migration Guide

No code change is needed. Every function of 3.0.0 works as before. The compiler warns where your code calls `table.table_name` or `table.table_ref`: put `table.get_table_name` or `table.get_table_ref` in their place.

## Documentation

- [Dream ETS 3.1.0 on HexDocs](https://hexdocs.pm/dream_ets/3.1.0/)
- [README](https://github.com/TrustBound/dream_ets/blob/main/README.md)
- [Settings and errors reference](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/settings-and-errors.md#the-shared-error-type)
- [Changelog](https://github.com/TrustBound/dream_ets/blob/main/CHANGELOG.md)

## Community

- [Discussions](https://github.com/TrustBound/dream/discussions)
- [Report Issues](https://github.com/TrustBound/dream_ets/issues)
- [Contributing Guide](https://github.com/TrustBound/dream_ets/blob/main/CONTRIBUTING.md)
