//// Tests for the snippets of the caching guide
//// (docs/guides/caching.md). Each test runs a snippet and asserts the
//// exact value that the guide shows. The output that the guide shows is
//// compared with the files in test/outputs.

import dream_ets/encoders.{string_decoder, string_encoder}
import dream_ets/operations.{get, member, set}
import dream_ets/table.{type Table, get_table_ref, new_table}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import fixtures/output_file.{calls, read, value}
import gleam/list.{sort}
import gleam/option.{None, Some}
import gleam/string.{compare, inspect}
import snippets/guide_caching_entry.{type Entry, Profile, create_profile_cache}
import snippets/guide_caching_lookup.{lookup, remember}
import snippets/guide_caching_maintenance.{
  cached_profiles, cached_user_ids, clear, entry_count, forget,
}
import snippets/guide_caching_read_through.{get_profile}
import snippets/guide_caching_settings.{create_busy_profile_cache}

pub fn tests() -> TestSuite {
  describe("caching guide", [
    it("step 2: lookup gives the output that the guide shows", fn() {
      // Arrange
      let assert Ok(cache) = create_profile_cache("guide_cache_lookup")
      let assert Ok(Nil) = remember(cache, "user:1", ada, 1000)

      // Act
      let fresh = lookup(cache, "user:1", 1200)
      let stale = lookup(cache, "user:1", 1300)

      // Assert
      calls([
        #("lookup(cache, \"user:1\", 1200)", inspect(fresh)),
        #("lookup(cache, \"user:1\", 1300)", inspect(stale)),
      ])
      |> should
      |> be_equal(read("guide_caching_lookup"))
      |> or_fail_with("Expected the output of guide_caching_lookup.txt")
    }),
    it("step 2: lookup removes a stale profile", fn() {
      // Arrange
      let assert Ok(cache) = create_profile_cache("guide_cache_stale_removed")
      let assert Ok(Nil) = remember(cache, "user:1", ada, 1000)
      let assert Ok(None) = lookup(cache, "user:1", 1300)

      // Act
      let still_there = member(cache, "user:1")

      // Assert
      still_there
      |> should
      |> be_equal(Ok(False))
      |> or_fail_with("Expected the stale entry to be gone")
    }),
    it("step 2: lookup misses an entry that does not decode", fn() {
      // Arrange
      let assert Ok(cache) = create_profile_cache("guide_cache_old_format")
      // An older version of the program stored a plain String
      let old_view =
        new_table(
          get_table_ref(cache),
          "guide_cache_old_format",
          string_encoder,
          string_decoder(),
          string_encoder,
          string_decoder(),
        )
      let assert Ok(Nil) = set(old_view, "user:1", "Ada")

      // Act
      let found = lookup(cache, "user:1", 1000)

      // Assert
      found
      |> should
      |> be_equal(Ok(None))
      |> or_fail_with("Expected a miss for the old format")
    }),
    it("step 2: get returns DecodeError for an entry in an old format", fn() {
      // Arrange
      let assert Ok(cache) = create_profile_cache("guide_cache_decode_error")
      let old_view =
        new_table(
          get_table_ref(cache),
          "guide_cache_decode_error",
          string_encoder,
          string_decoder(),
          string_encoder,
          string_decoder(),
        )
      let assert Ok(Nil) = set(old_view, "user:1", "Ada")

      // Act
      let found = get(cache, "user:1")

      // Assert
      value(found)
      |> should
      |> be_equal(read("guide_caching_decode_error"))
      |> or_fail_with("Expected the output of guide_caching_decode_error.txt")
    }),
    it("step 3: get_profile gives the output that the guide shows", fn() {
      // Arrange
      let assert Ok(cache) = create_profile_cache("guide_cache_read_through")
      let assert Ok(empty) = create_profile_cache("guide_cache_read_empty")

      // Act
      let loaded = get_profile(cache, "user:1", 1000, load_ada)
      let cached = get_profile(cache, "user:1", 1100, database_down)
      let failed = get_profile(empty, "user:1", 1000, database_down)

      // Assert
      calls([
        #("get_profile(cache, \"user:1\", 1000, load_ada)", inspect(loaded)),
        #(
          "get_profile(cache, \"user:1\", 1100, database_down)",
          inspect(cached),
        ),
        #(
          "get_profile(empty, \"user:1\", 1000, database_down)",
          inspect(failed),
        ),
      ])
      |> should
      |> be_equal(read("guide_caching_read_through"))
      |> or_fail_with("Expected the output of guide_caching_read_through.txt")
    }),
    it(
      "step 4: the maintenance functions give the output that the guide shows",
      fn() {
        // Arrange
        let cache = two_profiles("guide_cache_maintenance")

        // Act
        let user_ids = cached_user_ids(cache)
        let two_entries = entry_count(cache)
        let assert Ok(Nil) = forget(cache, "user:1")
        let one_entry = entry_count(cache)
        let assert Ok(Nil) = clear(cache)
        let no_entries = entry_count(cache)

        // Assert
        calls([
          #("cached_user_ids(cache)", inspect(user_ids)),
          #("entry_count(cache)", inspect(two_entries)),
          #(
            "forget(cache, \"user:1\") then entry_count(cache)",
            inspect(one_entry),
          ),
          #("clear(cache) then entry_count(cache)", inspect(no_entries)),
        ])
        |> should
        |> be_equal(read("guide_caching_maintenance"))
        |> or_fail_with("Expected the output of guide_caching_maintenance.txt")
      },
    ),
    it("step 4: cached_profiles lists the profiles", fn() {
      // Arrange
      let cache = two_profiles("guide_cache_profiles")

      // Act
      let assert Ok(profiles) = cached_profiles(cache)

      // Assert
      sort(profiles, fn(left, right) { compare(left.name, right.name) })
      |> should
      |> be_equal([ada, Profile(name: "Grace", plan: "free")])
      |> or_fail_with("Expected both profiles")
    }),
    it("step 5: the busy cache stores and reads profiles", fn() {
      // Arrange
      let assert Ok(cache) = create_busy_profile_cache("guide_cache_busy")
      let assert Ok(Nil) = remember(cache, "user:1", ada, 1000)

      // Act
      let found = lookup(cache, "user:1", 1000)

      // Assert
      found
      |> should
      |> be_equal(Ok(Some(ada)))
      |> or_fail_with("Expected the profile")
    }),
  ])
}

const ada = Profile(name: "Ada", plan: "pro")

fn load_ada(_user_id: String) -> Result(guide_caching_entry.Profile, String) {
  Ok(ada)
}

fn database_down(
  _user_id: String,
) -> Result(guide_caching_entry.Profile, String) {
  Error("database is down")
}

fn two_profiles(name: String) -> Table(String, Entry) {
  let assert Ok(cache) = create_profile_cache(name)
  let assert Ok(Nil) = remember(cache, "user:2", Profile("Grace", "free"), 1000)
  let assert Ok(Nil) = remember(cache, "user:1", ada, 1000)
  cache
}
