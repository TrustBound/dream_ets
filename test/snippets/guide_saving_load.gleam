//// Guide: Saving a table to disk, step 2 and step 3
////
//// Loads a saved table at start-up, gives it its types, and starts with an
//// empty table when no file exists yet.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/encoders.{string_decoder, string_encoder}
import dream_ets/operations.{load_from_file}
import dream_ets/table.{type EtsError, type Table, OperationFailed, new_table}
import gleam/result.{map}
import gleam/string.{contains}

/// Loads the file and gives the table its key and value types.
pub fn load_settings(
  name: String,
  path: String,
) -> Result(Table(String, String), EtsError) {
  use table_ref <- map(load_from_file(path))
  // The file holds the entries, but not the Gleam types. Give them here.
  new_table(
    table_ref,
    // The name only labels the value. The file sets the real name.
    name,
    string_encoder,
    string_decoder(),
    string_encoder,
    string_decoder(),
  )
}

/// Loads the file, or creates an empty table when the file does not exist.
pub fn load_or_create_settings(
  name: String,
  path: String,
) -> Result(Table(String, String), EtsError) {
  case load_settings(name, path) {
    Ok(settings) -> Ok(settings)
    // On the first start there is no file yet
    Error(OperationFailed(reason)) -> recover_from_missing_file(name, reason)
    Error(error) -> Error(error)
  }
}

fn create_settings(name: String) -> Result(Table(String, String), EtsError) {
  new(name)
  |> set_string_key()
  |> set_string_value()
  |> create()
}

fn recover_from_missing_file(
  name: String,
  reason: String,
) -> Result(Table(String, String), EtsError) {
  case contains(reason, "enoent") {
    True -> create_settings(name)
    False -> Error(OperationFailed(reason))
  }
}
