//// Guide: Caching data in memory, step 1
////
//// A cache table for user profiles. Each entry is stored as an Erlang
//// tuple, with the time at which it becomes stale.

import dream_ets/config.{create, new, set_string_key, value}
import dream_ets/table.{type EtsError, type Table}
import gleam/dynamic.{type Dynamic, array}
import gleam/dynamic/decode.{type Decoder, field, success}

pub type Profile {
  Profile(name: String, plan: String)
}

/// A cached profile, and the time in seconds at which it becomes stale.
pub type Entry {
  Entry(profile: Profile, expires_at: Int)
}

pub fn create_profile_cache(
  name: String,
) -> Result(Table(String, Entry), EtsError) {
  new(name)
  |> set_string_key()
  |> value(encode_entry, entry_decoder())
  |> create()
}

/// Stores an entry as the tuple {Name, Plan, ExpiresAt}.
pub fn encode_entry(entry: Entry) -> Dynamic {
  array([
    dynamic.string(entry.profile.name),
    dynamic.string(entry.profile.plan),
    dynamic.int(entry.expires_at),
  ])
}

pub fn entry_decoder() -> Decoder(Entry) {
  use name <- field(0, decode.string)
  use plan <- field(1, decode.string)
  use expires_at <- field(2, decode.int)
  success(Entry(Profile(name: name, plan: plan), expires_at: expires_at))
}
