//// Doc comments: dream_ets/helpers
////
//// The examples in the doc comments of the helpers module.

import dream_ets/config.{create, new, set_string_key, set_string_value}
import dream_ets/helpers.{
  add_to_counter, create_counter, create_string_table, decrement, increment,
  remove_from_counter,
}
import dream_ets/operations.{get, set}
import dream_ets/table.{type EtsError, get_table_name}
import gleam/option.{type Option}
import gleam/result.{try}

pub fn quick_start() -> Result(#(Int, String), EtsError) {
  // Create a counter table
  use counter <- try(create_counter("doc_helpers_page_views"))
  use count <- try(increment(counter, "homepage"))

  // Create a string-to-string cache
  use cache <- try(create_string_table("doc_helpers_user_cache"))

  Ok(#(count, get_table_name(cache)))
}

pub fn count_page_views() -> Result(List(Int), EtsError) {
  // Create counter
  use counter <- try(create_counter("doc_helpers_counter"))

  // Increment counters
  use first <- try(increment(counter, "homepage"))
  use second <- try(increment(counter, "homepage"))
  use about <- try(increment(counter, "about"))
  Ok([first, second, about])
}

pub fn counter_with_builder() -> Result(String, EtsError) {
  use counter <- try(
    new("doc_helpers_counter_builder")
    |> config.counter()
    |> create(),
  )
  Ok(get_table_name(counter))
}

pub fn cache_user() -> Result(Option(String), EtsError) {
  // Create cache
  use cache <- try(create_string_table("doc_helpers_cache"))

  // Use it
  use _ <- try(set(cache, "user:123", "Alice"))
  get(cache, "user:123")
}

pub fn string_table_with_builder() -> Result(String, EtsError) {
  use cache <- try(
    new("doc_helpers_cache_builder")
    |> set_string_key()
    |> set_string_value()
    |> create(),
  )
  Ok(get_table_name(cache))
}

pub fn count_requests() -> Result(List(Int), EtsError) {
  use counter <- try(create_counter("doc_helpers_metrics"))

  // The first increment creates the key with value 1
  use first <- try(increment(counter, "requests"))

  // Later increments add 1
  use second <- try(increment(counter, "requests"))
  use third <- try(increment(counter, "requests"))
  Ok([first, second, third])
}

pub fn add_points() -> Result(List(Int), EtsError) {
  use counter <- try(create_counter("doc_helpers_scores"))

  // Add 10 points
  use first <- try(add_to_counter(counter, "player1", 10))
  use second <- try(add_to_counter(counter, "player1", 10))

  // A negative amount subtracts
  use third <- try(add_to_counter(counter, "player1", -5))
  Ok([first, second, third])
}

pub fn use_widgets() -> Result(List(Int), EtsError) {
  use counter <- try(create_counter("doc_helpers_inventory"))

  // Set the initial value
  use _ <- try(set(counter, "widgets", 100))

  // Decrement as items are used
  use first <- try(decrement(counter, "widgets"))
  use second <- try(decrement(counter, "widgets"))
  Ok([first, second])
}

pub fn deduct_api_calls() -> Result(List(Int), EtsError) {
  use counter <- try(create_counter("doc_helpers_quota"))

  // Set the initial quota
  use _ <- try(set(counter, "api_calls", 1000))

  // Deduct a batch of API calls
  use first <- try(remove_from_counter(counter, "api_calls", 100))
  use second <- try(remove_from_counter(counter, "api_calls", 50))
  Ok([first, second])
}
