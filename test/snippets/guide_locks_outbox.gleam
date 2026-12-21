//// Guide: Locks and work queues, step 4
////
//// An outbox in a duplicate_bag table. Many messages wait under one user
//// key, and a sender takes them all at once.

import dream_ets/config.{
  create, key_string, new, table_type, table_type_duplicate_bag, value_string,
}
import dream_ets/operations.{set, take_all}
import dream_ets/table.{type EtsError, type Table}
import gleam/result.{try}

pub fn create_outbox(name: String) -> Result(Table(String, String), EtsError) {
  new(name)
  // One key can hold many values, also identical ones
  |> table_type(table_type_duplicate_bag())
  |> key_string()
  |> value_string()
  |> create()
}

/// Adds a message. In a bag table, `set` adds a value. It does not
/// replace the values that are there.
pub fn queue_message(
  outbox: Table(String, String),
  user_id: String,
  message: String,
) -> Result(Nil, EtsError) {
  set(outbox, user_id, message)
}

/// Removes and returns every waiting message of the user, in one step.
pub fn take_messages(
  outbox: Table(String, String),
  user_id: String,
) -> Result(List(String), EtsError) {
  take_all(outbox, user_id)
}

pub fn three_messages_for_ada() -> Result(List(String), EtsError) {
  use outbox <- try(create_outbox("user_outbox"))
  use Nil <- try(queue_message(outbox, "user:ada", "Welcome"))
  use Nil <- try(queue_message(outbox, "user:ada", "Your invoice"))
  use Nil <- try(queue_message(outbox, "user:ada", "Your invoice"))
  take_messages(outbox, "user:ada")
}
