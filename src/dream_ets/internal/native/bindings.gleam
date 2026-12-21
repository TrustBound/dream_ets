//// Internal ETS operations
////
//// Low-level wrappers around FFI. No public API.

import dream_ets/table_reference.{type EtsTableRef}
import gleam/dynamic.{type Dynamic}
import gleam/result.{map}

pub type EtsFfiError {
  /// The key has more than one object, and the operation needs one
  SeveralObjects(Int)
  /// The table does not exist (for example, it was deleted)
  TableNotFound
  InvalidOperation(String)
  EmptyTable
  EndOfTable
}

/// Why ETS did not create a table.
pub type NewTableError {
  /// A named table with this name already exists.
  NameInUse
  /// ETS rejected the table options. The message gives the reason.
  OptionsRejected(String)
}

@external(erlang, "internal_ffi", "ets_match")
pub fn run_match_operation(
  table_id: Int,
  pattern: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_match_object")
pub fn run_match_object_operation(
  table_id: Int,
  pattern: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_select")
pub fn run_select_operation(
  table_id: Int,
  match_spec: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_tab2file")
pub fn run_tab2file_operation(
  table_id: Int,
  filename: String,
) -> Result(Nil, EtsFfiError)

@external(erlang, "internal_ffi", "ets_file2tab")
pub fn run_file2tab_operation(filename: String) -> Result(Int, EtsFfiError)

@external(erlang, "internal_ffi", "ets_insert")
pub fn run_insert_operation(
  table_id: Int,
  object: Dynamic,
) -> Result(Nil, EtsFfiError)

@external(erlang, "internal_ffi", "ets_lookup")
pub fn run_lookup_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_delete_table")
pub fn run_delete_table_operation(table_id: Int) -> Result(Nil, EtsFfiError)

@external(erlang, "internal_ffi", "ets_delete_key")
pub fn run_delete_key_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(Nil, EtsFfiError)

@external(erlang, "internal_ffi", "ets_delete_all_objects")
pub fn run_delete_all_objects_operation(
  table_id: Int,
) -> Result(Nil, EtsFfiError)

@external(erlang, "internal_ffi", "ets_first")
pub fn run_first_operation(table_id: Int) -> Result(Dynamic, EtsFfiError)

@external(erlang, "internal_ffi", "ets_next")
pub fn run_next_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(Dynamic, EtsFfiError)

@external(erlang, "internal_ffi", "ets_member")
pub fn run_member_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(Bool, EtsFfiError)

@external(erlang, "internal_ffi", "ets_insert_new")
pub fn run_insert_new_operation(
  table_id: Int,
  object: Dynamic,
) -> Result(Bool, EtsFfiError)

@external(erlang, "internal_ffi", "ets_take")
pub fn run_take_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_take_one")
pub fn run_take_one_operation(
  table_id: Int,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError)

@external(erlang, "internal_ffi", "ets_update_element")
pub fn run_update_element_operation(
  table_id: Int,
  key: Dynamic,
  update_tuple: Dynamic,
) -> Result(Bool, EtsFfiError)

@external(erlang, "internal_ffi", "ets_update_counter")
pub fn run_update_counter_operation(
  table_id: Int,
  key: Dynamic,
  amount: Int,
  default_object: Dynamic,
) -> Result(Int, EtsFfiError)

@external(erlang, "internal_ffi", "ets_size")
pub fn run_size_operation(table_id: Int) -> Result(Int, EtsFfiError)

@external(erlang, "internal_ffi", "to_dynamic")
pub fn to_dynamic(value: a) -> Dynamic

@external(erlang, "internal_ffi", "wrap_table_ref")
pub fn table_id_to_reference(table_id: Int) -> EtsTableRef

@external(erlang, "internal_ffi", "unwrap_table_ref")
pub fn reference_to_table_id(table: EtsTableRef) -> Int

/// Creates a table with the given name and options. Returns
/// `Error(NameInUse)` when a named table with this name already exists, and
/// `Error(OptionsRejected(message))` when ETS rejects the name (it has more
/// than 255 characters) or the options.
pub fn create_native_table(
  name: String,
  options: List(Dynamic),
) -> Result(EtsTableRef, NewTableError) {
  run_new_operation(name, options)
  |> map(build_table_reference)
}

pub fn insert(table: EtsTableRef, object: Dynamic) -> Result(Nil, EtsFfiError) {
  let table_id = get_table_id(table)
  run_insert_operation(table_id, object)
}

/// Every object stored under `key`. A set table has at most one, and a bag
/// table can have more.
pub fn lookup(
  table: EtsTableRef,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_lookup_operation(table_id, key)
}

pub fn delete_table(table: EtsTableRef) -> Result(Nil, EtsFfiError) {
  let table_id = get_table_id(table)
  run_delete_table_operation(table_id)
}

pub fn delete_key(
  table: EtsTableRef,
  key: Dynamic,
) -> Result(Nil, EtsFfiError) {
  let table_id = get_table_id(table)
  run_delete_key_operation(table_id, key)
}

pub fn delete_all_objects(table: EtsTableRef) -> Result(Nil, EtsFfiError) {
  let table_id = get_table_id(table)
  run_delete_all_objects_operation(table_id)
}

pub fn get_first_key(table: EtsTableRef) -> Result(Dynamic, EtsFfiError) {
  let table_id = get_table_id(table)
  run_first_operation(table_id)
}

pub fn get_next_key(
  table: EtsTableRef,
  key: Dynamic,
) -> Result(Dynamic, EtsFfiError) {
  let table_id = get_table_id(table)
  run_next_operation(table_id, key)
}

pub fn member(table: EtsTableRef, key: Dynamic) -> Result(Bool, EtsFfiError) {
  let table_id = get_table_id(table)
  run_member_operation(table_id, key)
}

pub fn add_if_absent(
  table: EtsTableRef,
  object: Dynamic,
) -> Result(Bool, EtsFfiError) {
  let table_id = get_table_id(table)
  run_insert_new_operation(table_id, object)
}

/// Remove every object stored under `key`, and return them.
pub fn take(
  table: EtsTableRef,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_take_operation(table_id, key)
}

/// Remove the object stored under `key` and return it in a list, in one ETS
/// call. When the key has more than one object (a bag table), the objects
/// are put back, and the error is `SeveralObjects` with their count.
pub fn remove_one(
  table: EtsTableRef,
  key: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_take_one_operation(table_id, key)
}

pub fn set_element(
  table: EtsTableRef,
  key: Dynamic,
  pos: Int,
  value: Dynamic,
) -> Result(Bool, EtsFfiError) {
  let table_id = get_table_id(table)
  let update_tuple = to_dynamic(#(pos, value))
  run_update_element_operation(table_id, key, update_tuple)
}

/// Add `amount` to the integer value stored under `key` and return the new
/// value, in one ETS call (`ets:update_counter/4`). When the key is not in
/// the table, ETS first inserts `default_object`. ETS refuses the call
/// (`InvalidOperation`) when the value is not an integer, or when the table
/// is a bag or duplicate_bag table.
pub fn add_counter_value(
  table: EtsTableRef,
  key: Dynamic,
  amount: Int,
  default_object: Dynamic,
) -> Result(Int, EtsFfiError) {
  let table_id = get_table_id(table)
  run_update_counter_operation(table_id, key, amount, default_object)
}

/// The number of objects in the table, in constant time (`ets:info/1`).
pub fn size(table: EtsTableRef) -> Result(Int, EtsFfiError) {
  let table_id = get_table_id(table)
  run_size_operation(table_id)
}

pub fn match(
  table: EtsTableRef,
  pattern: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_match_operation(table_id, pattern)
}

pub fn match_object(
  table: EtsTableRef,
  pattern: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_match_object_operation(table_id, pattern)
}

pub fn select(
  table: EtsTableRef,
  match_spec: Dynamic,
) -> Result(List(Dynamic), EtsFfiError) {
  let table_id = get_table_id(table)
  run_select_operation(table_id, match_spec)
}

pub fn tab2file(
  table: EtsTableRef,
  filename: String,
) -> Result(Nil, EtsFfiError) {
  let table_id = get_table_id(table)
  run_tab2file_operation(table_id, filename)
}

pub fn file2tab(filename: String) -> Result(EtsTableRef, EtsFfiError) {
  run_file2tab_operation(filename)
  |> map(build_table_reference)
}

/// Creates the table. Returns `Error(NameInUse)` when a named table with
/// this name already exists, and `Error(OptionsRejected(message))` when ETS
/// rejects the name or the options.
@external(erlang, "internal_ffi", "ets_new")
fn run_new_operation(
  name: String,
  options: List(Dynamic),
) -> Result(Int, NewTableError)

// Private helper functions

fn build_table_reference(table_id: Int) -> EtsTableRef {
  table_id_to_reference(table_id)
}

fn get_table_id(table: EtsTableRef) -> Int {
  reference_to_table_id(table)
}
