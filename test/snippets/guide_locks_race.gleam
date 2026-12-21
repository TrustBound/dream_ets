//// Guide: Locks and work queues, step 2
////
//// Five processes try to take the same lock at the same time.

import dream_ets/helpers.{create_string_table}
import dream_ets/table.{type EtsError}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/int.{to_string}
import gleam/list.{each, filter_map, try_map}
import gleam/result.{try}
import snippets/guide_locks_lock.{try_lock}

/// Returns the owners that got the lock.
pub fn five_processes_race() -> Result(List(String), EtsError) {
  use locks <- try(create_string_table("report_locks"))
  let answers = new_subject()
  let owners = list.map([1, 2, 3, 4, 5], fn(n) { "worker:" <> to_string(n) })
  each(owners, fn(owner) {
    spawn(fn() {
      let locked = try_lock(locks, "report:42", owner)
      send(answers, result.map(locked, fn(got) { #(owner, got) }))
    })
  })
  use results <- result.map(try_map(owners, fn(_) { receive_forever(answers) }))
  filter_map(results, fn(answer) {
    case answer {
      #(owner, True) -> Ok(owner)
      #(_, False) -> Error(Nil)
    }
  })
}
