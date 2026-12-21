//// Tables that only the creating process may write (protected) or use at
//// all (private), for the tests that check what each operation returns when
//// ETS refuses it in another process.

import dream_ets/config.{
  access, access_private, access_protected, counter, create, key_string, new,
  value_string,
}
import dream_ets/table.{type EtsError, type Table}

/// Creates a protected string table with the given name.
pub fn protected_string_table(
  name: String,
) -> Result(Table(String, String), EtsError) {
  new(name)
  |> key_string()
  |> value_string()
  |> access(access_protected())
  |> create()
}

/// Creates a private string table with the given name.
pub fn private_string_table(
  name: String,
) -> Result(Table(String, String), EtsError) {
  new(name)
  |> key_string()
  |> value_string()
  |> access(access_private())
  |> create()
}

/// Creates a protected counter table with the given name.
pub fn protected_counter(name: String) -> Result(Table(String, Int), EtsError) {
  new(name)
  |> counter()
  |> access(access_protected())
  |> create()
}
