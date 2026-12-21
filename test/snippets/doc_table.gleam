//// Doc comments: dream_ets/table
////
//// The examples in the doc comments of the table module.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/encoders.{string_decoder, string_encoder}
import dream_ets/helpers.{create_counter, create_string_table}
import dream_ets/operations.{
  delete_table, get, load_from_file, save_to_file, set,
}
import dream_ets/table.{
  type EtsError, type Table, encode_key, encode_value, get_table_name,
  get_table_ref, new_table, parse_key, parse_value,
}
import gleam/dynamic.{type Dynamic, string}
import gleam/dynamic/decode.{type DecodeError}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn create_tables() -> Result(#(String, String), EtsError) {
  // Create a table using the builder
  use cache <- try(
    new("doc_table_cache")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )

  // Or use convenience functions
  use counter <- try(create_counter("doc_table_counts"))

  Ok(#(get_table_name(cache), get_table_name(counter)))
}

pub fn typed_operations() -> Result(Option(String), EtsError) {
  // Create a string-to-string table
  use cache <- try(
    new("doc_table_typed")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )

  // Type-safe operations
  use _ <- try(set(cache, "user:123", "Alice"))
  // operations.set(cache, 123, "Alice") does not compile: 123 is not a String
  get(cache, "user:123")
}

pub fn same_table_after_load(
  cache: Table(String, String),
  filename: String,
) -> Result(Bool, EtsError) {
  use _ <- try(save_to_file(cache, filename))
  use _ <- try(delete_table(cache))
  use loaded <- try(load_from_file(filename))
  // A loaded named table has the reference of the table that was saved
  Ok(loaded == get_table_ref(cache))
}

pub fn cache_name() -> Result(String, EtsError) {
  use cache <- try(create_string_table("doc_table_named"))
  Ok(get_table_name(cache))
}

pub fn stored_key(cache: Table(String, String)) -> Dynamic {
  // This is the key as ETS stores it
  encode_key(cache, "user:123")
}

pub fn read_key(cache: Table(String, String)) -> Result(String, DecodeError) {
  parse_key(cache, string("user:123"))
}

pub fn stored_value(cache: Table(String, String)) -> Dynamic {
  // This is the value as ETS stores it
  encode_value(cache, "Alice")
}

pub fn read_value(cache: Table(String, String)) -> Result(String, DecodeError) {
  parse_value(cache, string("Alice"))
}

pub fn typed_view(filename: String) -> Result(Option(String), EtsError) {
  use table_ref <- try(load_from_file(filename))
  // Give the loaded table its key and value types
  let users =
    new_table(
      table_ref,
      "doc_table_loaded",
      string_encoder,
      string_decoder(),
      string_encoder,
      string_decoder(),
    )
  get(users, "user:123")
}
