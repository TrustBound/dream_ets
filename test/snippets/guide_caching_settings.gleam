//// Guide: Caching data in memory, step 5
////
//// A profile cache for a server where many processes read at the same time.

import dream_ets/config.{
  access, access_public, create, key_string, new, read_concurrency, value,
}
import dream_ets/table.{type EtsError, type Table}
import snippets/guide_caching_entry.{type Entry, encode_entry, entry_decoder}

pub fn create_busy_profile_cache(
  name: String,
) -> Result(Table(String, Entry), EtsError) {
  new(name)
  |> key_string()
  |> value(encode_entry, entry_decoder())
  // Many request processes read at the same time
  |> read_concurrency(True)
  // Any process can write, so every request handler can fill the cache
  |> access(access_public())
  |> create()
}
