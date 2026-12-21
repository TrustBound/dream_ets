//// Doc comment: operations.member
////
//// Checks whether a key is in the table, and handles each result.

import dream_ets/helpers.{new_string_table}
import dream_ets/operations.{delete_table, member, set}
import dream_ets/table.{type EtsError, type Table, TableNotFound}
import gleam/result.{try}
import gleam/string.{inspect}

pub fn describe_user(users: Table(String, String), user_id: String) -> String {
  case member(users, user_id) {
    Ok(True) -> user_id <> " exists"
    Ok(False) -> user_id <> " does not exist"
    Error(TableNotFound) -> "The table was deleted"
    Error(other) -> "Check failed: " <> inspect(other)
  }
}

pub fn describe_users_before_and_after_delete() -> Result(
  List(String),
  EtsError,
) {
  use users <- try(new_string_table("doc_member_users"))
  use _ <- try(set(users, "user:123", "Alice"))
  let found = describe_user(users, "user:123")
  let missing = describe_user(users, "user:456")
  use _ <- try(delete_table(users))
  let deleted = describe_user(users, "user:123")
  Ok([found, missing, deleted])
}
