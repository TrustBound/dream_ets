//// Custom Types
////
//// Example snippet showing how to store custom types using JSON strings.

import dream_ets/config.{create, new, set_string_key, value}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError, OperationFailed}
import gleam/dynamic.{type Dynamic}
import gleam/dynamic/decode.{type Decoder, failure, field, success, then}
import gleam/json.{object, parse, to_string}
import gleam/option.{None, Some}
import gleam/result.{try}
import gleam/string.{inspect}

pub type User {
  User(name: String, email: String)
}

pub fn store_custom_type() -> Result(String, EtsError) {
  use users <- try(
    new("users")
    |> set_string_key()
    |> value(encode_user, decode_user())
    |> create(),
  )

  let user = User(name: "Alice", email: "alice@example.com")
  use _ <- try(set(users, "alice", user))

  use retrieved <- try(get(users, "alice"))

  case retrieved {
    Some(stored_user) ->
      Ok(stored_user.name <> " <" <> stored_user.email <> ">")
    None -> Error(OperationFailed("User not found"))
  }
}

fn encode_user(user: User) -> Dynamic {
  object([
    #("name", json.string(user.name)),
    #("email", json.string(user.email)),
  ])
  |> to_string
  |> dynamic.string
}

fn decode_user() -> Decoder(User) {
  decode.string
  |> then(fn(json_text) {
    case parse(json_text, user_from_json()) {
      Ok(user) -> success(user)
      Error(error) -> failure(User("", ""), "User JSON: " <> inspect(error))
    }
  })
}

fn user_from_json() -> Decoder(User) {
  use name <- field("name", decode.string)
  use email <- field("email", decode.string)
  success(User(name: name, email: email))
}
