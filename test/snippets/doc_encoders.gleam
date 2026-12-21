//// Doc comments: dream_ets/encoders
////
//// The examples in the doc comments of the encoders module.

import dream_ets/config.{
  create, key, new, set_string_key, set_string_value, value,
}
import dream_ets/encoders.{
  bool_decoder, bool_encoder, float_decoder, float_encoder, int_decoder,
  int_encoder, string_decoder, string_encoder,
}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError}
import gleam/dynamic.{type Dynamic, array}
import gleam/dynamic/decode.{type Decoder, failure, field, success, then}
import gleam/json.{object, parse, to_string}
import gleam/option.{type Option}
import gleam/result.{try}
import gleam/string.{inspect}

pub type User {
  User(name: String, age: Int)
}

pub type Point {
  Point(x: Int, y: Int)
}

pub fn create_with_encoders() -> Result(
  #(Option(String), Option(Int)),
  EtsError,
) {
  // Use convenience functions (recommended)
  use cache <- try(
    new("doc_encoders_cache")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )

  // Or use encoders directly for custom configuration
  use scores <- try(
    new("doc_encoders_scores")
    |> key(string_encoder, string_decoder())
    |> value(int_encoder, int_decoder())
    |> create(),
  )

  use _ <- try(set(cache, "greeting", "hello"))
  use _ <- try(set(scores, "alice", 10))
  use greeting <- try(get(cache, "greeting"))
  use score <- try(get(scores, "alice"))
  Ok(#(greeting, score))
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
    Error(reason) -> failure(User("", 0), "User JSON: " <> inspect(reason))
  }
}

pub fn store_user() -> Result(Option(User), EtsError) {
  use users <- try(
    new("doc_encoders_users")
    |> set_string_key()
    |> value(encode_user, decode_user())
    |> create(),
  )
  use _ <- try(set(users, "ada", User("Ada", 36)))
  get(users, "ada")
}

pub fn encode_point(point: Point) -> Dynamic {
  array([dynamic.int(point.x), dynamic.int(point.y)])
}

pub fn decode_point() -> Decoder(Point) {
  use x <- field(0, decode.int)
  use y <- field(1, decode.int)
  success(Point(x: x, y: y))
}

pub fn store_point() -> Result(Option(Point), EtsError) {
  use points <- try(
    new("doc_encoders_points")
    |> set_string_key()
    |> value(encode_point, decode_point())
    |> create(),
  )
  use _ <- try(set(points, "origin", Point(0, 0)))
  get(points, "origin")
}

pub fn string_table() -> Result(Option(String), EtsError) {
  use users <- try(
    new("doc_encoders_strings")
    |> key(string_encoder, string_decoder())
    |> value(string_encoder, string_decoder())
    |> create(),
  )
  use _ <- try(set(users, "user:123", "Alice"))
  get(users, "user:123")
}

pub fn int_table() -> Result(Option(Int), EtsError) {
  use scores <- try(
    new("doc_encoders_ints")
    |> set_string_key()
    |> value(int_encoder, int_decoder())
    |> create(),
  )
  use _ <- try(set(scores, "player1", 42))
  get(scores, "player1")
}

pub fn bool_table() -> Result(Option(Bool), EtsError) {
  use flags <- try(
    new("doc_encoders_bools")
    |> set_string_key()
    |> value(bool_encoder, bool_decoder())
    |> create(),
  )
  use _ <- try(set(flags, "dark_mode", True))
  get(flags, "dark_mode")
}

pub fn float_table() -> Result(Option(Float), EtsError) {
  use prices <- try(
    new("doc_encoders_floats")
    |> set_string_key()
    |> value(float_encoder, float_decoder())
    |> create(),
  )
  use _ <- try(set(prices, "widget", 9.99))
  get(prices, "widget")
}

fn user_from_json() -> Decoder(User) {
  use name <- field("name", decode.string)
  use age <- field("age", decode.int)
  success(User(name: name, age: age))
}
