//// Doc comments: dream_ets/operations
////
//// The examples in the doc comments of the operations module.

import dream_errors.{get_message}
import dream_ets/helpers.{create_string_table}
import dream_ets/operations.{
  add_if_absent, delete, delete_all_objects, delete_table, get, get_all,
  get_pairs, keys, load_from_file, match, match_object, remove_all_values,
  save_to_file, select, set, set_element, size, take, values,
}
import dream_ets/table.{type EtsError, type Table, ets_error_to_error}
import gleam/dynamic.{type Dynamic, array}
import gleam/erlang/atom.{create, to_dynamic}
import gleam/int.{to_string}
import gleam/list.{fold, map}
import gleam/option.{type Option, None, Some}
import gleam/result.{try}
import gleam/string.{length}

pub fn crud() -> Result(Option(String), EtsError) {
  // Create table
  use cache <- try(create_string_table("doc_operations_crud"))

  // Basic CRUD
  use _ <- try(set(cache, "user:123", "Alice"))
  use _ <- try(get(cache, "user:123"))
  use _ <- try(delete(cache, "user:123"))
  get(cache, "user:123")
}

pub fn set_twice(users: Table(String, String)) -> Result(Nil, EtsError) {
  use _ <- try(set(users, "user:123", "Alice"))
  // In a set table, this replaces the existing value
  set(users, "user:123", "Bob")
}

pub fn describe_user(users: Table(String, String), key: String) -> String {
  case get(users, key) {
    Ok(Some(name)) -> "Found: " <> name
    Ok(None) -> "User not found"
    Error(error) -> "Lookup failed: " <> get_message(ets_error_to_error(error))
  }
}

pub fn remove_user(users: Table(String, String)) -> Result(Nil, EtsError) {
  delete(users, "user:123")
}

pub fn drop_table(users: Table(String, String)) -> Result(Nil, EtsError) {
  delete_table(users)
}

pub fn describe_size(users: Table(String, String)) -> String {
  case size(users) {
    Ok(count) -> "Table has " <> to_string(count) <> " entries"
    Error(error) -> "Size failed: " <> get_message(ets_error_to_error(error))
  }
}

pub fn list_keys(users: Table(String, String)) -> List(String) {
  case keys(users) {
    Ok(all_keys) -> map(all_keys, fn(key) { "Key: " <> key })
    Error(error) -> ["Keys failed: " <> get_message(ets_error_to_error(error))]
  }
}

pub fn count_characters(users: Table(String, String)) -> Result(Int, EtsError) {
  case values(users) {
    Ok(all_values) ->
      Ok(fold(all_values, 0, fn(total, value) { total + length(value) }))
    Error(error) -> Error(error)
  }
}

pub fn list_pairs(users: Table(String, String)) -> List(String) {
  case get_pairs(users) {
    Ok(pairs) -> map(pairs, fn(pair) { pair.0 <> " => " <> pair.1 })
    Error(error) -> ["List failed: " <> get_message(ets_error_to_error(error))]
  }
}

pub fn create_user(users: Table(String, String)) -> String {
  case add_if_absent(users, "user:123", "Alice") {
    Ok(True) -> "User created"
    Ok(False) -> "User already exists"
    Error(error) -> "Insert failed: " <> get_message(ets_error_to_error(error))
  }
}

pub fn register_user(
  users: Table(String, String),
  user_id: String,
  name: String,
) -> Result(String, String) {
  case add_if_absent(users, user_id, name) {
    Ok(True) -> Ok("User registered")
    Ok(False) -> Error("User ID already taken")
    Error(error) ->
      Error("Database error: " <> get_message(ets_error_to_error(error)))
  }
}

pub fn acquire_lock(
  locks: Table(String, String),
  resource_id: String,
  owner_id: String,
) -> Result(String, String) {
  case add_if_absent(locks, resource_id, owner_id) {
    Ok(True) -> Ok("Lock acquired")
    Ok(False) -> Error("Resource locked by another process")
    Error(error) ->
      Error("Lock system error: " <> get_message(ets_error_to_error(error)))
  }
}

pub fn take_job(jobs: Table(String, String)) -> String {
  case take(jobs, "job:123") {
    // The job is now removed from the queue
    Ok(Some(job)) -> "Processing " <> job
    Ok(None) -> "Job not found"
    Error(error) -> "Take failed: " <> get_message(ets_error_to_error(error))
  }
}

pub fn claim_next_job(
  queue: Table(String, String),
  worker_id: String,
) -> String {
  case take(queue, "next_job") {
    // This worker claimed the job atomically
    Ok(Some(job)) -> worker_id <> " claimed " <> job
    // No jobs available
    Ok(None) -> worker_id <> " found no job"
    Error(error) -> "Queue error: " <> get_message(ets_error_to_error(error))
  }
}

pub fn evict_entry(
  cache: Table(String, String),
  key: String,
) -> Result(String, String) {
  case take(cache, key) {
    Ok(Some(old_value)) -> Ok(old_value)
    Ok(None) -> Error("Key not in cache")
    Error(error) ->
      Error("Cache error: " <> get_message(ets_error_to_error(error)))
  }
}

pub fn use_token(
  tokens: Table(String, String),
  token_id: String,
) -> Result(String, String) {
  case take(tokens, token_id) {
    // A token can be used only once
    Ok(Some(token_data)) -> Ok(token_data)
    Ok(None) -> Error("Invalid or already used token")
    Error(error) ->
      Error("Token system error: " <> get_message(ets_error_to_error(error)))
  }
}

// Race condition: another process can change the value between get and delete
pub fn get_then_delete(
  cache: Table(String, String),
  key: String,
) -> Result(Option(String), EtsError) {
  use value <- try(get(cache, key))
  use _ <- try(delete(cache, key))
  Ok(value)
}

// Atomic: get and delete in one operation
pub fn take_value(
  cache: Table(String, String),
  key: String,
) -> Result(Option(String), EtsError) {
  take(cache, key)
}

pub fn replace_value(
  users: Table(String, String),
) -> Result(Option(String), EtsError) {
  use _ <- try(set(users, "user:123", "Alice"))
  // Position 2 is the value in the {key, value} object
  use _ <- try(set_element(users, "user:123", 2, dynamic.string("Bob")))
  get(users, "user:123")
}

pub fn clear_cache(cache: Table(String, String)) -> Result(Int, EtsError) {
  use _ <- try(set(cache, "a", "1"))
  use _ <- try(delete_all_objects(cache))
  // The table still exists, and it is empty
  size(cache)
}

pub fn match_pairs(
  users: Table(String, String),
) -> Result(List(Dynamic), EtsError) {
  // The pattern {'$1', '$2'} binds the key and the value of each object
  let pattern =
    array([
      to_dynamic(create("$1")),
      to_dynamic(create("$2")),
    ])
  match(users, pattern)
}

pub fn match_alice(
  users: Table(String, String),
) -> Result(List(Dynamic), EtsError) {
  // The pattern {'_', <<"Alice">>} matches every object with the value Alice
  let pattern = array([to_dynamic(create("_")), dynamic.string("Alice")])
  match_object(users, pattern)
}

pub fn select_values(
  users: Table(String, String),
) -> Result(List(Dynamic), EtsError) {
  // [{{'$1', '$2'}, [], ['$2']}] returns the value of each object
  let match_spec =
    dynamic.list([
      array([
        array([
          to_dynamic(create("$1")),
          to_dynamic(create("$2")),
        ]),
        dynamic.list([]),
        dynamic.list([to_dynamic(create("$2"))]),
      ]),
    ])
  select(users, match_spec)
}

pub fn save_and_load(
  users: Table(String, String),
  filename: String,
) -> Result(Option(String), EtsError) {
  use _ <- try(set(users, "user:123", "Alice"))
  use _ <- try(save_to_file(users, filename))
  use _ <- try(delete_table(users))
  use _ <- try(load_from_file(filename))
  // The loaded table has the same name, so `users` finds it again
  get(users, "user:123")
}

pub fn tags_of_post(
  tags: Table(String, String),
) -> Result(List(String), EtsError) {
  // `tags` is a bag table, so one key can have several values
  use _ <- try(set(tags, "post-1", "gleam"))
  use _ <- try(set(tags, "post-1", "erlang"))
  get_all(tags, "post-1")
}

pub fn remove_tags(
  tags: Table(String, String),
) -> Result(List(String), EtsError) {
  // Read and remove every value of the key in one operation
  remove_all_values(tags, "post-1")
}
