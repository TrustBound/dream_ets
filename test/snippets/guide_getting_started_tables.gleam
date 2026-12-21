//// Guide: Getting started, step 3
////
//// Creates every table of a program in one place, at start-up, and passes
//// them to the code that uses them.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/helpers.{create_counter, increment}
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError, type Table}
import gleam/int.{to_string}
import gleam/option.{unwrap}
import gleam/result.{map, try}

pub type Tables {
  Tables(names: Table(String, String), page_views: Table(String, Int))
}

/// Call this one time, from the process that runs for the whole life of
/// the program, such as `main`.
pub fn create_tables() -> Result(Tables, EtsError) {
  use names <- try(
    new("app_user_names")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )
  use page_views <- try(create_counter("app_page_views"))
  Ok(Tables(names: names, page_views: page_views))
}

/// A request handler. It runs in its own process and gets the tables as
/// an argument.
pub fn greet(tables: Tables, user_id: String) -> Result(String, EtsError) {
  use views <- try(increment(tables.page_views, "/greet"))
  use name <- map(get(tables.names, user_id))
  let name = unwrap(name, "stranger")
  "Hello, " <> name <> ". Views of this page: " <> to_string(views)
}
