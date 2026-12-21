//// Tests for `dream_ets/config`.
////
//// The option tests read the options back from ETS with
//// `fixtures/ets_info`, so they check what `config.create` gave to ETS.

import dream_ets/config.{
  access, access_private, access_protected, access_public, compressed, counter,
  create, key, new, set_read_concurrency, set_string_key, set_string_value,
  set_table_type, set_write_concurrency, table_type_bag,
  table_type_duplicate_bag, table_type_ordered_set, table_type_set, value,
}
import dream_ets/encoders.{bool_decoder, bool_encoder, int_decoder, int_encoder}
import dream_ets/operations.{get, get_pairs, keys, set, values}
import dream_ets/table.{
  InvalidKey, InvalidValue, OperationFailed, TableAlreadyExists,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/ets_info.{table_info}
import gleam/option.{Some}
import gleam/result
import gleam/string.{repeat}
import matchers/extract_table_name.{extract_table_name}
import snippets/doc_reference.{validate_options}

pub fn tests() -> TestSuite {
  describe("dream_ets/config", [
    group("new", [
      it("creates a table with the given name", fn() {
        // Arrange
        let config_value =
          new("config_new_name")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result = create(config_value)

        // Assert
        result
        |> should
        |> extract_table_name()
        |> be_equal("config_new_name")
        |> or_fail_with("Should have the given name")
      }),
      it("creates a named table", fn() {
        // Arrange
        let config_value =
          new("config_new_named")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "named_table"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should create a named table")
      }),
      it("uses the set table type by default", fn() {
        // Arrange
        let config_value =
          new("config_new_type")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("set"))
        |> or_fail_with("Should use the set type")
      }),
      it("uses public access by default", fn() {
        // Arrange
        let config_value =
          new("config_new_access")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "protection"))

        // Assert
        result
        |> should
        |> be_equal(Ok("public"))
        |> or_fail_with("Should use public access")
      }),
      it("uses key position 1 by default", fn() {
        // Arrange
        let config_value =
          new("config_new_keypos")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "keypos"))

        // Assert
        result
        |> should
        |> be_equal(Ok("1"))
        |> or_fail_with("Should use key position 1")
      }),
      it("turns read concurrency off by default", fn() {
        // Arrange
        let config_value =
          new("config_new_read")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "read_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("false"))
        |> or_fail_with("Should turn read concurrency off")
      }),
      it("turns write concurrency off by default", fn() {
        // Arrange
        let config_value =
          new("config_new_write")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "write_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("false"))
        |> or_fail_with("Should turn write concurrency off")
      }),
      it("turns compression off by default", fn() {
        // Arrange
        let config_value =
          new("config_new_compressed")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "compressed"))

        // Assert
        result
        |> should
        |> be_equal(Ok("false"))
        |> or_fail_with("Should turn compression off")
      }),
    ]),
    group("table_type", [
      it("creates a set table", fn() {
        // Arrange
        let config_value =
          new("config_type_set")
          |> set_string_key()
          |> set_string_value()
          |> set_table_type(table_type_set())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("set"))
        |> or_fail_with("Should create a set table")
      }),
      it("creates an ordered_set table", fn() {
        // Arrange
        let config_value =
          new("config_type_ordered_set")
          |> set_string_key()
          |> set_string_value()
          |> set_table_type(table_type_ordered_set())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("ordered_set"))
        |> or_fail_with("Should create an ordered_set table")
      }),
      it("creates a bag table", fn() {
        // Arrange
        let config_value =
          new("config_type_bag")
          |> set_string_key()
          |> set_string_value()
          |> set_table_type(table_type_bag())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("bag"))
        |> or_fail_with("Should create a bag table")
      }),
      it("creates a duplicate_bag table", fn() {
        // Arrange
        let config_value =
          new("config_type_duplicate_bag")
          |> set_string_key()
          |> set_string_value()
          |> set_table_type(table_type_duplicate_bag())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("duplicate_bag"))
        |> or_fail_with("Should create a duplicate_bag table")
      }),
    ]),
    group("access", [
      it("creates a public table", fn() {
        // Arrange
        let config_value =
          new("config_access_public")
          |> set_string_key()
          |> set_string_value()
          |> access(access_public())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "protection"))

        // Assert
        result
        |> should
        |> be_equal(Ok("public"))
        |> or_fail_with("Should create a public table")
      }),
      it("creates a protected table", fn() {
        // Arrange
        let config_value =
          new("config_access_protected")
          |> set_string_key()
          |> set_string_value()
          |> access(access_protected())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "protection"))

        // Assert
        result
        |> should
        |> be_equal(Ok("protected"))
        |> or_fail_with("Should create a protected table")
      }),
      it("creates a private table", fn() {
        // Arrange
        let config_value =
          new("config_access_private")
          |> set_string_key()
          |> set_string_value()
          |> access(access_private())

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "protection"))

        // Assert
        result
        |> should
        |> be_equal(Ok("private"))
        |> or_fail_with("Should create a private table")
      }),
    ]),
    group("read_concurrency", [
      it("turns read concurrency on when write concurrency is also on", fn() {
        // Arrange
        let config_value =
          new("concurrency_both_read")
          |> set_string_key()
          |> set_string_value()
          |> set_read_concurrency(True)
          |> set_write_concurrency(True)

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "read_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should turn read concurrency on")
      }),
      it("turns read concurrency on", fn() {
        // Arrange
        let config_value =
          new("config_read_concurrency")
          |> set_string_key()
          |> set_string_value()
          |> set_read_concurrency(True)

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "read_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should turn read concurrency on")
      }),
    ]),
    group("write_concurrency", [
      it("turns write concurrency on when read concurrency is also on", fn() {
        // Arrange
        let config_value =
          new("concurrency_both_write")
          |> set_string_key()
          |> set_string_value()
          |> set_read_concurrency(True)
          |> set_write_concurrency(True)

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "write_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should turn write concurrency on")
      }),
      it("turns write concurrency on", fn() {
        // Arrange
        let config_value =
          new("config_write_concurrency")
          |> set_string_key()
          |> set_string_value()
          |> set_write_concurrency(True)

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "write_concurrency"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should turn write concurrency on")
      }),
    ]),
    group("compressed", [
      it("turns compression on", fn() {
        // Arrange
        let config_value =
          new("config_compressed")
          |> set_string_key()
          |> set_string_value()
          |> compressed(True)

        // Act
        let result =
          create(config_value)
          |> result.map(table_info(_, "compressed"))

        // Assert
        result
        |> should
        |> be_equal(Ok("true"))
        |> or_fail_with("Should turn compression on")
      }),
    ]),
    group("key", [
      it("stores keys with the given encoder", fn() {
        // Arrange
        let config_value =
          new("config_key_custom")
          |> key(int_encoder, int_decoder())
          |> set_string_value()

        // Act
        let result = {
          use created <- result.try(create(config_value))
          use _ <- result.try(set(created, 42, "answer"))
          get(created, 42)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("answer")))
        |> or_fail_with("Should store the value under the Int key")
      }),
    ]),
    group("value", [
      it("stores values with the given encoder", fn() {
        // Arrange
        let config_value =
          new("config_value_custom")
          |> set_string_key()
          |> value(bool_encoder, bool_decoder())

        // Act
        let result = {
          use created <- result.try(create(config_value))
          use _ <- result.try(set(created, "enabled", True))
          get(created, "enabled")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(True)))
        |> or_fail_with("Should store the Bool value")
      }),
    ]),
    group("key_string", [
      it("stores String keys", fn() {
        // Arrange
        let config_value =
          new("config_key_string")
          |> set_string_key()
          |> value(int_encoder, int_decoder())

        // Act
        let result = {
          use created <- result.try(create(config_value))
          use _ <- result.try(set(created, "visits", 3))
          keys(created)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["visits"]))
        |> or_fail_with("Should return the String key")
      }),
    ]),
    group("value_string", [
      it("stores String values", fn() {
        // Arrange
        let config_value =
          new("config_value_string")
          |> key(int_encoder, int_decoder())
          |> set_string_value()

        // Act
        let result = {
          use created <- result.try(create(config_value))
          use _ <- result.try(set(created, 1, "first"))
          values(created)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(["first"]))
        |> or_fail_with("Should return the String value")
      }),
    ]),
    group("counter", [
      it("stores Int values under String keys", fn() {
        // Arrange
        let config_value =
          new("config_counter")
          |> counter()

        // Act
        let result = {
          use created <- result.try(create(config_value))
          use _ <- result.try(set(created, "hits", 7))
          get_pairs(created)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok([#("hits", 7)]))
        |> or_fail_with("Should return the String key and the Int value")
      }),
    ]),
    group("create", [
      it("returns InvalidKey when the key encoder is missing", fn() {
        // Arrange
        let config_value = new("config_create_no_key")

        // Act
        let result = create(config_value)

        // Assert
        result
        |> should
        |> be_equal(Error(InvalidKey))
        |> or_fail_with("Should return InvalidKey")
      }),
      it("returns InvalidValue when the value encoder is missing", fn() {
        // Arrange
        let config_value =
          new("config_create_no_value")
          |> set_string_key()

        // Act
        let result = create(config_value)

        // Assert
        result
        |> should
        |> be_equal(Error(InvalidValue))
        |> or_fail_with("Should return InvalidValue")
      }),
      it("returns TableAlreadyExists when the name is in use", fn() {
        // Arrange
        let config_value =
          new("config_create_duplicate")
          |> set_string_key()
          |> set_string_value()

        // Act
        let result = {
          use _first <- result.try(create(config_value))
          create(config_value)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableAlreadyExists))
        |> or_fail_with("Should return TableAlreadyExists")
      }),
      it("returns OperationFailed for a name of more than 255 characters", fn() {
        // Arrange
        let config_value =
          new(repeat("a", 256))
          |> set_string_key()
          |> set_string_value()

        // Act
        let result = create(config_value)

        // Assert
        result
        |> should
        |> be_equal(
          Error(OperationFailed("ETS rejected the table name: system_limit")),
        )
        |> or_fail_with(
          "Should return OperationFailed for a name that is too long",
        )
      }),
      it(
        "create_reference reports the rejection for an option ETS does not know",
        fn() {
          // Act
          let result = validate_options()

          // Assert
          result
          |> should
          |> be_equal(
            Error(OperationFailed("ETS rejected the table options: badarg")),
          )
          |> or_fail_with("Should return OperationFailed for a bad option")
        },
      ),
    ]),
  ])
}
