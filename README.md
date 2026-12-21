<div align="center">
  <img src="https://raw.githubusercontent.com/TrustBound/dream/main/ricky_and_lucy.png" alt="Ricky Moony and Lucy, a moon shaped mascot for Dream with the star shaped mascot for Gleam, each with cute cartoon eyes and a smile" width="200">

<b>Type-safe ETS tables for Gleam. Every call returns a Result.</b>

</div>

<br />

<div align="center">
  <a href="https://hex.pm/packages/dream_ets"><img src="https://img.shields.io/hexpm/v/dream_ets" alt="Hex Package"></a>
  <a href="https://github.com/TrustBound/dream_ets/releases"><img src="https://img.shields.io/github/v/release/TrustBound/dream_ets?label=Release" alt="Latest Release"></a>
  <a href="https://hexdocs.pm/dream_ets"><img src="https://img.shields.io/badge/hex-docs-lightgreen.svg" alt="HexDocs"></a>
  <a href="https://github.com/TrustBound/dream_ets/actions/workflows/ci.yml?query=branch%3Amain"><img src="https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/TrustBound/dream_ets/badges/coverage.json" alt="Coverage"></a>
  <a href="https://github.com/TrustBound/dream_ets/blob/main/LICENSE.md"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <a href="https://gleam.run"><img src="https://img.shields.io/badge/gleam-%E2%9C%A8-ffaff3" alt="Gleam"></a>
</div>

<br />

## What is Dream ETS?

Dream ETS gives your app fast shared memory that every process can use safely. Store values, count things, take locks and queue work with simple calls that know the types of what you keep. When something goes wrong, you get a clear answer you can act on instead of a crash. It's the quickest way to share state on the BEAM without writing a line of Erlang.

## Features

### Typed tables

Keys and values have types, and a table starts from a few lines of config. [Read more](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/getting-started.md).

| Feature                      | What you get                                                                                                                        |
| ---------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| 🔒 **Typed keys and values** | `String`, `Int`, `Float` and `Bool` built in, and an encoder and a decoder for your own types                                       |
| ✅ **Errors as values**      | Every function returns `Result(_, EtsError)`: `TableNotFound`, `DecodeError` and four more                                          |
| 🧱 **Builder config**        | Chain `config.new`, `config.set_string_key`, `config.set_string_value` and `config.create` in a pipe; the order of settings does not matter |
| 🗂️ **Four table types**      | `set`, `ordered_set`, `bag` and `duplicate_bag`, as in ETS                                                                          |
| 🧩 **Shared errors**         | `table.ets_error_to_error` maps an `EtsError` to `dream_errors.Error`, the error type of the Dream packages                        |

### Counters, locks and queues

One atomic call for each job, so many processes can share a table without a race. [Read more](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/counting.md).

| Feature            | What you get                                                                                    |
| ------------------ | ----------------------------------------------------------------------------------------------- |
| 🔢 **Counters**    | `increment`, `add_to_counter`, `decrement` and `remove_from_counter` change one key in one ETS operation |
| 🚪 **Locks**       | `add_if_absent` lets only one process win a key                                                    |
| 📬 **Work queues** | `take` and `remove_all_values` give each message to one worker                                           |

### Caching

Store your own types, and tune the table for many readers. [Read more](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/caching.md).

| Feature                          | What you get                                                                        |
| -------------------------------- | ----------------------------------------------------------------------------------- |
| 🧩 **Your own types**            | Store any type with an encoder to `Dynamic` and a `Decoder`                         |
| 🚀 **Many readers**              | `set_read_concurrency`, `set_write_concurrency` and `compressed` settings                   |

### Saving to disk

A table survives a restart. [Read more](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/saving-to-disk.md).

| Feature              | What you get                                                                   |
| -------------------- | ------------------------------------------------------------------------------ |
| 💾 **Save and load** | `save_to_file` writes a table, and `load_from_file` brings it back at start-up |
| 🧯 **Load errors**   | A missing file or a table that exists already comes back as an error           |

### Search

ETS match patterns and match specifications, for queries with conditions. [Read more](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/settings-and-errors.md#low-level-functions).

| Feature                 | What you get                                                    |
| ----------------------- | --------------------------------------------------------------- |
| 🔎 **Match and select** | `match`, `match_object` and `select` run ETS queries on a table |

## A Quick Example

### Create a table and read a value back <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/guide_getting_started_first_table.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a> <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/docs/guides/getting-started.md#create-a-table-and-read-a-value-back-"><img align="right" alt="Guide: Getting started" title="Guide: Getting started" src="https://img.shields.io/badge/%F0%9F%93%96_read-guide-blue.svg?style=flat-square"></a>

```gleam
import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn first_table() -> Result(Option(String), EtsError) {
  use names <- try(
    new("user_names")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )
  use Nil <- try(set(names, "user:1", "Alice"))
  get(names, "user:1")
}
```

**Run this:** `first_table()` → `Ok(Some("Alice"))`. The table lives as long as the process that created it, so a real program creates its tables in `main`. The [Getting started](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/getting-started.md) guide shows how.

## Installation

```sh
gleam add dream_ets
```

## Guides

- [Getting started](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/getting-started.md): create a table, use it from many processes, keep it alive, handle its errors and test your code
- [Caching data in memory](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/caching.md): store your own types, expire old entries, load on a miss and set up a table for many readers
- [Counting events](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/counting.md): count page views, spend a quota, and keep counts exact when many processes count
- [Locks and work queues](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/locks-and-queues.md): let only one process do a job, share a queue between workers and take batches with `add_if_absent`, `take` and `remove_all_values`
- [Saving a table to disk](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/saving-to-disk.md): save a table, load it at start-up and handle the ways a load fails
- [Settings and errors reference](https://github.com/TrustBound/dream_ets/blob/main/docs/guides/settings-and-errors.md): every table setting with its default, every error, and the low-level functions
- [API reference](https://hexdocs.pm/dream_ets): every module and function on HexDocs

## Requirements

- Erlang/OTP, because ETS is part of the BEAM. CI runs OTP 28. The package targets Erlang only.
- Gleam 1.19.2 or newer (the version CI uses).
- Dependencies: `gleam_stdlib`, `gleam_erlang` and `dream_errors`.

## About Dream

[Dream](https://github.com/TrustBound/dream) is a collection of Gleam packages for building production web applications. Each package implements its standards completely and is fully tested. All of them share one naming style. TrustBound builds Dream for its own production systems and shares it in the hope that it helps yours.

Dream ETS works on its own. You don't need the rest of Dream to use it.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT — see [LICENSE.md](https://github.com/TrustBound/dream_ets/blob/main/LICENSE.md)
