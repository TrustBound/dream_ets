//// Guide: Getting started, step 1
////
//// Creates a table with String keys and String values, stores a name and
//// reads it back.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn first_table() -> Result(Option(String), EtsError) {
  use names <- try(
    new("user_names")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )
  use Nil <- try(set(names, "user:1", "Alice"))
  get(names, "user:1")
}
