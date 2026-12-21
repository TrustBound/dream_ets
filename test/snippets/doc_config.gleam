//// Doc comments: dream_ets/config
////
//// The examples in the doc comments of the config module.

import dream_ets/config.{
  access, access_private, access_protected, access_public, compressed, create,
  key, key_string, new, read_concurrency, table_type, table_type_bag,
  table_type_duplicate_bag, table_type_ordered_set, table_type_set, value,
  value_string, write_concurrency,
}
import dream_ets/encoders.{string_decoder, string_encoder}
import dream_ets/helpers.{increment}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError, type Table, get_table_name}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{type Decoder, failure, field, map, success, then}
import gleam/json.{object, parse, to_string}
import gleam/option.{type Option}
import gleam/result.{try}

pub type UserId {
  UserId(Int)
}

pub type User {
  User(name: String, age: Int)
}

pub fn quick_start() -> Result(List(String), EtsError) {
  // Create a simple string-to-string table
  use users <- try(
    new("doc_config_users")
    |> key_string()
    |> value_string()
    |> create(),
  )

  // Create a counter table (String keys, Int values)
  use counter <- try(
    new("doc_config_page_views")
    |> config.counter()
    |> create(),
  )

  // Create with custom configuration
  use cache <- try(
    new("doc_config_cache")
    |> table_type(table_type_set())
    |> access(access_public())
    |> read_concurrency(True)
    |> write_concurrency(False)
    |> key_string()
    |> value_string()
    |> create(),
  )

  Ok([
    get_table_name(users),
    get_table_name(counter),
    get_table_name(cache),
  ])
}

pub fn set_table() -> Result(Table(String, String), EtsError) {
  new("doc_config_set")
  |> table_type(table_type_set())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn leaderboard() -> Result(Table(String, String), EtsError) {
  // Useful for leaderboards or sorted data
  new("doc_config_leaderboard")
  |> table_type(table_type_ordered_set())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn public_sessions() -> Result(Table(String, String), EtsError) {
  new("doc_config_sessions")
  |> access(access_public())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn protected_settings() -> Result(Table(String, String), EtsError) {
  // Protected: only the owner can write, any process can read
  new("doc_config_settings")
  |> access(access_protected())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn new_users() -> Result(Table(String, String), EtsError) {
  new("doc_config_new_users")
  |> key_string()
  |> value_string()
  |> create()
}

pub fn read_heavy_cache() -> Result(Table(String, String), EtsError) {
  // Optimize for many simultaneous readers
  new("doc_config_read_heavy")
  |> read_concurrency(True)
  |> key_string()
  |> value_string()
  |> create()
}

pub fn write_heavy_metrics() -> Result(Table(String, String), EtsError) {
  // Optimize for many simultaneous writers
  new("doc_config_metrics")
  |> write_concurrency(True)
  |> key_string()
  |> value_string()
  |> create()
}

pub fn compressed_documents() -> Result(Table(String, String), EtsError) {
  // Compress large JSON values
  new("doc_config_documents")
  |> compressed(True)
  |> key_string()
  |> value_string()
  |> create()
}

pub fn builtin_key_encoder() -> Result(Table(String, String), EtsError) {
  // Using built-in encoders
  new("doc_config_key_builtin")
  |> key(string_encoder, string_decoder())
  |> value_string()
  |> create()
}

pub fn encode_user_id(id: UserId) -> Dynamic {
  let UserId(number) = id
  dynamic.int(number)
}

pub fn decode_user_id() -> Decoder(UserId) {
  decode.int |> map(UserId)
}

pub fn custom_key_encoder() -> Result(Option(String), EtsError) {
  use users <- try(
    new("doc_config_key_custom")
    |> key(encode_user_id, decode_user_id())
    |> value_string()
    |> create(),
  )
  use _ <- try(set(users, UserId(7), "Ada"))
  get(users, UserId(7))
}

pub fn builtin_value_encoder() -> Result(Table(String, String), EtsError) {
  // Using built-in encoders
  new("doc_config_value_builtin")
  |> key_string()
  |> value(string_encoder, string_decoder())
  |> create()
}

pub fn encode_user(user: User) -> Dynamic {
  object([
    #("name", json.string(user.name)),
    #("age", json.int(user.age)),
  ])
  |> to_string
  |> dynamic.string
}

pub fn decode_user() -> Decoder(User) {
  use json_text <- then(decode.string)
  case parse(json_text, user_from_json()) {
    Ok(user) -> success(user)
    Error(_) -> failure(User("", 0), "User JSON")
  }
}

pub fn custom_value_encoder() -> Result(Option(User), EtsError) {
  use users <- try(
    new("doc_config_value_custom")
    |> key_string()
    |> value(encode_user, decode_user())
    |> create(),
  )
  use _ <- try(set(users, "ada", User("Ada", 36)))
  get(users, "ada")
}

pub fn counter_table() -> Result(Int, EtsError) {
  // Create a counter table
  use counter <- try(
    new("doc_config_counter")
    |> config.counter()
    |> create(),
  )

  // Use with increment helpers
  increment(counter, "homepage")
}

pub fn create_tables() -> Result(List(String), EtsError) {
  // Create a simple table
  use users <- try(
    new("doc_config_create_users")
    |> key_string()
    |> value_string()
    |> create(),
  )

  // Create with custom settings
  use cache <- try(
    new("doc_config_create_cache")
    |> read_concurrency(True)
    |> write_concurrency(True)
    |> key_string()
    |> value_string()
    |> create(),
  )

  Ok([get_table_name(users), get_table_name(cache)])
}

pub fn tag_bag() -> Result(Table(String, String), EtsError) {
  // A bag keeps several different values under one key
  new("doc_config_tags")
  |> table_type(table_type_bag())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn event_log() -> Result(Table(String, String), EtsError) {
  // A duplicate bag also keeps identical values under one key
  new("doc_config_events")
  |> table_type(table_type_duplicate_bag())
  |> key_string()
  |> value_string()
  |> create()
}

pub fn private_scratch() -> Result(Table(String, String), EtsError) {
  // Private: only the owner process can read and write
  new("doc_config_scratch")
  |> access(access_private())
  |> key_string()
  |> value_string()
  |> create()
}

fn user_from_json() -> Decoder(User) {
  use name <- field("name", decode.string)
  use age <- field("age", decode.int)
  success(User(name: name, age: age))
}
