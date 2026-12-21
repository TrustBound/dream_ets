//// Tables that were created and then deleted, for the tests that check
//// what each operation returns for a table that no longer exists.

import dream_ets/helpers.{create_counter, create_string_table}
import dream_ets/operations.{delete_table}
import dream_ets/table.{type EtsError, type Table}
import gleam/result.{try}

/// Creates a string table with the given name and deletes it.
pub fn deleted_string_table(
  name: String,
) -> Result(Table(String, String), EtsError) {
  use created <- try(create_string_table(name))
  use _ <- try(delete_table(created))
  Ok(created)
}

/// Creates a counter table with the given name and deletes it.
pub fn deleted_counter(name: String) -> Result(Table(String, Int), EtsError) {
  use created <- try(create_counter(name))
  use _ <- try(delete_table(created))
  Ok(created)
}
