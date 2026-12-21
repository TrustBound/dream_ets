# Dream ETS 4.0.0 Release Notes

**Release Date:** not released yet

This release adds `table.ets_error_to_error`. It maps an `EtsError` to `dream_errors.Error`, the error type that the Dream packages share. An app that uses several Dream packages can then handle their errors with one type. The release also gives new names to the two functions that read a property of a table.

This major release includes the unreleased work from the 3.1 branch. The migration table lists every public rename.

## Key Highlights

- **`table.ets_error_to_error`**: maps each `EtsError` to `dream_errors.Error`, and keeps the `EtsError` as the cause
- **`get_table_name` and `get_table_ref`**: the new names of `table_name` and `table_ref`, which have been removed
- **New dependency**: `dream_errors`, a small package with the shared error type and no other dependency than `gleam_stdlib`

## What's New

### `table.ets_error_to_error`

`table.ets_error_to_error(error)` gives a `dream_errors.Error(EtsError)`:

- `TableNotFound` gives `NotFound`
- `TableAlreadyExists` gives `Conflict`
- `InvalidKey` and `InvalidValue` give `Invalid`
- `DecodeError` and `OperationFailed` give `Failed`

Each error keeps the `EtsError` as the cause, `NotFound` too. The message is text for developers and logs. Do not show it to the users of an app.

#### Map a lookup error to the shared error <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_to_error.gleam#L5-L17"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>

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

Update imports, calls, pipelines and function references to use the new names.

### The table reference type is public

`EtsTableRef` is now in the public module `dream_ets/table_reference`. `table.get_table_ref`, `table.new_table` and `operations.load_from_file` use it, and before this release their docs showed a hidden type. The values are the same.

### Native table references

Use `config.create_reference` when you already have native ETS options. Pass trusted table names only. The Erlang VM keeps each atom for its lifetime. For typed keys and values use `config.create`.

## Removed

The previous property readers and builder names have no compatibility aliases. The internal FFI bindings now live under `internal/`. Applications should use the public operations and table reference APIs.

## Testing

All 345 tests passed, covering 381 of 381 executable lines without exclusions on Apple silicon, macOS 27.2.1, OTP 29 and Gleam 1.19.2. The tests exercise simultaneous counter updates, multiple objects per key, and deletion during iteration.

## Upgrading

Update your dependencies:

```toml
[dependencies]
dream_ets = ">= 4.0.0 and < 5.0.0"
```

Then run:

```bash
gleam deps update dream_ets
```

### Migration Guide

Change each imported function and its uses together. Keep the same argument order. The counter helpers still perform one atomic update. `remove_all_values` removes the objects for one key. To empty the whole table, call `delete_all_objects`.

| Module | Before | 4.0.0 |
|---|---|---|
| `config` | `table_type` | `set_table_type` |
| `config` | `read_concurrency` | `set_read_concurrency` |
| `config` | `write_concurrency` | `set_write_concurrency` |
| `config` | `key_string` | `set_string_key` |
| `config` | `value_string` | `set_string_value` |
| `table` | `table_ref` | `get_table_ref` |
| `table` | `table_name` | `get_table_name` |
| `table` | `decode_key` | `parse_key` |
| `table` | `decode_value` | `parse_value` |
| `helpers` | `new_counter` | `create_counter` |
| `helpers` | `new_string_table` | `create_string_table` |
| `helpers` | `increment_by` | `add_to_counter` |
| `helpers` | `decrement_by` | `remove_from_counter` |
| `operations` | `to_list` | `get_pairs` |
| `operations` | `insert_new` | `add_if_absent` |
| `operations` | `take_all` | `remove_all_values` |
| `operations` | `update_element` | `set_element` |

Keep existing `EtsError` matches where the caller needs an ETS-specific detail. Use `table.ets_error_to_error` at a shared error boundary. Read the original reason from the resulting cause.

## Documentation

- [Dream ETS 4.0.0 on HexDocs](https://hexdocs.pm/dream_ets/4.0.0/)
- [README](https://github.com/TrustBound/dream_ets/blob/main/README.md)
- [Settings and errors reference](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/settings-and-errors.md#the-shared-error-type)
- [Changelog](https://github.com/TrustBound/dream_ets/blob/main/CHANGELOG.md)

## Community

- [Discussions](https://github.com/TrustBound/dream/discussions)
- [Report Issues](https://github.com/TrustBound/dream_ets/issues)
- [Contributing Guide](https://github.com/TrustBound/dream_ets/blob/main/CONTRIBUTING.md)
