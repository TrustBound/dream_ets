//// Doc comment: table.ets_error_to_error
////
//// Maps the error of a lookup to the shared error of the Dream packages.

import dream_errors.{type Error}
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError, type Table, ets_error_to_error}
import gleam/option.{type Option}
import gleam/result.{map_error}

pub fn find_name(
  users: Table(String, String),
  user_id: String,
) -> Result(Option(String), Error(EtsError)) {
  get(users, user_id)
  |> map_error(ets_error_to_error)
}
