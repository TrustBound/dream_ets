//// Guide: Saving a table to disk, step 1
////
//// Writes every entry of a table to a file.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/operations.{save_to_file, set}
import dream_ets/table.{type EtsError}
import gleam/result.{try}

pub fn save_settings(name: String, path: String) -> Result(Nil, EtsError) {
  use settings <- try(
    new(name)
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )
  use Nil <- try(set(settings, "theme", "dark"))
  use Nil <- try(set(settings, "language", "en"))
  save_to_file(settings, path)
}
