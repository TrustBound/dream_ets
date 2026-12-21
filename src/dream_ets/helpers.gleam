//// Convenience helpers for common ETS use cases
////
//// This module provides simplified functions for common patterns like counters
//// and string tables. These functions wrap the builder pattern with sensible
//// defaults for frequent use cases.
////
//// ## Quick Start
////
//// ### Count views and cache users <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L15-L24"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// pub fn quick_start() -> Result(#(Int, String), EtsError) {
////   // Create a counter table
////   use counter <- try(create_counter("doc_helpers_page_views"))
////   use count <- try(increment(counter, "homepage"))
////
////   // Create a string-to-string cache
////   use cache <- try(create_string_table("doc_helpers_user_cache"))
////
////   Ok(#(count, get_table_name(cache)))
//// }
//// ```
////
//// ## When to Use Helpers vs. Builder
////
//// **Use helpers when:**
//// - Creating counters (String keys, Int values)
//// - Creating string-to-string tables
//// - You want the simplest possible API
////
//// **Use builder when:**
//// - Custom key/value types
//// - Need specific configuration (concurrency, compression, etc.)
//// - Fine-grained control over table behavior

import dream_ets/config.{counter, create, new, set_string_key, set_string_value}
import dream_ets/internal/native/bindings.{
  type EtsFfiError, InvalidOperation, add_counter_value, to_dynamic,
}
import dream_ets/internal/native/errors.{ffi_error_to_ets_error}
import dream_ets/operations.{get}
import dream_ets/table

/// Create a counter table (String keys, Int values)
///
/// Creates a table optimized for use as a counter with string keys and
/// integer values. This is a convenience function that uses the builder
/// pattern internally with appropriate defaults.
///
/// ## Parameters
///
/// - `name`: A unique name for the counter table
///
/// ## Returns
///
/// - `Ok(Table)`: Successfully created counter table
/// - `Error(TableAlreadyExists)`: A table with this name already exists
/// - `Error(_)`: Other table creation errors
///
/// ## Example
///
/// ### Count page views <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L26-L35"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn count_page_views() -> Result(List(Int), EtsError) {
///   // Create counter
///   use counter <- try(create_counter("doc_helpers_counter"))
///
///   // Increment counters
///   use first <- try(increment(counter, "homepage"))
///   use second <- try(increment(counter, "homepage"))
///   use about <- try(increment(counter, "about"))
///   Ok([first, second, about])
/// }
/// ```
///
/// ## Equivalent Builder Code
///
/// ### Create a counter with the builder <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L37-L44"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn counter_with_builder() -> Result(String, EtsError) {
///   use counter <- try(
///     new("doc_helpers_counter_builder")
///     |> config.counter()
///     |> create(),
///   )
///   Ok(get_table_name(counter))
/// }
/// ```
///
/// ## See Also
///
/// - `increment()` - Increment a counter value
/// - `decrement()` - Decrement a counter value
/// - `add_to_counter()` - Increment by a specific amount
pub fn create_counter(
  name: String,
) -> Result(table.Table(String, Int), table.EtsError) {
  new(name)
  |> counter()
  |> create()
}

/// Create a string-to-string table
///
/// Creates a table with string keys and string values. This is a convenience
/// function for the most common table type - perfect for caches, sessions,
/// and simple key-value stores.
///
/// ## Parameters
///
/// - `name`: A unique name for the table
///
/// ## Returns
///
/// - `Ok(Table)`: Successfully created table
/// - `Error(TableAlreadyExists)`: A table with this name already exists
/// - `Error(_)`: Other table creation errors
///
/// ## Example
///
/// ### Cache a user <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L46-L53"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn cache_user() -> Result(Option(String), EtsError) {
///   // Create cache
///   use cache <- try(create_string_table("doc_helpers_cache"))
///
///   // Use it
///   use _ <- try(set(cache, "user:123", "Alice"))
///   get(cache, "user:123")
/// }
/// ```
///
/// ## Equivalent Builder Code
///
/// ### Create a string table with the builder <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L55-L63"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn string_table_with_builder() -> Result(String, EtsError) {
///   use cache <- try(
///     new("doc_helpers_cache_builder")
///     |> set_string_key()
///     |> set_string_value()
///     |> create(),
///   )
///   Ok(get_table_name(cache))
/// }
/// ```
///
/// ## Use Cases
///
/// - **Caching**: Store API responses, computed values
/// - **Sessions**: Store session IDs and data
/// - **Configuration**: Store config values by key
/// - **User data**: Simple user ID to username mappings
///
/// ## See Also
///
/// - `operations.set()` - Store values
/// - `operations.get()` - Retrieve values
pub fn create_string_table(
  name: String,
) -> Result(table.Table(String, String), table.EtsError) {
  new(name)
  |> set_string_key()
  |> set_string_value()
  |> create()
}

/// Atomically increment a counter value
///
/// Adds 1 to the value of `key` and returns the new value. A key that is not
/// in the table starts at 0, so its first increment returns 1.
///
/// ## Concurrency
///
/// The read, the addition and the write are one ETS operation
/// (`ets:update_counter/4`). Many processes can change the same key at the
/// same time, and no change gets lost.
///
/// ETS adds to the stored value directly, so the table must store its values
/// as plain integers, as `config.counter()` and `encoders.int_encoder` do.
///
/// ## Parameters
///
/// - `table`: A counter table (String keys, Int values)
/// - `key`: The counter key to increment
///
/// ## Returns
///
/// - `Ok(Int)`: The new value after incrementing
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(DecodeError(error))`: The stored value is not an `Int`. The value
///   does not change.
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table, or the table is a bag or
///   duplicate_bag table)
///
/// ## Example
///
/// ### Count requests <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L65-L75"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn count_requests() -> Result(List(Int), EtsError) {
///   use counter <- try(create_counter("doc_helpers_metrics"))
///
///   // The first increment creates the key with value 1
///   use first <- try(increment(counter, "requests"))
///
///   // Later increments add 1
///   use second <- try(increment(counter, "requests"))
///   use third <- try(increment(counter, "requests"))
///   Ok([first, second, third])
/// }
/// ```
///
/// ## See Also
///
/// - `add_to_counter()` - Increment by a specific amount
/// - `decrement()` - Decrement by 1
pub fn increment(
  table: table.Table(String, Int),
  key: String,
) -> Result(Int, table.EtsError) {
  add_to_counter(table, key, 1)
}

/// Atomically increment a counter value by a specific amount
///
/// Adds `amount` to the value of `key` and returns the new value. A key
/// that is not in the table starts at 0, so its first increment returns
/// `amount`. The change is one atomic ETS operation, as for `increment()`.
///
/// ## Parameters
///
/// - `table`: A counter table (String keys, Int values)
/// - `key`: The counter key to increment
/// - `amount`: The amount to add (can be negative to decrement)
///
/// ## Returns
///
/// - `Ok(Int)`: The new value after incrementing
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(DecodeError(error))`: The stored value is not an `Int`. The value
///   does not change.
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table, or the table is a bag or
///   duplicate_bag table)
///
/// ## Example
///
/// ### Add points <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L77-L87"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn add_points() -> Result(List(Int), EtsError) {
///   use counter <- try(create_counter("doc_helpers_scores"))
///
///   // Add 10 points
///   use first <- try(add_to_counter(counter, "player1", 10))
///   use second <- try(add_to_counter(counter, "player1", 10))
///
///   // A negative amount subtracts
///   use third <- try(add_to_counter(counter, "player1", -5))
///   Ok([first, second, third])
/// }
/// ```
///
/// ## Use Cases
///
/// - **Scoring systems**: Add points to player scores
/// - **Batch metrics**: Increment by batch size
/// - **Resource tracking**: Adjust resource counts
///
/// ## See Also
///
/// - `increment()` - Increment by 1
/// - `remove_from_counter()` - Decrement by a specific amount
pub fn add_to_counter(
  table: table.Table(String, Int),
  key: String,
  amount: Int,
) -> Result(Int, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  // A key that is not in the table starts at 0
  let default_object = to_dynamic(#(encoded_key, table.encode_value(table, 0)))
  add_counter_value(
    table.get_table_ref(table),
    encoded_key,
    amount,
    default_object,
  )
  |> handle_counter_result(table, key)
}

/// Atomically decrement a counter value
///
/// Subtracts 1 from the value of `key` and returns the new value. A key
/// that is not in the table starts at 0, so its first decrement returns -1.
/// The change is one atomic ETS operation, as for `increment()`.
///
/// ## Parameters
///
/// - `table`: A counter table (String keys, Int values)
/// - `key`: The counter key to decrement
///
/// ## Returns
///
/// - `Ok(Int)`: The new value after decrementing
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(DecodeError(error))`: The stored value is not an `Int`. The value
///   does not change.
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table, or the table is a bag or
///   duplicate_bag table)
///
/// ## Example
///
/// ### Use widgets <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L89-L99"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn use_widgets() -> Result(List(Int), EtsError) {
///   use counter <- try(create_counter("doc_helpers_inventory"))
///
///   // Set the initial value
///   use _ <- try(set(counter, "widgets", 100))
///
///   // Decrement as items are used
///   use first <- try(decrement(counter, "widgets"))
///   use second <- try(decrement(counter, "widgets"))
///   Ok([first, second])
/// }
/// ```
///
/// ## Use Cases
///
/// - **Inventory tracking**: Decrement stock counts
/// - **Rate limiting**: Decrease remaining quota
/// - **Resource pools**: Track available resources
///
/// ## See Also
///
/// - `remove_from_counter()` - Decrement by a specific amount
/// - `increment()` - Increment by 1
pub fn decrement(
  table: table.Table(String, Int),
  key: String,
) -> Result(Int, table.EtsError) {
  remove_from_counter(table, key, 1)
}

/// Atomically decrement a counter value by a specific amount
///
/// Subtracts `amount` from the value of `key` and returns the new value. A
/// key that is not in the table starts at 0, so its first decrement returns
/// `-amount`. The change is one atomic ETS operation, as for `increment()`.
///
/// ## Parameters
///
/// - `table`: A counter table (String keys, Int values)
/// - `key`: The counter key to decrement
/// - `amount`: The amount to subtract (positive number)
///
/// ## Returns
///
/// - `Ok(Int)`: The new value after decrementing
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(DecodeError(error))`: The stored value is not an `Int`. The value
///   does not change.
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table, or the table is a bag or
///   duplicate_bag table)
///
/// ## Example
///
/// ### Deduct API calls <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_helpers.gleam#L101-L111"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn deduct_api_calls() -> Result(List(Int), EtsError) {
///   use counter <- try(create_counter("doc_helpers_quota"))
///
///   // Set the initial quota
///   use _ <- try(set(counter, "api_calls", 1000))
///
///   // Deduct a batch of API calls
///   use first <- try(remove_from_counter(counter, "api_calls", 100))
///   use second <- try(remove_from_counter(counter, "api_calls", 50))
///   Ok([first, second])
/// }
/// ```
///
/// ## Use Cases
///
/// - **Batch operations**: Deduct multiple units at once
/// - **Credit systems**: Subtract costs
/// - **Quota management**: Track usage against limits
///
/// ## See Also
///
/// - `decrement()` - Decrement by 1
/// - `add_to_counter()` - Increment by a specific amount
pub fn remove_from_counter(
  table: table.Table(String, Int),
  key: String,
  amount: Int,
) -> Result(Int, table.EtsError) {
  add_to_counter(table, key, 0 - amount)
}

// ETS refused the update. When the stored value does not decode as an Int
// (or the key has several values), `get` gives the error that says so.
// Otherwise ETS refused the write itself, for example on a protected table
// of another process.
fn handle_refused_update(
  table: table.Table(String, Int),
  key: String,
  message: String,
) -> Result(Int, table.EtsError) {
  case get(table, key) {
    Ok(_) -> Error(table.OperationFailed(message))
    Error(error) -> Error(error)
  }
}

fn handle_counter_result(
  result: Result(Int, EtsFfiError),
  table: table.Table(String, Int),
  key: String,
) -> Result(Int, table.EtsError) {
  case result {
    Ok(new_value) -> Ok(new_value)
    Error(InvalidOperation(message)) ->
      handle_refused_update(table, key, message)
    Error(other) -> Error(ffi_error_to_ets_error(other))
  }
}
