//// Guide: Getting started, step 3
////
//// A table belongs to the process that created it. When that process
//// stops, the table is deleted.

import dream_ets/helpers.{create_string_table}
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError, type Table}
import gleam/erlang/process.{new_subject, receive_forever, send, sleep, spawn}
import gleam/option.{type Option}

/// Wrong: creates the table in a process that stops right afterwards.
pub fn create_in_short_process() -> Result(Option(String), EtsError) {
  let created = new_subject()
  spawn(fn() { send(created, create_string_table("short_lived_names")) })
  case receive_forever(created) {
    Ok(names) -> read_after_owner_stopped(names)
    Error(error) -> Error(error)
  }
}

fn read_after_owner_stopped(
  names: Table(String, String),
) -> Result(Option(String), EtsError) {
  // Give the owner time to stop
  sleep(50)
  get(names, "user:1")
}
