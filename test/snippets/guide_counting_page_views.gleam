//// Guide: Counting events, step 1 and step 2
////
//// Counts page views in one process, and reads the counts for a report.

import dream_ets/helpers.{create_counter, increment}
import dream_ets/operations.{get, get_pairs}
import dream_ets/table.{type EtsError, type Table}
import gleam/list.{sort}
import gleam/option.{unwrap}
import gleam/result.{map, try}
import gleam/string.{compare}

pub fn count_three_views() -> Result(Int, EtsError) {
  use views <- try(create_counter("page_views_by_path"))
  use _ <- try(increment(views, "/"))
  use _ <- try(increment(views, "/about"))
  increment(views, "/")
}

/// The count of one path. A path with no views has no key, so it is 0.
pub fn views_of(
  views: Table(String, Int),
  path: String,
) -> Result(Int, EtsError) {
  use count <- map(get(views, path))
  unwrap(count, 0)
}

/// Every path with its count, sorted by path.
pub fn report(
  views: Table(String, Int),
) -> Result(List(#(String, Int)), EtsError) {
  use pairs <- map(get_pairs(views))
  sort(pairs, fn(left, right) { compare(left.0, right.0) })
}
