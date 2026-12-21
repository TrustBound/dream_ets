//// ETS table operations
////
//// This module provides all operations for working with ETS tables. Every
//// function is type-safe and returns `Result` to force explicit error handling.
////
//// ## Quick Start
////
//// ### Set, get and delete <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L21-L30"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// pub fn crud() -> Result(Option(String), EtsError) {
////   // Create table
////   use cache <- try(create_string_table("doc_operations_crud"))
////
////   // Basic CRUD
////   use _ <- try(set(cache, "user:123", "Alice"))
////   use _ <- try(get(cache, "user:123"))
////   use _ <- try(delete(cache, "user:123"))
////   get(cache, "user:123")
//// }
//// ```
////
//// ## Operation Categories
////
//// ### Basic Operations
////
//// - `set()` - Insert or update a key-value pair
//// - `get()` - Retrieve a value by key
//// - `delete()` - Remove a key-value pair
//// - `member()` - Check if a key exists
////
//// ### Advanced Operations
////
//// - `add_if_absent()` - Insert only if key doesn't exist
//// - `take()` - Get and remove atomically
//// - `set_element()` - Update tuple elements in-place
////
//// ### Bulk Operations
////
//// - `keys()` - Get all keys
//// - `values()` - Get all values
//// - `get_pairs()` - Get all key-value pairs
//// - `size()` - Count the stored objects
////
//// ### Table Management
////
//// - `delete_table()` - Remove the entire table
//// - `delete_all_objects()` - Clear all entries
////
//// ### Persistence
////
//// - `save_to_file()` - Save table to disk
//// - `load_from_file()` - Load table from disk
////
//// ### Advanced (Low-level)
////
//// - `match()` - Pattern matching
//// - `match_object()` - Object pattern matching
//// - `select()` - SQL-like queries with match specifications
////
//// ## Error Handling
////
//// All operations return `Result(_, EtsError)`. Common errors:
////
//// - `TableNotFound` - Table was deleted
//// - `DecodeError` - Failed to decode value
//// - `OperationFailed` - General operation failure
////
//// ## Performance Notes
////
//// - `set()`, `get()`, `delete()` - O(1) constant time
//// - `keys()`, `values()`, `get_pairs()` - O(n) iterates entire table
//// - `size()` - O(1): ETS keeps the count of objects
////
//// ## Concurrency
////
//// All operations are safe for concurrent access. Enable `set_read_concurrency`
//// and `set_write_concurrency` in table configuration for better performance
//// under high concurrent load.

import dream_ets/internal/native/bindings.{
  type EtsFfiError, EmptyTable, EndOfTable, SeveralObjects, delete_key, file2tab,
  get_first_key, get_next_key, insert, lookup, remove_one, tab2file, to_dynamic,
} as internal
import dream_ets/internal/native/errors.{ffi_error_to_ets_error}
import dream_ets/table
import dream_ets/table_reference.{type EtsTableRef}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{type DecodeError, DecodeError, at, run}
import gleam/int.{to_string}
import gleam/list.{append, first, fold, length, reverse, try_map}
import gleam/option.{type Option, None, Some}
import gleam/result.{map_error, try, unwrap}

/// Insert or update a key-value pair in the table
///
/// Stores a key-value pair in the table. What happens to a key that is
/// already in the table depends on the table type:
///
/// - `set` and `ordered_set`: the new value replaces the old value.
/// - `bag`: the new value is added next to the old values. A value that the
///   key already has is not added again.
/// - `duplicate_bag`: the new value is always added, also when the key
///   already has the same value.
///
/// A key that is not in the table is added, for every table type.
///
/// This operation is atomic and safe for concurrent access.
///
/// ## Parameters
///
/// - `table`: The table to modify
/// - `key`: The key to set
/// - `value`: The value to associate with the key
///
/// ## Returns
///
/// - `Ok(Nil)`: Successfully set the key-value pair
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table)
///
/// ## Example
///
/// ### Set and replace a value <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L32-L36"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn set_twice(users: Table(String, String)) -> Result(Nil, EtsError) {
///   use _ <- try(set(users, "user:123", "Alice"))
///   // In a set table, this replaces the existing value
///   set(users, "user:123", "Bob")
/// }
/// ```
pub fn set(
  table: table.Table(k, v),
  key: k,
  value: v,
) -> Result(Nil, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let encoded_value = table.encode_value(table, value)
  let object = #(encoded_key, encoded_value)
  let table_ref = table.get_table_ref(table)

  insert(table_ref, to_dynamic(object))
  |> map_error(ffi_error_to_ets_error)
}

/// Lookup a value by key
///
/// Retrieves the value associated with a key. Returns `None` if the key
/// doesn't exist, or `Some(value)` if it does.
///
/// This operation is atomic and safe for concurrent access.
///
/// ## Parameters
///
/// - `table`: The table to query
/// - `key`: The key to look up
///
/// ## Returns
///
/// - `Ok(Some(value))`: Key exists, returns the value
/// - `Ok(None)`: Key doesn't exist
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(DecodeError(error))`: The stored value could not be decoded
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot read the table)
///
/// ## Example
///
/// ### Handle each lookup result <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L38-L44"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn describe_user(users: Table(String, String), key: String) -> String {
///   case get(users, key) {
///     Ok(Some(name)) -> "Found: " <> name
///     Ok(None) -> "User not found"
///     Error(error) -> "Lookup failed: " <> get_message(ets_error_to_error(error))
///   }
/// }
/// ```
pub fn get(
  table: table.Table(k, v),
  key: k,
) -> Result(Option(v), table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  use objects <- try(
    lookup(table_ref, encoded_key) |> map_error(ffi_error_to_ets_error),
  )
  get_single_value(table, objects)
}

/// Get every value stored under a key
///
/// A set or ordered_set table has at most one value for a key. A bag or
/// duplicate_bag table can have more. This function returns all of them, for
/// every table type.
///
/// ## Parameters
///
/// - `table`: The table to query
/// - `key`: The key to look up
///
/// ## Returns
///
/// `Ok(values)`: the values of the key. The list is empty when the key is
/// not in the table.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `DecodeError(error)`: A stored value could not be decoded
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   read the table)
///
/// ## Example
///
/// ### Read every value of a bag key <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L248-L255"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn tags_of_post(
///   tags: Table(String, String),
/// ) -> Result(List(String), EtsError) {
///   // `tags` is a bag table, so one key can have several values
///   use _ <- try(set(tags, "post-1", "gleam"))
///   use _ <- try(set(tags, "post-1", "erlang"))
///   get_all(tags, "post-1")
/// }
/// ```
///
/// ## See Also
///
/// - `get()` - Read the one value of a key
/// - `remove_all_values()` - Read and remove every value of a key
pub fn get_all(
  table: table.Table(k, v),
  key: k,
) -> Result(List(v), table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  case lookup(table_ref, encoded_key) {
    Ok(dyn_objects) -> parse_objects(table, dyn_objects)
    Error(error) -> Error(ffi_error_to_ets_error(error))
  }
}

/// Delete a key from the table
///
/// Removes a key-value pair from the table. If the key doesn't exist,
/// this is a no-op (no error).
///
/// This operation is atomic and safe for concurrent access.
///
/// ## Parameters
///
/// - `table`: The table to modify
/// - `key`: The key to delete
///
/// ## Returns
///
/// - `Ok(Nil)`: Successfully deleted (or key didn't exist)
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table)
///
/// ## Example
///
/// ### Delete a key <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L46-L48"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn remove_user(users: Table(String, String)) -> Result(Nil, EtsError) {
///   delete(users, "user:123")
/// }
/// ```
pub fn delete(table: table.Table(k, v), key: k) -> Result(Nil, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  delete_key(table_ref, encoded_key)
  |> map_error(ffi_error_to_ets_error)
}

/// Check if a key exists in the table
///
/// Returns `Ok(True)` if the key exists in the table, `Ok(False)` otherwise.
/// This is more efficient than `get()` when you only need to check existence
/// without retrieving the value.
///
/// ## Parameters
///
/// - `table`: The table to query
/// - `key`: The key to check
///
/// ## Returns
///
/// - `Ok(True)`: Key exists in the table
/// - `Ok(False)`: Key doesn't exist
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot read the table)
///
/// ## Example
///
/// ### Check whether a user exists <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_member.gleam#L13-L20"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn describe_user(users: Table(String, String), user_id: String) -> String {
///   case member(users, user_id) {
///     Ok(True) -> user_id <> " exists"
///     Ok(False) -> user_id <> " does not exist"
///     Error(TableNotFound) -> "The table was deleted"
///     Error(other) -> "Check failed: " <> get_message(ets_error_to_error(other))
///   }
/// }
/// ```
///
/// ## Performance
///
/// `member()` is faster than `get()` because it doesn't need to decode
/// the value. Use it when you only care about existence.
///
/// ## See Also
///
/// - `get()` - Retrieve the value if you need it
/// - `add_if_absent()` - Insert only if key doesn't exist
pub fn member(
  table: table.Table(k, v),
  key: k,
) -> Result(Bool, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  internal.member(table_ref, encoded_key)
  |> map_error(ffi_error_to_ets_error)
}

/// Delete the entire table
///
/// Permanently deletes the table and all its data. After calling this,
/// the table cannot be used for any operations.
///
/// ## Parameters
///
/// - `table`: The table to delete
///
/// ## Returns
///
/// - `Ok(Nil)`: Successfully deleted
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   already deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process does not own the table)
///
/// ## Example
///
/// ### Delete a table <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L50-L52"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn drop_table(users: Table(String, String)) -> Result(Nil, EtsError) {
///   delete_table(users)
/// }
/// ```
pub fn delete_table(table: table.Table(k, v)) -> Result(Nil, table.EtsError) {
  let table_ref = table.get_table_ref(table)
  internal.delete_table(table_ref)
  |> map_error(ffi_error_to_ets_error)
}

/// Get the number of objects in the table
///
/// Returns the number of objects stored in the table. In a `set` or
/// `ordered_set` table, that is the number of keys. In a `bag` or
/// `duplicate_bag` table, each value of a key counts, so a key with two values
/// counts as 2.
///
/// The count comes from the table information of ETS (`ets:info`), in
/// constant time. It does not walk the table.
///
/// ## Parameters
///
/// - `table`: The table to count
///
/// ## Returns
///
/// - `Ok(Int)`: The number of objects in the table (>= 0)
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   is a private table of another process, which the calling process cannot
///   read
///
/// ## Example
///
/// ### Show the table size <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L54-L59"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn describe_size(users: Table(String, String)) -> String {
///   case size(users) {
///     Ok(count) -> "Table has " <> to_string(count) <> " entries"
///     Error(error) -> "Size failed: " <> get_message(ets_error_to_error(error))
///   }
/// }
/// ```
///
/// ## See Also
///
/// - `keys()` - If you need the keys
/// - `member()` - Check single key existence (O(1))
pub fn size(table: table.Table(k, v)) -> Result(Int, table.EtsError) {
  internal.size(table.get_table_ref(table))
  |> map_error(ffi_error_to_ets_error)
}

/// Get all keys from the table
///
/// Returns a list of all keys in the table. The order is undefined and
/// may vary between calls.
///
/// **Performance Note**: This function iterates the entire table, which
/// can be slow for large tables. Consider using iteration patterns if
/// you don't need all keys at once.
///
/// ## Parameters
///
/// - `table`: The table to get keys from
///
/// ## Returns
///
/// - `Ok(List)`: All keys successfully decoded
/// - `Error(DecodeError)`: A key failed to decode (data corruption or encoder mismatch)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot read the table)
///
/// ## Example
///
/// ### List the keys <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L61-L66"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn list_keys(users: Table(String, String)) -> List(String) {
///   case keys(users) {
///     Ok(all_keys) -> map(all_keys, fn(key) { "Key: " <> key })
///     Error(error) -> ["Keys failed: " <> get_message(ets_error_to_error(error))]
///   }
/// }
/// ```
pub fn keys(table: table.Table(k, v)) -> Result(List(k), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  get_all_keys(table, table_ref)
}

/// Get all values from the table
///
/// Returns a list of all values in the table. The order is undefined and
/// may vary between calls.
///
/// **Performance Note**: This function iterates the entire table, which
/// can be slow for large tables. Consider using iteration patterns if
/// you don't need all values at once.
///
/// ## Parameters
///
/// - `table`: The table to get values from
///
/// ## Returns
///
/// - `Ok(List)`: All values successfully decoded
/// - `Error(DecodeError)`: A value failed to decode (data corruption or encoder mismatch)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot read the table)
///
/// ## Example
///
/// ### Use every value <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L68-L74"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn count_characters(users: Table(String, String)) -> Result(Int, EtsError) {
///   case values(users) {
///     Ok(all_values) ->
///       Ok(fold(all_values, 0, fn(total, value) { total + length(value) }))
///     Error(error) -> Error(error)
///   }
/// }
/// ```
pub fn values(table: table.Table(k, v)) -> Result(List(v), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  get_all_values(table, table_ref)
}

/// Convert table to a list of key-value pairs
///
/// Returns a list of all key-value pairs in the table as tuples.
/// The order is undefined and may vary between calls.
///
/// **Performance Note**: This function iterates the entire table, which
/// can be slow for large tables.
///
/// ## Parameters
///
/// - `table`: The table to convert
///
/// ## Returns
///
/// - `Ok(List)`: All key-value pairs successfully decoded
/// - `Error(DecodeError)`: A key or value failed to decode (data corruption or encoder mismatch)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot read the table)
///
/// ## Example
///
/// ### List the pairs <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L76-L81"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn list_pairs(users: Table(String, String)) -> List(String) {
///   case get_pairs(users) {
///     Ok(pairs) -> map(pairs, fn(pair) { pair.0 <> " => " <> pair.1 })
///     Error(error) -> ["List failed: " <> get_message(ets_error_to_error(error))]
///   }
/// }
/// ```
pub fn get_pairs(
  table: table.Table(k, v),
) -> Result(List(#(k, v)), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  get_all_pairs(table, table_ref)
}

/// Insert only if the key doesn't exist
///
/// Atomically inserts a key-value pair only if the key doesn't already exist.
/// This is the atomic equivalent of "check then insert" and is safe for
/// concurrent access without race conditions.
///
/// ## Parameters
///
/// - `table`: The table to modify
/// - `key`: The key to insert
/// - `value`: The value to associate with the key
///
/// ## Returns
///
/// - `Ok(True)`: Key was inserted successfully (didn't exist before)
/// - `Ok(False)`: Key already existed, no change made
/// - `Error(TableNotFound)`: The table does not exist (for example, it was
///   deleted)
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table)
///
/// ## Example
///
/// ### Create a user once <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L83-L89"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn create_user(users: Table(String, String)) -> String {
///   case add_if_absent(users, "user:123", "Alice") {
///     Ok(True) -> "User created"
///     Ok(False) -> "User already exists"
///     Error(error) -> "Insert failed: " <> get_message(ets_error_to_error(error))
///   }
/// }
/// ```
///
/// ## Use Cases
///
/// ### Preventing Duplicate Registrations <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L91-L102"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn register_user(
///   users: Table(String, String),
///   user_id: String,
///   name: String,
/// ) -> Result(String, String) {
///   case add_if_absent(users, user_id, name) {
///     Ok(True) -> Ok("User registered")
///     Ok(False) -> Error("User ID already taken")
///     Error(error) ->
///       Error("Database error: " <> get_message(ets_error_to_error(error)))
///   }
/// }
/// ```
///
/// ### Distributed Locks <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L104-L115"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn acquire_lock(
///   locks: Table(String, String),
///   resource_id: String,
///   owner_id: String,
/// ) -> Result(String, String) {
///   case add_if_absent(locks, resource_id, owner_id) {
///     Ok(True) -> Ok("Lock acquired")
///     Ok(False) -> Error("Resource locked by another process")
///     Error(error) ->
///       Error("Lock system error: " <> get_message(ets_error_to_error(error)))
///   }
/// }
/// ```
///
/// ## Why Not Use `member()` + `set()`?
///
/// ### Member and set, compared with add_if_absent <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_insert_new_race.gleam#L10-L30"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// // Race condition: another process can insert the key between the two calls
/// pub fn insert_if_missing_with_member(
///   users: Table(String, String),
///   key: String,
///   value: String,
/// ) -> Result(Bool, EtsError) {
///   use exists <- try(member(users, key))
///   case exists {
///     True -> Ok(False)
///     False -> set(users, key, value) |> replace(True)
///   }
/// }
///
/// // Atomic: safe for concurrent access
/// pub fn insert_if_missing(
///   users: Table(String, String),
///   key: String,
///   value: String,
/// ) -> Result(Bool, EtsError) {
///   add_if_absent(users, key, value)
/// }
/// ```
///
/// ## See Also
///
/// - `set()` - Insert or update (always succeeds)
/// - `member()` - Check existence only
pub fn add_if_absent(
  table: table.Table(k, v),
  key: k,
  value: v,
) -> Result(Bool, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let encoded_value = table.encode_value(table, value)
  let object = #(encoded_key, encoded_value)
  let table_ref = table.get_table_ref(table)

  internal.add_if_absent(table_ref, to_dynamic(object))
  |> map_error(ffi_error_to_ets_error)
}

/// Lookup and delete a key-value pair atomically
///
/// Retrieves a value and removes it from the table in a single atomic operation.
/// This is safer than separate `get()` + `delete()` calls for concurrent access.
///
/// ## Parameters
///
/// - `table`: The table to modify
/// - `key`: The key to take and remove
///
/// ## Returns
///
/// - `Ok(Some(value))`: Key existed, returns the value (now removed from table)
/// - `Ok(None)`: Key didn't exist (table unchanged)
/// - `Error(EtsError)`: An error occurred during retrieval or deletion
/// - `Error(OperationFailed("ETS refused the operation: badarg"))`: The table
///   exists, but ETS refused the operation (for example, the calling
///   process cannot write to the table)
///
/// ## Example
///
/// ### Take a job <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L117-L124"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn take_job(jobs: Table(String, String)) -> String {
///   case take(jobs, "job:123") {
///     // The job is now removed from the queue
///     Ok(Some(job)) -> "Processing " <> job
///     Ok(None) -> "Job not found"
///     Error(error) -> "Take failed: " <> get_message(ets_error_to_error(error))
///   }
/// }
/// ```
///
/// ## Use Cases
///
/// ### Work Queue <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L126-L137"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn claim_next_job(
///   queue: Table(String, String),
///   worker_id: String,
/// ) -> String {
///   case take(queue, "next_job") {
///     // This worker claimed the job atomically
///     Ok(Some(job)) -> worker_id <> " claimed " <> job
///     // No jobs available
///     Ok(None) -> worker_id <> " found no job"
///     Error(error) -> "Queue error: " <> get_message(ets_error_to_error(error))
///   }
/// }
/// ```
///
/// ### Cache Eviction <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L139-L149"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn evict_entry(
///   cache: Table(String, String),
///   key: String,
/// ) -> Result(String, String) {
///   case take(cache, key) {
///     Ok(Some(old_value)) -> Ok(old_value)
///     Ok(None) -> Error("Key not in cache")
///     Error(error) ->
///       Error("Cache error: " <> get_message(ets_error_to_error(error)))
///   }
/// }
/// ```
///
/// ### Token Consumption <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L151-L162"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn use_token(
///   tokens: Table(String, String),
///   token_id: String,
/// ) -> Result(String, String) {
///   case take(tokens, token_id) {
///     // A token can be used only once
///     Ok(Some(token_data)) -> Ok(token_data)
///     Ok(None) -> Error("Invalid or already used token")
///     Error(error) ->
///       Error("Token system error: " <> get_message(ets_error_to_error(error)))
///   }
/// }
/// ```
///
/// ## Why Not Use `get()` + `delete()`?
///
/// ### get and delete, compared with take <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L164-L180"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// // Race condition: another process can change the value between get and delete
/// pub fn get_then_delete(
///   cache: Table(String, String),
///   key: String,
/// ) -> Result(Option(String), EtsError) {
///   use value <- try(get(cache, key))
///   use _ <- try(delete(cache, key))
///   Ok(value)
/// }
///
/// // Atomic: get and delete in one operation
/// pub fn take_value(
///   cache: Table(String, String),
///   key: String,
/// ) -> Result(Option(String), EtsError) {
///   take(cache, key)
/// }
/// ```
///
/// ## See Also
///
/// - `get()` - Retrieve without deleting
/// - `delete()` - Delete without retrieving
/// - `add_if_absent()` - Insert only if doesn't exist
pub fn take(
  table: table.Table(k, v),
  key: k,
) -> Result(Option(v), table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  use objects <- try(
    remove_one(table_ref, encoded_key) |> map_error(take_error_to_ets_error),
  )
  get_single_value(table, objects)
}

/// Read and remove every value stored under a key
///
/// The read and the removal are one ETS operation, for every table type.
///
/// ## Parameters
///
/// - `table`: The table to take from
/// - `key`: The key to take
///
/// ## Returns
///
/// `Ok(values)`: the values that were removed. The list is empty when the
/// key is not in the table.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `DecodeError(error)`: A stored value could not be decoded. The values
///   are removed.
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   write to the table)
///
/// ## Example
///
/// ### Remove every value of a bag key <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L257-L262"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn remove_tags(
///   tags: Table(String, String),
/// ) -> Result(List(String), EtsError) {
///   // Read and remove every value of the key in one operation
///   remove_all_values(tags, "post-1")
/// }
/// ```
///
/// ## See Also
///
/// - `take()` - Read and remove the one value of a key
/// - `get_all()` - Read every value of a key
pub fn remove_all_values(
  table: table.Table(k, v),
  key: k,
) -> Result(List(v), table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  case internal.take(table_ref, encoded_key) {
    Ok(dyn_objects) -> parse_objects(table, dyn_objects)
    Error(error) -> Error(ffi_error_to_ets_error(error))
  }
}

/// Replace one element of the object stored under a key
///
/// Changes the element at position `pos` of the stored object in place. The
/// object of a table is `{key, value}`, so position 2 is the value. The new
/// element is a `Dynamic`, so the decoder of the table must be able to read it.
/// This is a low-level function. Most code uses `set` instead.
///
/// ## Parameters
///
/// - `table`: The table to update
/// - `key`: The key of the object
/// - `pos`: The 1-based position of the element to replace
/// - `value`: The new element
///
/// ## Returns
///
/// - `Ok(True)`: the element was replaced
/// - `Ok(False)`: the key is not in the table, and nothing changed
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist, or no object has this key
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   write to the table, or `pos` is not a position of the object)
///
/// ## Example
///
/// ### Replace a value in place <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L182-L189"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn replace_value(
///   users: Table(String, String),
/// ) -> Result(Option(String), EtsError) {
///   use _ <- try(set(users, "user:123", "Alice"))
///   // Position 2 is the value in the {key, value} object
///   use _ <- try(set_element(users, "user:123", 2, dynamic.string("Bob")))
///   get(users, "user:123")
/// }
/// ```
///
/// ## See Also
///
/// - `set()` - Store a whole value
/// - [ets:update_element/3](https://www.erlang.org/doc/apps/stdlib/ets.html#update_element/3)
pub fn set_element(
  table: table.Table(k, v),
  key: k,
  pos: Int,
  value: Dynamic,
) -> Result(Bool, table.EtsError) {
  let encoded_key = table.encode_key(table, key)
  let table_ref = table.get_table_ref(table)

  internal.set_element(table_ref, encoded_key, pos, value)
  |> map_error(ffi_error_to_ets_error)
}

/// Delete every object from the table
///
/// Removes all objects and keeps the table, so you can use it again.
///
/// ## Parameters
///
/// - `table`: The table to clear
///
/// ## Returns
///
/// `Ok(Nil)` when the table is empty.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   write to the table)
///
/// ## Example
///
/// ### Clear a cache <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L191-L196"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn clear_cache(cache: Table(String, String)) -> Result(Int, EtsError) {
///   use _ <- try(set(cache, "a", "1"))
///   use _ <- try(delete_all_objects(cache))
///   // The table still exists, and it is empty
///   size(cache)
/// }
/// ```
///
/// ## See Also
///
/// - `delete()` - Delete one key
/// - `delete_table()` - Delete the whole table
pub fn delete_all_objects(
  table: table.Table(k, v),
) -> Result(Nil, table.EtsError) {
  let table_ref = table.get_table_ref(table)
  internal.delete_all_objects(table_ref)
  |> map_error(ffi_error_to_ets_error)
}

/// Find the objects that match an Erlang match pattern
///
/// Returns the bound variables (`'$1'`, `'$2'`, ...) of each matching object,
/// as one list for each object. This is a low-level function. Most code uses
/// `get`, `keys` or `values` instead.
///
/// ## Parameters
///
/// - `table`: The table to search
/// - `pattern`: An Erlang match pattern as a `Dynamic`
///
/// ## Returns
///
/// `Ok` with the bound variables of each matching object.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   read the table)
///
/// ## Example
///
/// ### Bind the key and the value of each object <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L198-L208"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn match_pairs(
///   users: Table(String, String),
/// ) -> Result(List(Dynamic), EtsError) {
///   // The pattern {'$1', '$2'} binds the key and the value of each object
///   let pattern =
///     array([
///       to_dynamic(create("$1")),
///       to_dynamic(create("$2")),
///     ])
///   match(users, pattern)
/// }
/// ```
///
/// ## See Also
///
/// - `match_object()` - Return the whole objects
/// - [ets:match/2](https://www.erlang.org/doc/apps/stdlib/ets.html#match/2)
pub fn match(
  table: table.Table(k, v),
  pattern: Dynamic,
) -> Result(List(Dynamic), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  internal.match(table_ref, pattern)
  |> map_error(ffi_error_to_ets_error)
}

/// Find the whole objects that match an Erlang match pattern
///
/// Returns each matching `{key, value}` object. This is a low-level function.
/// Most code uses `get` or `get_pairs` instead.
///
/// ## Parameters
///
/// - `table`: The table to search
/// - `pattern`: An Erlang match pattern as a `Dynamic`
///
/// ## Returns
///
/// `Ok` with each matching object.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   read the table)
///
/// ## Example
///
/// ### Find the objects with one value <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L210-L216"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn match_alice(
///   users: Table(String, String),
/// ) -> Result(List(Dynamic), EtsError) {
///   // The pattern {'_', <<"Alice">>} matches every object with the value Alice
///   let pattern = array([to_dynamic(create("_")), dynamic.string("Alice")])
///   match_object(users, pattern)
/// }
/// ```
///
/// ## See Also
///
/// - `match()` - Return only the bound variables
/// - [ets:match_object/2](https://www.erlang.org/doc/apps/stdlib/ets.html#match_object/2)
pub fn match_object(
  table: table.Table(k, v),
  pattern: Dynamic,
) -> Result(List(Dynamic), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  internal.match_object(table_ref, pattern)
  |> map_error(ffi_error_to_ets_error)
}

/// Query the table with an Erlang match specification
///
/// Returns the result of the match specification for each matching object.
/// This is a low-level function for complex queries.
///
/// ## Parameters
///
/// - `table`: The table to query
/// - `match_spec`: An Erlang match specification as a `Dynamic`
///
/// ## Returns
///
/// `Ok` with the results of the match specification.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `OperationFailed("ETS refused the operation: badarg")`: The table exists,
///   but ETS refused the operation (for example, the calling process cannot
///   read the table, or the match specification is not valid)
///
/// ## Example
///
/// ### Select every value <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L218-L234"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn select_values(
///   users: Table(String, String),
/// ) -> Result(List(Dynamic), EtsError) {
///   // [{{'$1', '$2'}, [], ['$2']}] returns the value of each object
///   let match_spec =
///     dynamic.list([
///       array([
///         array([
///           to_dynamic(create("$1")),
///           to_dynamic(create("$2")),
///         ]),
///         dynamic.list([]),
///         dynamic.list([to_dynamic(create("$2"))]),
///       ]),
///     ])
///   select(users, match_spec)
/// }
/// ```
///
/// ## See Also
///
/// - `match()` - Use a match pattern
/// - [ets:select/2](https://www.erlang.org/doc/apps/stdlib/ets.html#select/2)
pub fn select(
  table: table.Table(k, v),
  match_spec: Dynamic,
) -> Result(List(Dynamic), table.EtsError) {
  let table_ref = table.get_table_ref(table)
  internal.select(table_ref, match_spec)
  |> map_error(ffi_error_to_ets_error)
}

/// Save the table to a file
///
/// Writes every object of the table to `filename` with `ets:tab2file/2`. Load
/// the file again with `load_from_file`.
///
/// ## Parameters
///
/// - `table`: The table to save
/// - `filename`: The path of the file to write
///
/// ## Returns
///
/// `Ok(Nil)` when the file is written.
///
/// ## Errors
///
/// - `TableNotFound`: The table does not exist (for example, it was deleted)
/// - `OperationFailed(reason)`: The file could not be written, or the calling
///   process cannot read the table. The reason is the Erlang error, for example
///   `{file_error,"/missing/table.ets",enoent}`
///
/// ## Example
///
/// ### Save a table and load it again <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L236-L246"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn save_and_load(
///   users: Table(String, String),
///   filename: String,
/// ) -> Result(Option(String), EtsError) {
///   use _ <- try(set(users, "user:123", "Alice"))
///   use _ <- try(save_to_file(users, filename))
///   use _ <- try(delete_table(users))
///   use _ <- try(load_from_file(filename))
///   // The loaded table has the same name, so `users` finds it again
///   get(users, "user:123")
/// }
/// ```
///
/// ## See Also
///
/// - `load_from_file()` - Load the file again
pub fn save_to_file(
  table: table.Table(k, v),
  filename: String,
) -> Result(Nil, table.EtsError) {
  let table_ref = table.get_table_ref(table)
  tab2file(table_ref, filename)
  |> map_error(ffi_error_to_ets_error)
}

/// Load a table from a file
///
/// Creates the table that `save_to_file` wrote, with the same name and the same
/// objects. It returns a raw table reference without type information. A named
/// table is found by its name, so a `Table` value that you made for that name
/// reads the loaded table.
///
/// ## Parameters
///
/// - `filename`: The path of the file to read
///
/// ## Returns
///
/// `Ok` with the reference of the loaded table.
///
/// ## Errors
///
/// - `OperationFailed(reason)`: The file could not be read, or a table with
///   the same name exists (`cannot_create_table`). The reason is the Erlang error.
///
/// ## Example
///
/// ### Save a table and load it again <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_operations.gleam#L236-L246"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn save_and_load(
///   users: Table(String, String),
///   filename: String,
/// ) -> Result(Option(String), EtsError) {
///   use _ <- try(set(users, "user:123", "Alice"))
///   use _ <- try(save_to_file(users, filename))
///   use _ <- try(delete_table(users))
///   use _ <- try(load_from_file(filename))
///   // The loaded table has the same name, so `users` finds it again
///   get(users, "user:123")
/// }
/// ```
///
/// ## See Also
///
/// - `save_to_file()` - Write the file
pub fn load_from_file(filename: String) -> Result(EtsTableRef, table.EtsError) {
  file2tab(filename)
  |> map_error(ffi_error_to_ets_error)
}

// Private helper functions

fn take_error_to_ets_error(error: EtsFfiError) -> table.EtsError {
  case error {
    SeveralObjects(count) ->
      create_multiple_values_error(count, "remove_all_values")
    other -> ffi_error_to_ets_error(other)
  }
}

fn get_single_value(
  table: table.Table(k, v),
  objects: List(Dynamic),
) -> Result(Option(v), table.EtsError) {
  case objects {
    [] -> Ok(None)
    [object] -> get_optional_value(table, object)
    many -> Error(create_multiple_values_error(length(many), "get_all"))
  }
}

fn get_optional_value(
  table: table.Table(k, v),
  object: Dynamic,
) -> Result(Option(v), table.EtsError) {
  use value <- try(get_tuple_value(object))
  decode_value_to_option(table, value)
}

fn parse_objects(
  table: table.Table(k, v),
  objects: List(Dynamic),
) -> Result(List(v), table.EtsError) {
  try_map(objects, parse_value(table, _))
}

fn parse_value(
  table: table.Table(k, v),
  object: Dynamic,
) -> Result(v, table.EtsError) {
  use value <- try(get_tuple_value(object))
  table.parse_value(table, value) |> map_error(table.DecodeError)
}

// The error of `get` and `take` for a key with more than one value.
fn create_multiple_values_error(
  count: Int,
  function: String,
) -> table.EtsError {
  table.OperationFailed(
    "the key has " <> to_string(count) <> " values, use " <> function,
  )
}

fn get_tuple_value(dyn_object: Dynamic) -> Result(Dynamic, table.EtsError) {
  // ETS returns tuples as {Key, Value} in Erlang
  // When decoded through Dynamic, we need to extract the second element (index 1)
  // Use decode.at to access tuple elements
  run(dyn_object, at([1], decode.dynamic))
  |> map_error(get_first_decode_error)
}

/// A failed decode always reports at least one error. The fallback value
/// only makes the function total.
fn get_first_decode_error(errors: List(DecodeError)) -> table.EtsError {
  errors
  |> first
  |> unwrap(DecodeError("tuple", "failed to extract value", []))
  |> table.DecodeError
}

fn decode_value_to_option(
  table: table.Table(k, v),
  dyn_value: Dynamic,
) -> Result(Option(v), table.EtsError) {
  case table.parse_value(table, dyn_value) {
    Ok(value) -> Ok(Some(value))
    Error(decode_error) -> Error(table.DecodeError(decode_error))
  }
}

fn get_all_keys(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
) -> Result(List(k), table.EtsError) {
  case get_first_key(table_ref) {
    Ok(first_dyn_key) -> get_keys_from_first(table, table_ref, first_dyn_key)
    Error(EmptyTable) -> Ok([])
    Error(error) -> Error(ffi_error_to_ets_error(error))
  }
}

fn get_keys_from_first(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
  first_dyn_key: Dynamic,
) -> Result(List(k), table.EtsError) {
  case table.parse_key(table, first_dyn_key) {
    Ok(first_key) ->
      get_remaining_keys(table, table_ref, first_dyn_key, [first_key])
    Error(decode_error) -> Error(table.DecodeError(decode_error))
  }
}

fn get_remaining_keys(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
  current_dyn_key: Dynamic,
  collected: List(k),
) -> Result(List(k), table.EtsError) {
  case get_next_key(table_ref, current_dyn_key) {
    Error(EndOfTable) -> Ok(reverse(collected))
    Error(error) -> Error(ffi_error_to_ets_error(error))
    Ok(key) -> add_next_key(table, table_ref, key, collected)
  }
}

fn add_next_key(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
  key: Dynamic,
  collected: List(k),
) -> Result(List(k), table.EtsError) {
  use decoded <- try(
    table.parse_key(table, key) |> map_error(table.DecodeError),
  )
  get_remaining_keys(table, table_ref, key, [decoded, ..collected])
}

// A key can disappear between the walk and the lookup.
fn get_existing_values(
  table: table.Table(k, v),
  key: k,
) -> Result(List(v), table.EtsError) {
  case get_all(table, key) {
    Ok([]) ->
      Error(table.OperationFailed(
        "Key disappeared during iteration (concurrent delete?)",
      ))
    result -> result
  }
}

fn get_all_values(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
) -> Result(List(v), table.EtsError) {
  use keys_list <- try(get_all_keys(table, table_ref))
  get_values_for_keys(table, keys_list, [])
}

fn get_values_for_keys(
  table: table.Table(k, v),
  keys: List(k),
  collected: List(v),
) -> Result(List(v), table.EtsError) {
  case keys {
    [] -> Ok(reverse(collected))
    [key, ..rest] -> add_values_for_key(table, key, rest, collected)
  }
}

fn add_values_for_key(
  table: table.Table(k, v),
  key: k,
  rest: List(k),
  collected: List(v),
) -> Result(List(v), table.EtsError) {
  use values <- try(get_existing_values(table, key))
  get_values_for_keys(table, rest, append(reverse(values), collected))
}

fn get_all_pairs(
  table: table.Table(k, v),
  table_ref: EtsTableRef,
) -> Result(List(#(k, v)), table.EtsError) {
  use keys_list <- try(get_all_keys(table, table_ref))
  get_pairs_for_keys(table, keys_list, [])
}

fn get_pairs_for_keys(
  table: table.Table(k, v),
  keys: List(k),
  collected: List(#(k, v)),
) -> Result(List(#(k, v)), table.EtsError) {
  case keys {
    [] -> Ok(reverse(collected))
    [key, ..rest] -> add_pairs_for_key(table, key, rest, collected)
  }
}

fn add_pairs_for_key(
  table: table.Table(k, v),
  key: k,
  rest: List(k),
  collected: List(#(k, v)),
) -> Result(List(#(k, v)), table.EtsError) {
  use values <- try(get_existing_values(table, key))
  get_pairs_for_keys(
    table,
    rest,
    fold(values, collected, fn(pairs, value) { add_pair(key, pairs, value) }),
  )
}

fn add_pair(key: k, pairs: List(#(k, v)), value: v) -> List(#(k, v)) {
  [#(key, value), ..pairs]
}
