//// Guide: Locks and work queues, step 3
////
//// A work queue in an ordered_set table. Each job is claimed by one worker
//// only, even when workers claim at the same time.

import dream_ets/config.{
  create, new, set_string_key, set_string_value, set_table_type,
  table_type_ordered_set,
}
import dream_ets/operations.{keys, set, take}
import dream_ets/table.{type EtsError, type Table}
import gleam/option.{type Option, None, Some}
import gleam/result.{try}

pub fn create_queue(name: String) -> Result(Table(String, String), EtsError) {
  new(name)
  // Keys stay sorted, so the oldest job id comes first
  |> set_table_type(table_type_ordered_set())
  |> set_string_key()
  |> set_string_value()
  |> create()
}

pub fn add_job(
  queue: Table(String, String),
  job_id: String,
  job: String,
) -> Result(Nil, EtsError) {
  set(queue, job_id, job)
}

/// Removes and returns the first job that no other worker took.
pub fn claim_next(
  queue: Table(String, String),
) -> Result(Option(#(String, String)), EtsError) {
  use job_ids <- try(keys(queue))
  claim_first(queue, job_ids)
}

fn claim_first(
  queue: Table(String, String),
  job_ids: List(String),
) -> Result(Option(#(String, String)), EtsError) {
  case job_ids {
    [] -> Ok(None)
    [job_id, ..rest] -> {
      // take reads and removes in one step, so only one worker gets the job
      use taken <- try(take(queue, job_id))
      claimed_or_next(queue, job_id, taken, rest)
    }
  }
}

fn claimed_or_next(
  queue: Table(String, String),
  job_id: String,
  taken: Option(String),
  rest: List(String),
) -> Result(Option(#(String, String)), EtsError) {
  case taken {
    Some(job) -> Ok(Some(#(job_id, job)))
    // Another worker took this job first. Try the next one.
    None -> claim_first(queue, rest)
  }
}
