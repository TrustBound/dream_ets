//// Guide: Counting events, step 4
////
//// One process owns the counter table and does every write. Any process
//// can read the counts.

import dream_ets/config.{access, access_protected, create, new}
import dream_ets/helpers
import dream_ets/operations.{get}
import dream_ets/table.{type EtsError, type Table}
import gleam/erlang/process.{
  type Subject, call, new_subject, receive_forever, send, spawn,
}
import gleam/option.{unwrap}
import gleam/result.{map}

pub opaque type Counter {
  Counter(inbox: Subject(Message), counts: Table(String, Int))
}

type Message {
  Increment(key: String, reply_to: Subject(Result(Int, EtsError)))
}

/// Starts the counter process. It creates the table, so it owns it.
pub fn start(table_name: String) -> Result(Counter, EtsError) {
  let started = new_subject()
  spawn(fn() {
    let inbox = new_subject()
    let created =
      new(table_name)
      // Only the owner can write. Every process can read.
      |> access(access_protected())
      |> config.counter()
      |> create()
    send(started, map(created, Counter(inbox, _)))
    case created {
      Ok(counts) -> serve(inbox, counts)
      Error(_) -> Nil
    }
  })
  receive_forever(started)
}

/// Adds one to `key` and returns the new count. Waits at most one second.
pub fn increment(counter: Counter, key: String) -> Result(Int, EtsError) {
  call(counter.inbox, 1000, Increment(key, _))
}

/// Reads a count straight from the table, in the calling process.
pub fn count(counter: Counter, key: String) -> Result(Int, EtsError) {
  use value <- map(get(counter.counts, key))
  unwrap(value, 0)
}

/// The table, for code that only reads it.
pub fn counts(counter: Counter) -> Table(String, Int) {
  counter.counts
}

fn serve(inbox: Subject(Message), counts: Table(String, Int)) -> Nil {
  let Increment(key, reply_to) = receive_forever(inbox)
  // Only this process can write to the table
  send(reply_to, helpers.increment(counts, key))
  serve(inbox, counts)
}
