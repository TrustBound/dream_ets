//// Guide: Counting events, step 3
////
//// Ten processes increment one key 1000 times each, at the same time.

import dream_ets/helpers.{create_counter, increment}
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/list.{each, repeat, try_each, try_map}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn count_from_ten_processes() -> Result(Option(Int), EtsError) {
  use hits <- try(create_counter("hits_from_ten_processes"))
  let finished = new_subject()
  let workers = repeat(Nil, 10)
  each(workers, fn(_) {
    spawn(fn() {
      let added = try_each(repeat(Nil, 1000), fn(_) { increment(hits, "/") })
      send(finished, added)
    })
  })
  // Wait until each process reports that its 1000 increments are done
  use _ <- try(try_map(workers, fn(_) { receive_forever(finished) }))
  get(hits, "/")
}
