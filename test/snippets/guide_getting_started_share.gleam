//// Guide: Getting started, step 2
////
//// Three processes write to one table at the same time. The process that
//// started them reads every key afterwards.

import dream_ets/operations.{set}
import dream_ets/table.{type EtsError, type Table}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/list.{each, sort, try_map}
import gleam/result.{map, try}
import gleam/string.{compare}

pub fn write_from_three_processes(
  names: Table(String, String),
) -> Result(List(String), EtsError) {
  let finished = new_subject()
  let users = ["ada", "grace", "linus"]
  each(users, fn(user) {
    spawn(fn() {
      // The Table value works in any process. It is only a reference.
      send(finished, set(names, "user:" <> user, user))
    })
  })
  // Wait for one result from each process
  use _ <- try(try_map(users, fn(_) { receive_forever(finished) }))
  use keys <- map(operations.keys(names))
  sort(keys, compare)
}
