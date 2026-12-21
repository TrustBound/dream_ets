//// Bag tables, for the tests of keys that have more than one value.

import dream_ets/config.{
  create, new, set_string_key, set_string_value, set_table_type, table_type_bag,
}
import dream_ets/operations.{set}
import dream_ets/table.{type EtsError, type Table}
import gleam/result.{try}

/// Creates an empty bag table of strings with the given name.
pub fn bag_string_table(
  name: String,
) -> Result(Table(String, String), EtsError) {
  new(name)
  |> set_string_key()
  |> set_string_value()
  |> set_table_type(table_type_bag())
  |> create()
}

/// Creates a bag table where the key `"key"` has the values `"first"` and
/// `"second"`.
pub fn two_values(name: String) -> Result(Table(String, String), EtsError) {
  use bag <- try(bag_string_table(name))
  use _ <- try(set(bag, "key", "first"))
  use _ <- try(set(bag, "key", "second"))
  Ok(bag)
}
