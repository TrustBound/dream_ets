//// Guide: Locks and work queues, step 3
////
//// Three workers empty a queue of ten jobs at the same time.

import dream_ets/table.{type EtsError, type Table}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/int.{to_string}
import gleam/list.{each, flatten, sort, try_each, try_map}
import gleam/option.{None, Some}
import gleam/result.{map, try}
import gleam/string.{compare, pad_start}
import snippets/guide_locks_queue.{add_job, claim_next, create_queue}

/// Returns every job id that the workers claimed, sorted.
pub fn three_workers_empty_the_queue() -> Result(List(String), EtsError) {
  use queue <- try(create_queue("email_jobs"))
  use _ <- try(
    try_each([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], fn(n) {
      let job_id = "job:" <> pad_start(to_string(n), 3, "0")
      add_job(queue, job_id, "send email " <> to_string(n))
    }),
  )
  let done = new_subject()
  let workers = ["worker:1", "worker:2", "worker:3"]
  each(workers, fn(_) { spawn(fn() { send(done, claim_all(queue, [])) }) })
  use claimed <- map(try_map(workers, fn(_) { receive_forever(done) }))
  claimed |> flatten |> sort(compare)
}

/// Claims jobs until the queue is empty. Returns the claimed job ids.
fn claim_all(
  queue: Table(String, String),
  claimed: List(String),
) -> Result(List(String), EtsError) {
  use next <- try(claim_next(queue))
  case next {
    Some(#(job_id, _job)) -> claim_all(queue, [job_id, ..claimed])
    None -> Ok(claimed)
  }
}
