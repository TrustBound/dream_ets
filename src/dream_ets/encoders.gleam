//// Built-in encoders and decoders for common types
////
//// This module provides pre-built encoder and decoder functions for Gleam's
//// primitive types. These functions handle the conversion between Gleam types
//// and Erlang's dynamic types for ETS storage.
////
//// ## Quick Start
////
//// ### Create tables with encoders <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L5-L11"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// import dream_ets/config.{
////   create, key, new, set_string_key, set_string_value, value,
//// }
//// import dream_ets/encoders.{
////   bool_decoder, bool_encoder, float_decoder, float_encoder, int_decoder,
////   int_encoder, string_decoder, string_encoder,
//// }
//// ```
////
//// ## Built-in Types
////
//// This module provides encoders/decoders for:
////
//// - `String` - Text data
//// - `Int` - Integer numbers
//// - `Float` - Floating-point numbers
//// - `Bool` - Boolean values
////
//// ## Custom Types
////
//// For complex or custom types, you'll need to write your own encoders/decoders.
//// Common patterns:
////
//// ### JSON Encoding <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L21-L23"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// pub type User {
////   User(name: String, age: Int)
//// }
//// ```
////
//// ### Tuple Encoding <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L25-L71"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
////
//// ```gleam
//// pub type Point {
////   Point(x: Int, y: Int)
//// }
////
//// pub fn create_with_encoders() -> Result(
////   #(Option(String), Option(Int)),
////   EtsError,
//// ) {
////   // Use convenience functions (recommended)
////   use cache <- try(
////     new("doc_encoders_cache")
////     |> set_string_key()
////     |> set_string_value()
////     |> create(),
////   )
////
////   // Or use encoders directly for custom configuration
////   use scores <- try(
////     new("doc_encoders_scores")
////     |> key(string_encoder, string_decoder())
////     |> value(int_encoder, int_decoder())
////     |> create(),
////   )
////
////   use _ <- try(set(cache, "greeting", "hello"))
////   use _ <- try(set(scores, "alice", 10))
////   use greeting <- try(get(cache, "greeting"))
////   use score <- try(get(scores, "alice"))
////   Ok(#(greeting, score))
//// }
////
//// pub fn encode_user(user: User) -> Dynamic {
////   object([
////     #("name", json.string(user.name)),
////     #("age", json.int(user.age)),
////   ])
////   |> to_string
////   |> dynamic.string
//// }
////
//// pub fn decode_user() -> Decoder(User) {
////   use json_text <- then(decode.string)
////   case parse(json_text, user_from_json()) {
////     Ok(user) -> success(user)
////     Error(reason) -> failure(User("", 0), "User JSON: " <> inspect(reason))
////   }
//// }
//// ```

import dream_ets/internal/native/bindings.{to_dynamic}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{type Decoder, bool, float, int, string}

/// Encode a string to Dynamic
///
/// Converts a Gleam `String` to Erlang's dynamic type for storage in ETS.
///
/// ## Parameters
///
/// - `s`: The string to encode
///
/// ## Returns
///
/// A `Dynamic` value representing the string.
///
/// ## Example
///
/// ### Use String keys and values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L73-L82"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn store_user() -> Result(Option(User), EtsError) {
///   use users <- try(
///     new("doc_encoders_users")
///     |> set_string_key()
///     |> value(encode_user, decode_user())
///     |> create(),
///   )
///   use _ <- try(set(users, "ada", User("Ada", 36)))
///   get(users, "ada")
/// }
/// ```
///
/// ## See Also
///
/// - `string_decoder()` - Decode strings from storage
/// - `config.set_string_key()` - Convenience function for string keys
pub fn string_encoder(s: String) -> Dynamic {
  to_dynamic(s)
}

/// Decode a string from Dynamic
///
/// Converts an Erlang dynamic type back to a Gleam `String`.
///
/// ## Returns
///
/// A decoder that converts `Dynamic` values to `String`.
///
/// ## Example
///
/// ### Use String keys and values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L73-L82"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn store_user() -> Result(Option(User), EtsError) {
///   use users <- try(
///     new("doc_encoders_users")
///     |> set_string_key()
///     |> value(encode_user, decode_user())
///     |> create(),
///   )
///   use _ <- try(set(users, "ada", User("Ada", 36)))
///   get(users, "ada")
/// }
/// ```
///
/// ## See Also
///
/// - `string_encoder()` - Encode strings for storage
/// - `config.set_string_value()` - Convenience function for string values
pub fn string_decoder() -> Decoder(String) {
  string
}

/// Encode an integer to Dynamic
///
/// Converts a Gleam `Int` to Erlang's dynamic type for storage in ETS.
///
/// ## Parameters
///
/// - `i`: The integer to encode
///
/// ## Returns
///
/// A `Dynamic` value representing the integer.
///
/// ## Example
///
/// ### Store Int values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L84-L86"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn encode_point(point: Point) -> Dynamic {
///   array([dynamic.int(point.x), dynamic.int(point.y)])
/// }
/// ```
///
/// ## See Also
///
/// - `int_decoder()` - Decode integers from storage
/// - `config.counter()` - Convenience for counter tables
pub fn int_encoder(i: Int) -> Dynamic {
  to_dynamic(i)
}

/// Decode an integer from Dynamic
///
/// Converts an Erlang dynamic type back to a Gleam `Int`.
///
/// ## Returns
///
/// A decoder that converts `Dynamic` values to `Int`.
///
/// ## Example
///
/// ### Store Int values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L84-L86"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn encode_point(point: Point) -> Dynamic {
///   array([dynamic.int(point.x), dynamic.int(point.y)])
/// }
/// ```
///
/// ## See Also
///
/// - `int_encoder()` - Encode integers for storage
pub fn int_decoder() -> Decoder(Int) {
  int
}

/// Encode a boolean to Dynamic
///
/// Converts a Gleam `Bool` to Erlang's dynamic type for storage in ETS.
///
/// ## Parameters
///
/// - `b`: The boolean to encode
///
/// ## Returns
///
/// A `Dynamic` value representing the boolean.
///
/// ## Example
///
/// ### Store Bool values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L88-L92"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn decode_point() -> Decoder(Point) {
///   use x <- field(0, decode.int)
///   use y <- field(1, decode.int)
///   success(Point(x: x, y: y))
/// }
/// ```
///
/// ## See Also
///
/// - `bool_decoder()` - Decode booleans from storage
pub fn bool_encoder(b: Bool) -> Dynamic {
  to_dynamic(b)
}

/// Decode a boolean from Dynamic
///
/// Converts an Erlang dynamic type back to a Gleam `Bool`.
///
/// ## Returns
///
/// A decoder that converts `Dynamic` values to `Bool`.
///
/// ## Example
///
/// ### Store Bool values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L88-L92"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn decode_point() -> Decoder(Point) {
///   use x <- field(0, decode.int)
///   use y <- field(1, decode.int)
///   success(Point(x: x, y: y))
/// }
/// ```
///
/// ## See Also
///
/// - `bool_encoder()` - Encode booleans for storage
pub fn bool_decoder() -> Decoder(Bool) {
  bool
}

/// Encode a float to Dynamic
///
/// Converts a Gleam `Float` to Erlang's dynamic type for storage in ETS.
///
/// ## Parameters
///
/// - `f`: The float to encode
///
/// ## Returns
///
/// A `Dynamic` value representing the float.
///
/// ## Example
///
/// ### Store Float values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L94-L153"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn store_point() -> Result(Option(Point), EtsError) {
///   use points <- try(
///     new("doc_encoders_points")
///     |> set_string_key()
///     |> value(encode_point, decode_point())
///     |> create(),
///   )
///   use _ <- try(set(points, "origin", Point(0, 0)))
///   get(points, "origin")
/// }
///
/// pub fn string_table() -> Result(Option(String), EtsError) {
///   use users <- try(
///     new("doc_encoders_strings")
///     |> key(string_encoder, string_decoder())
///     |> value(string_encoder, string_decoder())
///     |> create(),
///   )
///   use _ <- try(set(users, "user:123", "Alice"))
///   get(users, "user:123")
/// }
///
/// pub fn int_table() -> Result(Option(Int), EtsError) {
///   use scores <- try(
///     new("doc_encoders_ints")
///     |> set_string_key()
///     |> value(int_encoder, int_decoder())
///     |> create(),
///   )
///   use _ <- try(set(scores, "player1", 42))
///   get(scores, "player1")
/// }
///
/// pub fn bool_table() -> Result(Option(Bool), EtsError) {
///   use flags <- try(
///     new("doc_encoders_bools")
///     |> set_string_key()
///     |> value(bool_encoder, bool_decoder())
///     |> create(),
///   )
///   use _ <- try(set(flags, "dark_mode", True))
///   get(flags, "dark_mode")
/// }
///
/// pub fn float_table() -> Result(Option(Float), EtsError) {
///   use prices <- try(
///     new("doc_encoders_floats")
///     |> set_string_key()
///     |> value(float_encoder, float_decoder())
///     |> create(),
///   )
///   use _ <- try(set(prices, "widget", 9.99))
///   get(prices, "widget")
/// }
///
/// fn user_from_json() -> Decoder(User) {
///   use name <- field("name", decode.string)
///   use age <- field("age", decode.int)
///   success(User(name: name, age: age))
/// }
/// ```
///
/// ## See Also
///
/// - `float_decoder()` - Decode floats from storage
pub fn float_encoder(f: Float) -> Dynamic {
  to_dynamic(f)
}

/// Decode a float from Dynamic
///
/// Converts an Erlang dynamic type back to a Gleam `Float`.
///
/// ## Returns
///
/// A decoder that converts `Dynamic` values to `Float`.
///
/// ## Example
///
/// ### Store Float values <a href="https://github.com/TrustBound/dream_ets/blob/4.0.0/test/snippets/doc_encoders.gleam#L94-L153"><img align="right" alt="Tested snippet" src="https://img.shields.io/badge/%F0%9F%A7%AA_tested-snippet-lightgreen.svg?style=flat-square"></a>
///
/// ```gleam
/// pub fn store_point() -> Result(Option(Point), EtsError) {
///   use points <- try(
///     new("doc_encoders_points")
///     |> set_string_key()
///     |> value(encode_point, decode_point())
///     |> create(),
///   )
///   use _ <- try(set(points, "origin", Point(0, 0)))
///   get(points, "origin")
/// }
///
/// pub fn string_table() -> Result(Option(String), EtsError) {
///   use users <- try(
///     new("doc_encoders_strings")
///     |> key(string_encoder, string_decoder())
///     |> value(string_encoder, string_decoder())
///     |> create(),
///   )
///   use _ <- try(set(users, "user:123", "Alice"))
///   get(users, "user:123")
/// }
///
/// pub fn int_table() -> Result(Option(Int), EtsError) {
///   use scores <- try(
///     new("doc_encoders_ints")
///     |> set_string_key()
///     |> value(int_encoder, int_decoder())
///     |> create(),
///   )
///   use _ <- try(set(scores, "player1", 42))
///   get(scores, "player1")
/// }
///
/// pub fn bool_table() -> Result(Option(Bool), EtsError) {
///   use flags <- try(
///     new("doc_encoders_bools")
///     |> set_string_key()
///     |> value(bool_encoder, bool_decoder())
///     |> create(),
///   )
///   use _ <- try(set(flags, "dark_mode", True))
///   get(flags, "dark_mode")
/// }
///
/// pub fn float_table() -> Result(Option(Float), EtsError) {
///   use prices <- try(
///     new("doc_encoders_floats")
///     |> set_string_key()
///     |> value(float_encoder, float_decoder())
///     |> create(),
///   )
///   use _ <- try(set(prices, "widget", 9.99))
///   get(prices, "widget")
/// }
///
/// fn user_from_json() -> Decoder(User) {
///   use name <- field("name", decode.string)
///   use age <- field("age", decode.int)
///   success(User(name: name, age: age))
/// }
/// ```
///
/// ## See Also
///
/// - `float_encoder()` - Encode floats for storage
pub fn float_decoder() -> Decoder(Float) {
  float
}
