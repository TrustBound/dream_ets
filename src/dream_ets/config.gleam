//// Table configuration and builder pattern
////
//// This module provides the builder pattern for creating ETS tables with
//// type-safe configuration. Use this module to create tables with custom
//// settings for concurrency, access control, and data types.
////
//// ## Quick Start
////
//// ### Create tables <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L5-L10"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_ets/config.{
////   access, access_private, access_protected, access_public, compressed, create,
////   key, new, set_read_concurrency, set_string_key, set_string_value,
////   set_table_type, set_write_concurrency, table_type_bag,
////   table_type_duplicate_bag, table_type_ordered_set, table_type_set, value,
//// }
//// ```
////
//// ## Builder Pattern
////
//// The configuration follows the builder pattern:
////
//// 1. Start with `new(name)` to create a config
//// 2. Chain configuration methods to customize settings
//// 3. Specify key and value encoders (required)
//// 4. Call `create()` to build the table
////
//// ## Type Safety
////
//// Tables are parameterized by key and value types. The type system
//// ensures you cannot insert wrong types into a table.

import dream_ets/encoders.{
  int_decoder, int_encoder, string_decoder, string_encoder,
}
import dream_ets/internal/native/bindings.{
  type NewTableError, NameInUse, OptionsRejected, create_native_table,
  to_dynamic,
}
import dream_ets/table.{
  type EtsError, type Table, InvalidKey, InvalidValue, OperationFailed,
  TableAlreadyExists, new_table,
}
import dream_ets/table_reference.{type EtsTableRef}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{type Decoder}
import gleam/erlang/atom.{type Atom}
import gleam/option.{type Option, None, Some, to_result}
import gleam/result.{map, map_error, try}

/// Table configuration builder
///
/// Opaque type that holds all configuration for creating an ETS table.
/// Use the builder methods to configure the table before calling `create()`.
///
/// ## Type Parameters
///
/// - `key`: The type of keys that will be stored in the table
/// - `value`: The type of values that will be stored in the table
pub opaque type TableConfig(key, value) {
  TableConfig(
    name: String,
    table_type: TableType,
    access: Access,
    read_concurrency: Bool,
    write_concurrency: Bool,
    compressed: Bool,
    key_encoder: Option(fn(key) -> Dynamic),
    key_decoder: Option(Decoder(key)),
    value_encoder: Option(fn(value) -> Dynamic),
    value_decoder: Option(Decoder(value)),
  )
}

/// Table type for ETS tables
///
/// Determines how the table handles duplicate keys and ordering.
///
/// ## Variants
///
/// - `Set`: Keys are unique, no ordering guarantees. **Default and recommended.**
/// - `OrderedSet`: Keys are unique and sorted. Slower inserts but ordered iteration.
/// - `Bag`: Keys can have multiple values, order not preserved.
/// - `DuplicateBag`: Keys can have multiple identical values.
///
/// **Note:** Most applications should use `Set` (the default). Only use other
/// types if you have specific requirements for ordering or duplicate values.
pub type TableType {
  /// Keys are unique. The order of keys is not fixed. This is the default.
  Set
  /// Keys are unique and kept in sorted order.
  OrderedSet
  /// A key can have more than one value. Identical objects are stored once.
  Bag
  /// A key can have more than one value, including identical objects.
  DuplicateBag
}

/// Access control for ETS tables
///
/// Determines which processes can read and write to the table.
///
/// ## Variants
///
/// - `Public`: Any process can read and write. **Recommended for most cases.**
/// - `Protected`: Owner can write, any process can read. Use for read-heavy workloads.
/// - `Private`: Only the owner process can read and write. Rarely needed.
///
/// **Note:** In Dream applications, `Public` is usually the right choice since
/// the table typically outlives individual request processes.
pub type Access {
  /// Any process can read and write. This is the default.
  Public
  /// Only the owner process can write. Any process can read.
  Protected
  /// Only the owner process can read and write.
  Private
}

/// Create a Set table type
///
/// Returns a `Set` table type, which is the default and recommended type for
/// most use cases. Keys are unique and insertion/lookup is fast.
///
/// ## Returns
///
/// A `Set` table type.
///
/// ## Example
///
/// ### Create a set table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
pub fn table_type_set() -> TableType {
  Set
}

/// Create an OrderedSet table type
///
/// Returns an `OrderedSet` table type. Keys are unique and maintained in
/// sorted order. Use this when you need ordered iteration, but note that
/// insertions are slower than `Set`.
///
/// ## Returns
///
/// An `OrderedSet` table type.
///
/// ## Example
///
/// ### Create a leaderboard <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
pub fn table_type_ordered_set() -> TableType {
  OrderedSet
}

/// Create a Bag table type
///
/// Returns a `Bag` table type. A key can have multiple different values.
/// This is rarely needed in most applications.
///
/// ## Returns
///
/// A `Bag` table type.
///
/// ## Example
///
/// ### Create a bag table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L231-L238"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn tag_bag() -> Result(Table(String, String), EtsError) {
///   // A bag keeps several different values under one key
///   new("doc_config_tags")
///   |> set_table_type(table_type_bag())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
/// ```
pub fn table_type_bag() -> TableType {
  Bag
}

/// Create a DuplicateBag table type
///
/// Returns a `DuplicateBag` table type. A key can have multiple identical
/// values. This is rarely needed in most applications.
///
/// ## Returns
///
/// A `DuplicateBag` table type.
///
/// ## Example
///
/// ### Create a duplicate bag table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L240-L247"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn event_log() -> Result(Table(String, String), EtsError) {
///   // A duplicate bag also keeps identical values under one key
///   new("doc_config_events")
///   |> set_table_type(table_type_duplicate_bag())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
/// ```
pub fn table_type_duplicate_bag() -> TableType {
  DuplicateBag
}

/// Create Public access mode
///
/// Returns `Public` access, allowing any process to read and write to the
/// table. **This is the recommended default** for most applications.
///
/// ## Returns
///
/// A `Public` access mode.
///
/// ## Example
///
/// ### Create a public table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
pub fn access_public() -> Access {
  Public
}

/// Create Protected access mode
///
/// Returns `Protected` access. Only the owner process can write, but any
/// process can read. Use this for read-heavy workloads where you want to
/// control writes.
///
/// ## Returns
///
/// A `Protected` access mode.
///
/// ## Example
///
/// ### Create a protected table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
pub fn access_protected() -> Access {
  Protected
}

/// Create Private access mode
///
/// Returns `Private` access. Only the owner process can read and write.
/// This is rarely needed in most applications.
///
/// ## Returns
///
/// A `Private` access mode.
///
/// ## Example
///
/// ### Create a private table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L249-L262"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn private_scratch() -> Result(Table(String, String), EtsError) {
///   // Private: only the owner process can read and write
///   new("doc_config_scratch")
///   |> access(access_private())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// fn user_from_json() -> Decoder(User) {
///   use name <- field("name", decode.string)
///   use age <- field("age", decode.int)
///   success(User(name: name, age: age))
/// }
/// ```
pub fn access_private() -> Access {
  Private
}

/// Create a new table configuration with sensible defaults
///
/// This is the starting point for the builder pattern. After calling `new()`,
/// you must chain methods to specify key and value encoders, then call `create()`
/// to build the table.
///
/// ## Defaults
///
/// - **Table type**: `Set` - Keys are unique, fast operations
/// - **Access**: `Public` - Any process can read/write
/// - **Key position**: 1 (for tuple-based tables)
/// - **Read concurrency**: `False` - Enable with `set_read_concurrency(True)` if needed
/// - **Write concurrency**: `False` - Enable with `set_write_concurrency(True)` if needed
/// - **Compressed**: `False` - Can reduce memory for large values
/// - **Named table**: `True` - Table is registered by name
///
/// ## Parameters
///
/// - `name`: A unique name for the table. Must be unique across the application.
///
/// ## Returns
///
/// A new `TableConfig` with default settings. You must set key and value
/// encoders before calling `create()`.
///
/// ## Example
///
/// ### Create a table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## See Also
///
/// - `create()` - Create the table after configuration
/// - `set_string_key()` - Set string keys
/// - `set_string_value()` - Set string values
pub fn new(name: String) -> TableConfig(k, v) {
  TableConfig(
    name: name,
    table_type: Set,
    access: Public,
    read_concurrency: False,
    write_concurrency: False,
    compressed: False,
    key_encoder: None,
    key_decoder: None,
    value_encoder: None,
    value_decoder: None,
  )
}

/// Set the table type
///
/// Configures how the table handles keys and ordering. The default is `Set`,
/// which is appropriate for most use cases.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `type_`: The table type to use (Set, OrderedSet, Bag, or DuplicateBag)
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Create a sorted table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## Performance Notes
///
/// - `Set`: Fastest for most operations (default)
/// - `OrderedSet`: Slower insertions but supports ordered iteration
/// - `Bag` / `DuplicateBag`: Rarely needed, use only for specific use cases
pub fn set_table_type(
  config: TableConfig(k, v),
  type_: TableType,
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    _,
    access,
    set_read_concurrency,
    set_write_concurrency,
    compressed,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: type_,
    access: access,
    read_concurrency: set_read_concurrency,
    write_concurrency: set_write_concurrency,
    compressed: compressed,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Set the access mode
///
/// Controls which processes can read and write to the table. The default is
/// `Public`, which allows any process to access the table.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `access_mode`: The access mode (Public, Protected, or Private)
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Create a protected table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## Access Modes
///
/// - **Public**: Any process can read/write (recommended)
/// - **Protected**: Owner writes, anyone reads
/// - **Private**: Only owner can read/write (rarely needed)
pub fn access(
  config: TableConfig(k, v),
  access_mode: Access,
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    _,
    set_read_concurrency,
    set_write_concurrency,
    compressed,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access_mode,
    read_concurrency: set_read_concurrency,
    write_concurrency: set_write_concurrency,
    compressed: compressed,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Enable or disable read concurrency
///
/// Optimizes the table for concurrent read operations. Enable this if
/// multiple processes will be reading from the table simultaneously.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `enabled`: `True` to enable read concurrency, `False` to disable (default)
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Optimize for readers <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## When to Use
///
/// - **Enable**: High read traffic from multiple processes
/// - **Disable**: Single-threaded access or write-heavy workloads
///
/// ## Performance Impact
///
/// - **Pro**: Significantly improves concurrent read performance
/// - **Con**: Slightly increases memory usage and write overhead
pub fn set_read_concurrency(
  config: TableConfig(k, v),
  enabled: Bool,
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    access,
    _,
    set_write_concurrency,
    compressed,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access,
    read_concurrency: enabled,
    write_concurrency: set_write_concurrency,
    compressed: compressed,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Enable or disable write concurrency
///
/// Optimizes the table for concurrent write operations. Enable this if
/// multiple processes will be writing to the table simultaneously.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `enabled`: `True` to enable write concurrency, `False` to disable (default)
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Optimize for writers <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## When to Use
///
/// - **Enable**: High write traffic from multiple processes
/// - **Disable**: Single-threaded access or read-heavy workloads
///
/// ## Performance Impact
///
/// - **Pro**: Improves concurrent write performance
/// - **Con**: May increase memory usage slightly
///
/// ## Note
///
/// Write concurrency uses fine-grained locking. Best results when keys
/// are well-distributed across the keyspace.
pub fn set_write_concurrency(
  config: TableConfig(k, v),
  enabled: Bool,
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    access,
    set_read_concurrency,
    _,
    compressed,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access,
    read_concurrency: set_read_concurrency,
    write_concurrency: enabled,
    compressed: compressed,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Enable or disable table compression
///
/// Compresses table data to reduce memory usage. This trades CPU time for
/// memory space. Only consider this for tables with large values.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `enabled`: `True` to enable compression, `False` to disable (default)
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Compress values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## When to Use
///
/// - **Enable**: Storing large values (e.g., JSON documents, HTML)
/// - **Disable**: Small values or performance-critical code (default)
///
/// ## Trade-offs
///
/// - **Pro**: Reduces memory usage (especially for large, compressible data)
/// - **Con**: Slower read/write operations due to compression overhead
/// - **Note**: Only worth it if values are large and compressible
pub fn compressed(
  config: TableConfig(k, v),
  enabled: Bool,
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    access,
    set_read_concurrency,
    set_write_concurrency,
    _,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access,
    read_concurrency: set_read_concurrency,
    write_concurrency: set_write_concurrency,
    compressed: enabled,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Set key encoder and decoder
///
/// Configures custom encoding/decoding functions for keys. This is required
/// for creating a table - you must specify how to convert keys to/from
/// Erlang's dynamic types.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `encoder`: Function to convert keys to `Dynamic` for storage
/// - `decoder`: Decoder to convert `Dynamic` back to keys
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Use a built-in key encoder <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## Custom Encoders
///
/// For custom types, provide your own encoder/decoder:
///
/// ### Use a custom key type <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L22-L23"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub type UserId {
///   UserId(Int)
/// ```
///
/// ## See Also
///
/// - `set_string_key()` - Convenience function for string keys
/// - `value()` - Set value encoder/decoder
pub fn key(
  config: TableConfig(k, v),
  encoder: fn(k) -> Dynamic,
  decoder: Decoder(k),
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    access,
    set_read_concurrency,
    set_write_concurrency,
    compressed,
    _,
    _,
    value_encoder,
    value_decoder,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access,
    read_concurrency: set_read_concurrency,
    write_concurrency: set_write_concurrency,
    compressed: compressed,
    key_encoder: Some(encoder),
    key_decoder: Some(decoder),
    value_encoder: value_encoder,
    value_decoder: value_decoder,
  )
}

/// Set value encoder and decoder
///
/// Configures custom encoding/decoding functions for values. This is required
/// for creating a table - you must specify how to convert values to/from
/// Erlang's dynamic types.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
/// - `encoder`: Function to convert values to `Dynamic` for storage
/// - `decoder`: Decoder to convert `Dynamic` back to values
///
/// ## Returns
///
/// The updated configuration.
///
/// ## Example
///
/// ### Use a built-in value encoder <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L24-L24"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// }
/// ```
///
/// ## Custom Encoders
///
/// For custom types like JSON or complex structures:
///
/// ### Store a custom type as JSON <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L26-L197"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub type User {
///   User(name: String, age: Int)
/// }
///
/// pub fn quick_start() -> Result(List(String), EtsError) {
///   // Create a simple string-to-string table
///   use users <- try(
///     new("doc_config_users")
///     |> set_string_key()
///     |> set_string_value()
///     |> create(),
///   )
///
///   // Create a counter table (String keys, Int values)
///   use counter <- try(
///     new("doc_config_page_views")
///     |> config.counter()
///     |> create(),
///   )
///
///   // Create with custom configuration
///   use cache <- try(
///     new("doc_config_cache")
///     |> set_table_type(table_type_set())
///     |> access(access_public())
///     |> set_read_concurrency(True)
///     |> set_write_concurrency(False)
///     |> set_string_key()
///     |> set_string_value()
///     |> create(),
///   )
///
///   Ok([
///     get_table_name(users),
///     get_table_name(counter),
///     get_table_name(cache),
///   ])
/// }
///
/// pub fn set_table() -> Result(Table(String, String), EtsError) {
///   new("doc_config_set")
///   |> set_table_type(table_type_set())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn leaderboard() -> Result(Table(String, String), EtsError) {
///   // Useful for leaderboards or sorted data
///   new("doc_config_leaderboard")
///   |> set_table_type(table_type_ordered_set())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn public_sessions() -> Result(Table(String, String), EtsError) {
///   new("doc_config_sessions")
///   |> access(access_public())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn protected_settings() -> Result(Table(String, String), EtsError) {
///   // Protected: only the owner can write, any process can read
///   new("doc_config_settings")
///   |> access(access_protected())
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn new_users() -> Result(Table(String, String), EtsError) {
///   new("doc_config_new_users")
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn read_heavy_cache() -> Result(Table(String, String), EtsError) {
///   // Optimize for many simultaneous readers
///   new("doc_config_read_heavy")
///   |> set_read_concurrency(True)
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn write_heavy_metrics() -> Result(Table(String, String), EtsError) {
///   // Optimize for many simultaneous writers
///   new("doc_config_metrics")
///   |> set_write_concurrency(True)
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn compressed_documents() -> Result(Table(String, String), EtsError) {
///   // Compress large JSON values
///   new("doc_config_documents")
///   |> compressed(True)
///   |> set_string_key()
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn builtin_key_encoder() -> Result(Table(String, String), EtsError) {
///   // Using built-in encoders
///   new("doc_config_key_builtin")
///   |> key(string_encoder, string_decoder())
///   |> set_string_value()
///   |> create()
/// }
///
/// pub fn encode_user_id(id: UserId) -> Dynamic {
///   let UserId(number) = id
///   dynamic.int(number)
/// }
///
/// pub fn decode_user_id() -> Decoder(UserId) {
///   decode.int |> map(UserId)
/// }
///
/// pub fn custom_key_encoder() -> Result(Option(String), EtsError) {
///   use users <- try(
///     new("doc_config_key_custom")
///     |> key(encode_user_id, decode_user_id())
///     |> set_string_value()
///     |> create(),
///   )
///   use _ <- try(set(users, UserId(7), "Ada"))
///   get(users, UserId(7))
/// }
///
/// pub fn builtin_value_encoder() -> Result(Table(String, String), EtsError) {
///   // Using built-in encoders
///   new("doc_config_value_builtin")
///   |> set_string_key()
///   |> value(string_encoder, string_decoder())
///   |> create()
/// }
///
/// pub fn encode_user(user: User) -> Dynamic {
///   object([
///     #("name", json.string(user.name)),
///     #("age", json.int(user.age)),
///   ])
///   |> to_string
///   |> dynamic.string
/// }
///
/// pub fn decode_user() -> Decoder(User) {
///   use json_text <- then(decode.string)
///   case parse(json_text, user_from_json()) {
///     Ok(user) -> success(user)
///     Error(reason) -> failure(User("", 0), "User JSON: " <> inspect(reason))
///   }
/// }
///
/// pub fn custom_value_encoder() -> Result(Option(User), EtsError) {
///   use users <- try(
///     new("doc_config_value_custom")
///     |> set_string_key()
///     |> value(encode_user, decode_user())
///     |> create(),
///   )
///   use _ <- try(set(users, "ada", User("Ada", 36)))
///   get(users, "ada")
/// }
///
/// pub fn counter_table() -> Result(Int, EtsError) {
/// ```
///
/// ## See Also
///
/// - `set_string_value()` - Convenience function for string values
/// - `key()` - Set key encoder/decoder
pub fn value(
  config: TableConfig(k, v),
  encoder: fn(v) -> Dynamic,
  decoder: Decoder(v),
) -> TableConfig(k, v) {
  let TableConfig(
    name,
    set_table_type,
    access,
    set_read_concurrency,
    set_write_concurrency,
    compressed,
    key_encoder,
    key_decoder,
    _,
    _,
  ) = config

  TableConfig(
    name: name,
    table_type: set_table_type,
    access: access,
    read_concurrency: set_read_concurrency,
    write_concurrency: set_write_concurrency,
    compressed: compressed,
    key_encoder: key_encoder,
    key_decoder: key_decoder,
    value_encoder: Some(encoder),
    value_decoder: Some(decoder),
  )
}

/// Convenience: Set string key encoding
///
/// Configures the table to use string keys. This is a convenience function
/// that calls `key()` with built-in string encoders.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
///
/// ## Returns
///
/// The updated configuration with string key encoding.
///
/// ## Example
///
/// ### Create a table with String keys <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## See Also
///
/// - `key()` - For custom key types
/// - `set_string_value()` - For string values
pub fn set_string_key(
  config: TableConfig(String, v),
) -> TableConfig(String, v) {
  config
  |> key(string_encoder, string_decoder())
}

/// Convenience: Set string value encoding
///
/// Configures the table to use string values. This is a convenience function
/// that calls `value()` with built-in string encoders.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
///
/// ## Returns
///
/// The updated configuration with string value encoding.
///
/// ## Example
///
/// ### Create a table with String values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L11-L19"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/encoders.{string_decoder, string_encoder}
/// import dream_ets/helpers.{increment}
/// import dream_ets/operations.{get, set}
/// import dream_ets/table.{type EtsError, type Table, get_table_name}
/// import gleam/dynamic.{type Dynamic}
/// import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
/// import gleam/json.{object, parse, to_string}
/// import gleam/option.{type Option}
/// import gleam/result.{try}
/// ```
///
/// ## See Also
///
/// - `value()` - For custom value types
/// - `set_string_key()` - For string keys
pub fn set_string_value(
  config: TableConfig(k, String),
) -> TableConfig(k, String) {
  config
  |> value(string_encoder, string_decoder())
}

/// Convenience: Configure as counter table (String keys, Int values)
///
/// Configures the table for use as a counter with string keys and integer
/// values. This is a convenience function that sets both key and value
/// encoders appropriately.
///
/// ## Parameters
///
/// - `config`: The table configuration to modify
///
/// ## Returns
///
/// The updated configuration ready for use as a counter.
///
/// ## Example
///
/// ### Create a counter table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L197-L207"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn counter_table() -> Result(Int, EtsError) {
///   // Create a counter table
///   use counter <- try(
///     new("doc_config_counter")
///     |> config.counter()
///     |> create(),
///   )
///
///   // Use with increment helpers
///   increment(counter, "homepage")
/// }
/// ```
///
/// ## See Also
///
/// - `helpers.create_counter()` - Even simpler counter creation
/// - `helpers.increment()` - Increment counter values
/// - `helpers.decrement()` - Decrement counter values
pub fn counter(config: TableConfig(String, Int)) -> TableConfig(String, Int) {
  config
  |> set_string_key()
  |> value(int_encoder, int_decoder())
}

/// Create the table from configuration
///
/// Validates the configuration and creates the ETS table. This is the final
/// step in the builder pattern - it actually creates the table in memory.
///
/// ## Parameters
///
/// - `config`: The table configuration with all settings applied
///
/// ## Returns
///
/// - `Ok(Table)`: Successfully created table
/// - `Error(TableAlreadyExists)`: A table with this name already exists
/// - `Error(InvalidKey)`: Key encoder/decoder not set
/// - `Error(InvalidValue)`: Value encoder/decoder not set
/// - `Error(OperationFailed("ETS rejected the table name: system_limit"))`:
///   The name has more than 255 characters. The text after the colon is the
///   reason that ETS gave
///
/// ## Example
///
/// ### Create tables <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_config.gleam#L209-L229"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn create_tables() -> Result(List(String), EtsError) {
///   // Create a simple table
///   use users <- try(
///     new("doc_config_create_users")
///     |> set_string_key()
///     |> set_string_value()
///     |> create(),
///   )
///
///   // Create with custom settings
///   use cache <- try(
///     new("doc_config_create_cache")
///     |> set_read_concurrency(True)
///     |> set_write_concurrency(True)
///     |> set_string_key()
///     |> set_string_value()
///     |> create(),
///   )
///
///   Ok([get_table_name(users), get_table_name(cache)])
/// }
/// ```
///
/// ## Errors
///
/// This function will return an error if:
///
/// 1. A table with the same name already exists
/// 2. Key encoder/decoder was not configured
/// 3. Value encoder/decoder was not configured
/// 4. ETS rejects the table options (`OperationFailed`)
///
/// ## See Also
///
/// - `new()` - Start the builder
/// - `set_string_key()` / `set_string_value()` - Common encoder shortcuts
pub fn create(config: TableConfig(k, v)) -> Result(Table(k, v), EtsError) {
  let TableConfig(
    name,
    _,
    _,
    _,
    _,
    _,
    key_encoder,
    key_decoder,
    value_encoder,
    value_decoder,
  ) = config
  use encode_key <- try(to_result(key_encoder, InvalidKey))
  use decode_key <- try(to_result(key_decoder, InvalidKey))
  use encode_value <- try(to_result(value_encoder, InvalidValue))
  use decode_value <- try(to_result(value_decoder, InvalidValue))
  create_reference(name, build_ets_options(config))
  |> map(new_table(_, name, encode_key, decode_key, encode_value, decode_value))
}

/// Create a native ETS table from Erlang options, for interoperation with
/// code that manages its own reference. Prefer `create` for typed values.
/// Only pass trusted names. Erlang interns each name as an atom.
///
/// ## Example
///
/// ### Check rejected native options <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_reference.gleam"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// import dream_ets/config.{create_reference}
/// import dream_ets/table.{type EtsError}
/// import gleam/dynamic.{string}
/// import gleam/result.{replace}
///
/// pub fn validate_options() -> Result(Nil, EtsError) {
///   create_reference("config_new_table_rejected", [string("not an option")])
///   |> replace(Nil)
/// }
/// ```
pub fn create_reference(
  name: String,
  options: List(Dynamic),
) -> Result(EtsTableRef, EtsError) {
  create_native_table(name, options)
  |> map_error(new_table_error_to_ets_error)
}

fn build_ets_options(config: TableConfig(k, v)) -> List(Dynamic) {
  let TableConfig(
    _,
    set_table_type,
    access,
    set_read_concurrency,
    set_write_concurrency,
    compressed,
    _,
    _,
    _,
    _,
  ) = config

  let type_option = table_type_to_atom(set_table_type)
  let access_option = access_to_atom(access)
  let base_options = [type_option, access_option]

  let options_with_read =
    add_read_concurrency_option(set_read_concurrency, base_options)
  let options_with_write =
    add_write_concurrency_option(set_write_concurrency, options_with_read)
  let options_with_compressed =
    add_compressed_option(compressed, options_with_write)
  let options_with_named = [
    atom.create("named_table") |> atom_to_dynamic,
    ..options_with_compressed
  ]
  options_with_named
}

fn table_type_to_atom(table_type: TableType) -> Dynamic {
  case table_type {
    Set -> atom.create("set") |> atom_to_dynamic
    OrderedSet -> atom.create("ordered_set") |> atom_to_dynamic
    Bag -> atom.create("bag") |> atom_to_dynamic
    DuplicateBag -> atom.create("duplicate_bag") |> atom_to_dynamic
  }
}

fn access_to_atom(access: Access) -> Dynamic {
  case access {
    Public -> atom.create("public") |> atom_to_dynamic
    Protected -> atom.create("protected") |> atom_to_dynamic
    Private -> atom.create("private") |> atom_to_dynamic
  }
}

fn add_read_concurrency_option(
  enabled: Bool,
  options: List(Dynamic),
) -> List(Dynamic) {
  case enabled {
    True -> [create_concurrency_tuple("read_concurrency", True), ..options]
    False -> options
  }
}

fn add_write_concurrency_option(
  enabled: Bool,
  options: List(Dynamic),
) -> List(Dynamic) {
  case enabled {
    True -> [create_concurrency_tuple("write_concurrency", True), ..options]
    False -> options
  }
}

fn add_compressed_option(
  enabled: Bool,
  options: List(Dynamic),
) -> List(Dynamic) {
  case enabled {
    True -> [atom.create("compressed") |> atom_to_dynamic, ..options]
    False -> options
  }
}

fn create_concurrency_tuple(option_name: String, value: Bool) -> Dynamic {
  let key_atom = atom.create(option_name)
  to_dynamic(#(key_atom, value))
}

fn atom_to_dynamic(a: Atom) -> Dynamic {
  to_dynamic(a)
}

fn new_table_error_to_ets_error(error: NewTableError) -> EtsError {
  case error {
    NameInUse -> TableAlreadyExists
    OptionsRejected(message) -> OperationFailed(message)
  }
}
