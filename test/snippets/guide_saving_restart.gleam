//// Guide: Saving a table to disk, step 3
////
//// Saves a table, deletes it as a stop of the program would, and loads it
//// again.

import dream_ets/helpers.{create_string_table}
import dream_ets/operations.{delete_table, get, save_to_file, set}
import dream_ets/table.{type EtsError}
import gleam/option.{type Option}
import gleam/result.{try}
import snippets/guide_saving_load.{load_or_create_settings}

pub fn survive_a_restart(path: String) -> Result(Option(String), EtsError) {
  use before <- try(load_or_create_settings("restart_settings", path))
  use Nil <- try(set(before, "theme", "dark"))
  use Nil <- try(save_to_file(before, path))
  // The program stops, and its tables go with it
  use Nil <- try(delete_table(before))
  use after <- try(load_or_create_settings("restart_settings", path))
  get(after, "theme")
}

/// Saves a table to a directory that does not exist.
pub fn save_to_missing_directory() -> Result(Nil, EtsError) {
  use settings <- try(create_string_table("unsaved_settings"))
  save_to_file(settings, "/no/such/directory/settings.ets")
}
