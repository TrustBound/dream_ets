//// Doc comment: operations.insert_new
////
//// Compares member plus set (a race condition) with insert_new (atomic).

import dream_ets/helpers.{create_string_table}
import dream_ets/operations.{add_if_absent, member, set}
import dream_ets/table.{type EtsError, type Table}
import gleam/result.{replace, try}

// Race condition: another process can insert the key between the two calls
pub fn insert_if_missing_with_member(
  users: Table(String, String),
  key: String,
  value: String,
) -> Result(Bool, EtsError) {
  use exists <- try(member(users, key))
  case exists {
    True -> Ok(False)
    False -> set(users, key, value) |> replace(True)
  }
}

// Atomic: safe for concurrent access
pub fn insert_if_missing(
  users: Table(String, String),
  key: String,
  value: String,
) -> Result(Bool, EtsError) {
  add_if_absent(users, key, value)
}

pub fn insert_twice_each_way() -> Result(List(Bool), EtsError) {
  use users <- try(create_string_table("doc_insert_new_race"))
  use first_member <- try(insert_if_missing_with_member(users, "alice", "Alice"))
  use second_member <- try(insert_if_missing_with_member(
    users,
    "alice",
    "Alice",
  ))
  use first_atomic <- try(insert_if_missing(users, "bob", "Bob"))
  use second_atomic <- try(insert_if_missing(users, "bob", "Bob"))
  Ok([first_member, second_member, first_atomic, second_atomic])
}
