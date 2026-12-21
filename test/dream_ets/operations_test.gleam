//// Tests for `dream_ets/operations`.
////
//// The bulk and match tests use ordered_set tables, so that ETS returns the
//// objects in key order. On a deleted table, each operation must return
//// `Error(TableNotFound)` and must not crash the calling process. When ETS
//// holds data that the decoders of the table cannot read, the operations
//// return `DecodeError`.

import dream_ets/config.{
  type TableType, access, access_private, key, key_string, new, table_type_bag,
  table_type_duplicate_bag, table_type_ordered_set, table_type_set, value,
  value_string,
}
import dream_ets/encoders.{
  bool_decoder, bool_encoder, float_decoder, float_encoder, int_decoder,
  int_encoder, string_encoder,
}
import dream_ets/helpers.{new_string_table}
import dream_ets/operations.{
  delete, delete_all_objects, delete_table, get, get_all, insert_new, keys,
  load_from_file, match, match_object, member, save_to_file, select, set, size,
  take, take_all, to_list, update_element, values,
}
import dream_ets/table.{
  type EtsError, type Table, DecodeError, OperationFailed, TableNotFound,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/bag_table.{bag_string_table, two_values}
import fixtures/deleted_table.{deleted_string_table}
import fixtures/guarded_table.{private_string_table, protected_string_table}
import fixtures/key_only_file.{write}
import fixtures/other_process.{run}
import gleam/dynamic.{array, list}
import gleam/dynamic/decode.{type Decoder, failure, int, map, success, then}
import gleam/erlang/atom.{to_dynamic}
import gleam/option.{None, Some}
import gleam/result
import gleam/string.{uppercase}

pub fn tests() -> TestSuite {
  describe("dream_ets/operations", [
    group("set", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_set"))

          // Act
          set(deleted, "key", "value")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("set on a deleted table should return TableNotFound")
      }),
      it("replaces the value in a set table", fn() {
        // Arrange
        let result = {
          use users <- result.try(typed_string_table(
            "ops_set_type_set",
            table_type_set(),
          ))
          use _ <- result.try(set(users, "user:1", "Alice"))
          use _ <- result.try(set(users, "user:1", "Bob"))
          use _ <- result.try(set(users, "user:1", "Bob"))

          // Act
          get_all(users, "user:1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["Bob"]))
        |> or_fail_with("Should keep the last value")
      }),
      it("replaces the value in an ordered_set table", fn() {
        // Arrange
        let result = {
          use users <- result.try(typed_string_table(
            "ops_set_type_ordered",
            table_type_ordered_set(),
          ))
          use _ <- result.try(set(users, "user:1", "Alice"))
          use _ <- result.try(set(users, "user:1", "Bob"))
          use _ <- result.try(set(users, "user:1", "Bob"))

          // Act
          get_all(users, "user:1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["Bob"]))
        |> or_fail_with("Should keep the last value")
      }),
      it("adds a different value in a bag table", fn() {
        // Arrange
        let result = {
          use users <- result.try(typed_string_table(
            "ops_set_type_bag",
            table_type_bag(),
          ))
          use _ <- result.try(set(users, "user:1", "Alice"))
          use _ <- result.try(set(users, "user:1", "Bob"))
          use _ <- result.try(set(users, "user:1", "Bob"))

          // Act
          get_all(users, "user:1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["Alice", "Bob"]))
        |> or_fail_with("Should keep each different value once")
      }),
      it("adds every value in a duplicate_bag table", fn() {
        // Arrange
        let result = {
          use users <- result.try(typed_string_table(
            "ops_set_type_dup_bag",
            table_type_duplicate_bag(),
          ))
          use _ <- result.try(set(users, "user:1", "Alice"))
          use _ <- result.try(set(users, "user:1", "Bob"))
          use _ <- result.try(set(users, "user:1", "Bob"))

          // Act
          get_all(users, "user:1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["Alice", "Bob", "Bob"]))
        |> or_fail_with("Should keep every value")
      }),
      it("returns Ok for a new key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_set_new"))

          // Act
          set(strings, "key1", "value1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Nil))
        |> or_fail_with("Should set the value")
      }),
      it("replaces the value of an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_set_update"))
          use _ <- result.try(set(strings, "key1", "original"))

          // Act
          use _ <- result.try(set(strings, "key1", "updated"))
          get(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("updated")))
        |> or_fail_with("Should replace the value")
      }),
    ]),
    group("get", [
      it("returns a value that another process set in a public table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(
            new_string_table("concurrency_public")
            |> result.replace_error("create failed"),
          )
          use set_result <- result.try(
            run(fn() { set(strings, "from", "child") }),
          )
          use _ <- result.try(set_result |> result.replace_error("set failed"))

          // Act
          get(strings, "from")
          |> result.replace_error("get failed")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("child")))
        |> or_fail_with("Should read the value that the child process set")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_get"))

          // Act
          get(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("get on a deleted table should return TableNotFound")
      }),
      it("returns None for a missing key in an empty table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("errors_get"))

          // Act
          get(strings, "nonexistent")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(None))
        |> or_fail_with("Should return None")
      }),
      it("returns the value of an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_get_existing"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          get(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value1")))
        |> or_fail_with("Should return the value")
      }),
      it("returns None for a missing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_get_missing"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          get(strings, "nonexistent")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(None))
        |> or_fail_with("Should return None")
      }),
      it("returns an Int value as an Int", fn() {
        // Arrange
        let config_value =
          new("types_int_value")
          |> key_string()
          |> value(int_encoder, int_decoder())

        // Act
        let result = {
          use ints <- result.try(config.create(config_value))
          use _ <- result.try(set(ints, "key1", 42))
          get(ints, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(42)))
        |> or_fail_with("Should return 42")
      }),
      it("returns OperationFailed for a bag key with two values", fn() {
        // Arrange
        let config_value =
          new("types_bag_get")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_bag())

        // Act
        let result = {
          use bag <- result.try(config.create(config_value))
          use _ <- result.try(set(bag, "key", "first"))
          use _ <- result.try(set(bag, "key", "second"))
          get(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(OperationFailed("the key has 2 values, use get_all")))
        |> or_fail_with("Should name get_all for a key with two values")
      }),
      it("returns DecodeError for a loaded object that has no value", fn() {
        // Arrange
        let filename = "build/types_key_only_get.ets"
        write("types_key_only_get", "key", filename)
        let config_value =
          new("types_key_only_get")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(delete_table(strings))
          use _ <- result.try(load_from_file(filename))

          // Act
          get(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("Field", "Nothing", ["1"]))),
        )
        |> or_fail_with("Should fail to read the value of the object")
      }),
      it("returns DecodeError for a value that does not decode", fn() {
        // Arrange: the value decoder reads only values below 10
        let config_value =
          new("types_value_bad_get")
          |> key_string()
          |> value(int_encoder, small_int_decoder())
        let result = {
          use numbers <- result.try(config.create(config_value))
          use _ <- result.try(set(numbers, "key", 10))

          // Act
          get(numbers, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("SmallInt", "Int", []))),
        )
        |> or_fail_with("Should fail to decode the value")
      }),
    ]),
    group("delete", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_delete"))

          // Act
          delete(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("delete on a deleted table should return TableNotFound")
      }),
      it("returns Ok for a missing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("errors_delete"))

          // Act
          delete(strings, "nonexistent")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Nil))
        |> or_fail_with("Should succeed for a missing key")
      }),
      it("removes an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_delete"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          use _ <- result.try(delete(strings, "key1"))
          get(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(None))
        |> or_fail_with("Should remove the key")
      }),
    ]),
    group("member", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_member"))

          // Act
          member(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("member on a deleted table should return TableNotFound")
      }),
      it("returns True for an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_member_true"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          member(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(True))
        |> or_fail_with("Should find the key")
      }),
      it("returns False for a missing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_member_false"))

          // Act
          member(strings, "nonexistent")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("Should not find the key")
      }),
    ]),
    group("delete_table", [
      it("returns TableNotFound when the table is already deleted", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_delete_table"))

          // Act
          delete_table(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "delete_table on a deleted table should return TableNotFound",
        )
      }),
      it("returns Ok for an existing table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_drop"))

          // Act
          delete_table(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Nil))
        |> or_fail_with("Should delete the table")
      }),
      it("removes the table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_drop_gone"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          use _ <- result.try(delete_table(strings))
          get(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("Should not find the deleted table")
      }),
    ]),
    group("size", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_size"))

          // Act
          size(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("size on a deleted table should return TableNotFound")
      }),
      it("returns the number of objects", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_size"))
          use _ <- result.try(set(strings, "a", "1"))
          use _ <- result.try(set(strings, "b", "2"))
          use _ <- result.try(set(strings, "c", "3"))

          // Act
          size(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(3))
        |> or_fail_with("Should count three objects")
      }),
      it("returns 0 for an empty table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_size_empty"))

          // Act
          size(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(0))
        |> or_fail_with("Should count no objects")
      }),
      it("counts each value of a bag key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("ops_size_bag"))

          // Act
          size(bag)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(2))
        |> or_fail_with("Should count two objects under one key")
      }),
      it("counts each copy in a duplicate_bag table", fn() {
        // Arrange
        let result = {
          use bag <- result.try(typed_string_table(
            "ops_size_dup_bag",
            table_type_duplicate_bag(),
          ))
          use _ <- result.try(set(bag, "key", "same"))
          use _ <- result.try(set(bag, "key", "same"))

          // Act
          size(bag)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(2))
        |> or_fail_with("Should count two copies of one object")
      }),
    ]),
    group("keys", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_keys"))

          // Act
          keys(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("keys on a deleted table should return TableNotFound")
      }),
      it("returns the keys of an ordered table in ascending order", fn() {
        // Arrange
        let config_value =
          new("ops_keys")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "a", "1"))
          use _ <- result.try(set(strings, "b", "2"))
          use _ <- result.try(set(strings, "c", "3"))

          // Act
          keys(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["a", "b", "c"]))
        |> or_fail_with("Should return the keys in ascending order")
      }),
      it("returns an empty list for an empty table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_keys_empty"))

          // Act
          keys(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("Should return no keys")
      }),
      it("returns typed keys", fn() {
        // Arrange
        let config_value =
          new("types_keys")
          |> key(int_encoder, int_decoder())
          |> value_string()
          |> config.table_type(table_type_ordered_set())

        // Act
        let result = {
          use numbers <- result.try(config.create(config_value))
          use _ <- result.try(set(numbers, 1, "one"))
          use _ <- result.try(set(numbers, 2, "two"))
          keys(numbers)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([1, 2]))
        |> or_fail_with("Should return both Int keys in ascending order")
      }),
      it("returns DecodeError when the first key does not decode", fn() {
        // Arrange: the key decoder reads only keys below 10
        let config_value =
          new("types_keys_first_bad")
          |> key(int_encoder, small_int_decoder())
          |> value_string()

        // Act
        let result = {
          use numbers <- result.try(config.create(config_value))
          use _ <- result.try(set(numbers, 10, "ten"))
          keys(numbers)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("SmallInt", "Int", []))),
        )
        |> or_fail_with("Should fail to decode the first key")
      }),
      it("returns DecodeError when a later key does not decode", fn() {
        // Arrange: the key decoder reads only keys below 10. In an
        // ordered_set the key 1 comes before the key 10.
        let config_value =
          new("types_keys_later_bad")
          |> key(int_encoder, small_int_decoder())
          |> value_string()
          |> config.table_type(table_type_ordered_set())

        // Act
        let result = {
          use numbers <- result.try(config.create(config_value))
          use _ <- result.try(set(numbers, 1, "one"))
          use _ <- result.try(set(numbers, 10, "ten"))
          keys(numbers)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("SmallInt", "Int", []))),
        )
        |> or_fail_with("Should fail to decode the second key")
      }),
    ]),
    group("values", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_values"))

          // Act
          values(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("values on a deleted table should return TableNotFound")
      }),
      it("returns the values in the order of the keys", fn() {
        // Arrange
        let config_value =
          new("ops_values")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "a", "1"))
          use _ <- result.try(set(strings, "b", "2"))

          // Act
          values(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["1", "2"]))
        |> or_fail_with("Should return every value")
      }),
      it("returns typed values", fn() {
        // Arrange
        let config_value =
          new("types_values")
          |> key(int_encoder, int_decoder())
          |> value(float_encoder, float_decoder())
          |> config.table_type(table_type_ordered_set())

        // Act
        let result = {
          use prices <- result.try(config.create(config_value))
          use _ <- result.try(set(prices, 1, 1.5))
          use _ <- result.try(set(prices, 2, 2.5))
          values(prices)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([1.5, 2.5]))
        |> or_fail_with(
          "Should return both Float values in the order of the keys",
        )
      }),
      it("returns OperationFailed when a listed key is not found", fn() {
        // Arrange: the key decoder changes the key, so a lookup with the
        // decoded key finds nothing
        let config_value =
          new("types_values_missing")
          |> key(string_encoder, map(decode.string, uppercase))
          |> value_string()

        // Act
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "a", "value"))
          values(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed(
            "Key disappeared during iteration (concurrent delete?)",
          )),
        )
        |> or_fail_with("Should report the missing key")
      }),
    ]),
    group("to_list", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_to_list"))

          // Act
          to_list(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "to_list on a deleted table should return TableNotFound",
        )
      }),
      it("returns the pairs in the order of the keys", fn() {
        // Arrange
        let config_value =
          new("ops_to_list")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "a", "1"))
          use _ <- result.try(set(strings, "b", "2"))

          // Act
          to_list(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([#("a", "1"), #("b", "2")]))
        |> or_fail_with("Should return every pair")
      }),
      it("returns typed pairs", fn() {
        // Arrange
        let config_value =
          new("types_pairs")
          |> key_string()
          |> value(bool_encoder, bool_decoder())
          |> config.table_type(table_type_ordered_set())

        // Act
        let result = {
          use flags <- result.try(config.create(config_value))
          use _ <- result.try(set(flags, "a", True))
          use _ <- result.try(set(flags, "b", False))
          to_list(flags)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([#("a", True), #("b", False)]))
        |> or_fail_with("Should return both pairs in the order of the keys")
      }),
      it("returns OperationFailed when a listed key is not found", fn() {
        // Arrange: the key decoder changes the key, so a lookup with the
        // decoded key finds nothing
        let config_value =
          new("types_to_list_missing")
          |> key(string_encoder, map(decode.string, uppercase))
          |> value_string()

        // Act
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "a", "value"))
          to_list(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed(
            "Key disappeared during iteration (concurrent delete?)",
          )),
        )
        |> or_fail_with("Should report the missing key")
      }),
    ]),
    group("insert_new", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_insert_new"))

          // Act
          insert_new(deleted, "key", "value")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "insert_new on a deleted table should return TableNotFound",
        )
      }),
      it("returns True for a new key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_insert_new"))

          // Act
          insert_new(strings, "key1", "value1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(True))
        |> or_fail_with("Should insert the new key")
      }),
      it("returns False for an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_insert_existing"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          insert_new(strings, "key1", "value2")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("Should not insert an existing key")
      }),
      it("keeps the value of an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_insert_keep"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          use _ <- result.try(insert_new(strings, "key1", "value2"))
          get(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value1")))
        |> or_fail_with("Should keep the first value")
      }),
    ]),
    group("take", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_take"))

          // Act
          take(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("take on a deleted table should return TableNotFound")
      }),
      it("returns the value of an existing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_take_value"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          take(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value1")))
        |> or_fail_with("Should return the value")
      }),
      it("removes the key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_take_removes"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          use _ <- result.try(take(strings, "key1"))
          member(strings, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("Should remove the key")
      }),
      it("returns None for a missing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_take_missing"))

          // Act
          take(strings, "nonexistent")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(None))
        |> or_fail_with("Should return None")
      }),
      it("returns OperationFailed for a bag key with two values", fn() {
        // Arrange
        let config_value =
          new("types_bag_take")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_bag())

        // Act
        let result = {
          use bag <- result.try(config.create(config_value))
          use _ <- result.try(set(bag, "key", "first"))
          use _ <- result.try(set(bag, "key", "second"))
          take(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed("the key has 2 values, use take_all")),
        )
        |> or_fail_with("Should name take_all for a key with two values")
      }),
      it("returns DecodeError for a loaded object that has no value", fn() {
        // Arrange
        let filename = "build/types_key_only_take.ets"
        write("types_key_only_take", "key", filename)
        let config_value =
          new("types_key_only_take")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(delete_table(strings))
          use _ <- result.try(load_from_file(filename))

          // Act
          take(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("Field", "Nothing", ["1"]))),
        )
        |> or_fail_with("Should fail to read the value of the object")
      }),
    ]),
    group("get_all", [
      it("returns both values of a bag key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("get_all_bag"))

          // Act
          get_all(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["first", "second"]))
        |> or_fail_with("Should return both values of the key")
      }),
      it("returns an empty list for a key that is not in the table", fn() {
        // Arrange
        let result = {
          use bag <- result.try(bag_string_table("get_all_missing"))

          // Act
          get_all(bag, "missing")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("Should return no values")
      }),
      it("returns the one value of a key in a set table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("get_all_set"))
          use _ <- result.try(set(strings, "key", "value"))

          // Act
          get_all(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["value"]))
        |> or_fail_with("Should return the one value")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_get_all"))

          // Act
          get_all(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "get_all on a deleted table should return TableNotFound",
        )
      }),
      it("returns DecodeError for a loaded object that has no value", fn() {
        // Arrange
        let filename = "build/types_key_only_get_all.ets"
        write("types_key_only_get_all", "key", filename)
        let config_value =
          new("types_key_only_get_all")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(delete_table(strings))
          use _ <- result.try(load_from_file(filename))

          // Act
          get_all(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("Field", "Nothing", ["1"]))),
        )
        |> or_fail_with("Should fail to read the value of the object")
      }),
      it("returns OperationFailed for a private table of another process", fn() {
        // Arrange
        let result = {
          use private <- result.try(
            private_string_table("refused_get_all")
            |> result.replace_error("create failed"),
          )

          // Act
          run(fn() { get_all(private, "key") })
        }

        // Assert
        result
        |> should
        |> be_equal(
          Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
        )
        |> or_fail_with("Should return OperationFailed for a refused read")
      }),
    ]),
    group("take_all", [
      it("returns both values of a bag key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("take_all_bag"))

          // Act
          take_all(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["first", "second"]))
        |> or_fail_with("Should return both values of the key")
      }),
      it("removes the values of the key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("take_all_removes"))

          // Act
          use _ <- result.try(take_all(bag, "key"))
          get_all(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("Should leave no value under the key")
      }),
      it("returns an empty list for a key that is not in the table", fn() {
        // Arrange
        let result = {
          use bag <- result.try(bag_string_table("take_all_missing"))

          // Act
          take_all(bag, "missing")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([]))
        |> or_fail_with("Should return no values")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_take_all"))

          // Act
          take_all(deleted, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "take_all on a deleted table should return TableNotFound",
        )
      }),
      it("returns DecodeError for a loaded object that has no value", fn() {
        // Arrange
        let filename = "build/types_key_only_take_all.ets"
        write("types_key_only_take_all", "key", filename)
        let config_value =
          new("types_key_only_take_all")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(delete_table(strings))
          use _ <- result.try(load_from_file(filename))

          // Act
          take_all(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(DecodeError(decode.DecodeError("Field", "Nothing", ["1"]))),
        )
        |> or_fail_with("Should fail to read the value of the object")
      }),
      it(
        "returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_take_all")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { take_all(protected, "key") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
    ]),
    group("bag tables", [
      it("take keeps the values of a key with two values", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("bag_take_keeps"))

          // Act
          let _ = take(bag, "key")
          get_all(bag, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["first", "second"]))
        |> or_fail_with("take should leave both values in the table")
      }),
      it("values returns every value of a key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("bag_values"))

          // Act
          values(bag)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["first", "second"]))
        |> or_fail_with("values should return both values of the key")
      }),
      it("to_list returns a pair for every value of a key", fn() {
        // Arrange
        let result = {
          use bag <- result.try(two_values("bag_to_list"))

          // Act
          to_list(bag)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([#("key", "first"), #("key", "second")]))
        |> or_fail_with("to_list should return a pair for each value")
      }),
    ]),
    group("update_element", [
      it("returns Ok for an existing key", fn() {
        // Arrange
        let config_value =
          new("advanced_update_result")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "key", "original"))

          // Act: position 2 is the value in the {key, value} object
          update_element(strings, "key", 2, dynamic.string("new"))
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(True))
        |> or_fail_with("Should say that it changed the element")
      }),
      it("replaces the value of an existing key", fn() {
        // Arrange
        let config_value =
          new("advanced_update_value")
          |> key_string()
          |> value_string()
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "key", "original"))

          // Act
          use _ <- result.try(update_element(
            strings,
            "key",
            2,
            dynamic.string("new"),
          ))
          get(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("new")))
        |> or_fail_with("Should store the new value")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_update"))

          // Act
          update_element(deleted, "key", 2, dynamic.string("value"))
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "update_element on a deleted table should return TableNotFound",
        )
      }),
      it("returns False for a missing key", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("errors_update"))

          // Act
          update_element(strings, "nonexistent", 2, dynamic.string("value"))
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("Should say that the key is not in the table")
      }),
    ]),
    group("delete_all_objects", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_delete_all"))

          // Act
          delete_all_objects(deleted)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "delete_all_objects on a deleted table should return TableNotFound",
        )
      }),
      it("removes every object", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("ops_delete_all"))
          use _ <- result.try(set(strings, "a", "1"))
          use _ <- result.try(set(strings, "b", "2"))

          // Act
          use _ <- result.try(delete_all_objects(strings))
          size(strings)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(0))
        |> or_fail_with("Should leave an empty table")
      }),
    ]),
    group("match", [
      it("returns the bound variables of each matching object", fn() {
        // Arrange
        let config_value =
          new("advanced_match")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let pattern =
          array([
            to_dynamic(atom.create("$1")),
            to_dynamic(atom.create("$2")),
          ])
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "key1", "value1"))
          use _ <- result.try(set(strings, "key2", "value2"))

          // Act
          match(strings, pattern)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Ok([
            list([dynamic.string("key1"), dynamic.string("value1")]),
            list([dynamic.string("key2"), dynamic.string("value2")]),
          ]),
        )
        |> or_fail_with("Should return the key and value of each object")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_match"))

          // Act
          match(deleted, array([dynamic.string("$1"), dynamic.string("$2")]))
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("match on a deleted table should return TableNotFound")
      }),
    ]),
    group("match_object", [
      it("returns each matching object", fn() {
        // Arrange
        let config_value =
          new("advanced_match_object")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let pattern =
          array([
            to_dynamic(atom.create("_")),
            dynamic.string("value2"),
          ])
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "key1", "value1"))
          use _ <- result.try(set(strings, "key2", "value2"))

          // Act
          match_object(strings, pattern)
        }

        // Assert
        result
        |> should
        |> be_equal(
          Ok([array([dynamic.string("key2"), dynamic.string("value2")])]),
        )
        |> or_fail_with("Should return only the object with value2")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_match_object"))

          // Act
          match_object(
            deleted,
            array([dynamic.string("$1"), dynamic.string("$2")]),
          )
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "match_object on a deleted table should return TableNotFound",
        )
      }),
    ]),
    group("select", [
      it("returns the result expression of each matching object", fn() {
        // Arrange
        let config_value =
          new("advanced_select")
          |> key_string()
          |> value_string()
          |> config.table_type(table_type_ordered_set())
        let match_spec =
          list([
            array([
              array([
                to_dynamic(atom.create("$1")),
                to_dynamic(atom.create("$2")),
              ]),
              list([]),
              list([to_dynamic(atom.create("$2"))]),
            ]),
          ])
        let result = {
          use strings <- result.try(config.create(config_value))
          use _ <- result.try(set(strings, "key1", "value1"))
          use _ <- result.try(set(strings, "key2", "value2"))

          // Act
          select(strings, match_spec)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([dynamic.string("value1"), dynamic.string("value2")]))
        |> or_fail_with("Should return the value of each object")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_select"))

          // Act
          select(deleted, list([]))
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("select on a deleted table should return TableNotFound")
      }),
    ]),
    group("save_to_file", [
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_string_table("deleted_save"))

          // Act
          save_to_file(deleted, "/tmp/dream_ets_deleted_table.ets")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "save_to_file on a deleted table should return TableNotFound",
        )
      }),
      it("returns OperationFailed when the directory does not exist", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("errors_save_dir"))

          // Act
          save_to_file(strings, "/nonexistent_dream_ets/table.ets")
        }

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed(
            "{file_error,\"/nonexistent_dream_ets/table.ets\",enoent}",
          )),
        )
        |> or_fail_with("Should report the missing directory")
      }),
      it("returns OperationFailed for a private table of another process", fn() {
        // Arrange
        let config_value =
          new("errors_save_private")
          |> key_string()
          |> value_string()
          |> access(access_private())
        let result = {
          use private <- result.try(
            config.create(config_value)
            |> result.replace_error("create failed"),
          )

          // Act
          run(fn() { save_to_file(private, "build/errors_save_private.ets") })
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Error(OperationFailed("badtab"))))
        |> or_fail_with("Should report that the table cannot be read")
      }),
      it("returns Ok when the file is written", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("persist_save"))
          use _ <- result.try(set(strings, "key1", "value1"))

          // Act
          save_to_file(strings, "build/persist_save.ets")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Nil))
        |> or_fail_with("Should save the table")
      }),
      it("keeps the data in the table", fn() {
        // Arrange
        let result = {
          use strings <- result.try(new_string_table("persist_keep"))
          use _ <- result.try(set(strings, "important", "data"))

          // Act
          use _ <- result.try(save_to_file(strings, "build/persist_keep.ets"))
          get(strings, "important")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("data")))
        |> or_fail_with("Should keep the data after the save")
      }),
    ]),
    group("load_from_file", [
      it("returns OperationFailed when the file does not exist", fn() {
        // Arrange
        let filename = "/nonexistent_dream_ets/table.ets"

        // Act
        let result = load_from_file(filename)

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed(
            "{read_error,{file_error,\"/nonexistent_dream_ets/table.ets\",enoent}}",
          )),
        )
        |> or_fail_with("Should report the missing file")
      }),
      it("returns OperationFailed when the table name is in use", fn() {
        // Arrange
        let filename = "build/errors_load_in_use.ets"
        let result = {
          use strings <- result.try(new_string_table("errors_load_in_use"))
          use _ <- result.try(save_to_file(strings, filename))

          // Act
          load_from_file(filename)
          |> result.replace(Nil)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(OperationFailed("cannot_create_table")))
        |> or_fail_with("Should report that the table already exists")
      }),
      it("restores the saved data under the table name", fn() {
        // Arrange
        let filename = "build/persist_load.ets"
        let result = {
          use strings <- result.try(new_string_table("persist_load"))
          use _ <- result.try(set(strings, "loaded", "value"))
          use _ <- result.try(save_to_file(strings, filename))
          use _ <- result.try(delete_table(strings))

          // Act
          use _loaded <- result.try(load_from_file(filename))

          // A named table is found by its name, so the first handle reads the
          // loaded table
          get(strings, "loaded")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value")))
        |> or_fail_with("Should restore the saved value")
      }),
    ]),
    group("refused operations", [
      it(
        "set returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_set")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { set(protected, "key", "value") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "get returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_get")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { get(private, "key") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "delete returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_delete")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { delete(protected, "key") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "member returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_member")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { member(private, "key") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "delete_table returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_delete_table")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { delete_table(protected) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused delete")
        },
      ),
      it(
        "size returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_size")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { size(private) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "keys returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_keys")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { keys(private) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "values returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_values")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { values(private) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "to_list returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_to_list")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { to_list(private) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "insert_new returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_insert_new")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { insert_new(protected, "key", "value") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "take returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_take")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { take(protected, "key") })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "update_element returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_update_element")
              |> result.replace_error("create failed"),
            )
            use _ <- result.try(
              set(protected, "key", "old")
              |> result.replace_error("set failed"),
            )

            // Act
            run(fn() {
              update_element(protected, "key", 2, dynamic.string("new"))
            })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "delete_all_objects returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use protected <- result.try(
              protected_string_table("refused_delete_all")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { delete_all_objects(protected) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused write")
        },
      ),
      it(
        "match returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_match")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() {
              match(
                private,
                array([
                  to_dynamic(atom.create("$1")),
                  to_dynamic(atom.create("$2")),
                ]),
              )
            })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "match_object returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_match_object")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() {
              match_object(
                private,
                array([
                  to_dynamic(atom.create("$1")),
                  to_dynamic(atom.create("$2")),
                ]),
              )
            })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
      it(
        "select returns OperationFailed for a private table of another process",
        fn() {
          // Arrange
          let result = {
            use private <- result.try(
              private_string_table("refused_select")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { select(private, list([])) })
          }

          // Assert
          result
          |> should
          |> be_equal(
            Ok(Error(OperationFailed("ETS refused the operation: badarg"))),
          )
          |> or_fail_with("Should return OperationFailed for a refused read")
        },
      ),
    ]),
  ])
}

// Reads an Int key below 10. A larger key does not decode.
fn small_int_decoder() -> Decoder(Int) {
  use number <- then(int)
  case number < 10 {
    True -> success(number)
    False -> failure(0, "SmallInt")
  }
}

fn typed_string_table(
  name: String,
  table_type: TableType,
) -> Result(Table(String, String), EtsError) {
  new(name)
  |> key_string()
  |> value_string()
  |> config.table_type(table_type)
  |> config.create()
}
