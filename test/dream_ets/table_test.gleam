//// Tests for `dream_ets/table`.

import dream_errors.{Conflict, Failed, Invalid, NotFound}
import dream_ets/encoders.{string_decoder, string_encoder}
import dream_ets/helpers.{create_counter, create_string_table}
import dream_ets/operations.{get, set}
import dream_ets/table.{
  InvalidKey, InvalidValue, OperationFailed, TableAlreadyExists, TableNotFound,
  encode_key, encode_value, ets_error_to_error, get_table_name, get_table_ref,
  new_table, parse_key, parse_value,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import gleam/dynamic.{int, string}
import gleam/dynamic/decode
import gleam/option.{Some}
import gleam/result

pub fn tests() -> TestSuite {
  describe("dream_ets/table", [
    group("reaching the table of ETS", [
      it("gives a reference that reaches the objects of the table", fn() {
        // Act
        let result = {
          use strings <- result.try(create_string_table("table_ref"))
          use _ <- result.try(set(strings, "key1", "value1"))

          let copy =
            new_table(
              get_table_ref(strings),
              "table_ref",
              string_encoder,
              string_decoder(),
              string_encoder,
              string_decoder(),
            )
          get(copy, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value1")))
        |> or_fail_with("Should read the object through the reference")
      }),
    ]),
    group("reading the name of a table", [
      it("returns the name of the table", fn() {
        // Arrange
        let created = create_string_table("table_name")

        // Act
        let result = created |> result.map(get_table_name)

        // Assert
        result
        |> should
        |> be_equal(Ok("table_name"))
        |> or_fail_with("Should return the name given at creation")
      }),
    ]),
    group("encode_key", [
      it("encodes a key with the key encoder of the table", fn() {
        // Arrange
        let created = create_string_table("table_encode_key")

        // Act
        let result = created |> result.map(encode_key(_, "key1"))

        // Assert
        result
        |> should
        |> be_equal(Ok(string("key1")))
        |> or_fail_with("Should encode the key as a dynamic String")
      }),
    ]),
    group("decode_key", [
      it("decodes a key with the key decoder of the table", fn() {
        // Arrange
        let created = create_string_table("table_decode_key")

        // Act
        let result =
          created
          |> result.map(parse_key(_, string("key1")))

        // Assert
        result
        |> should
        |> be_equal(Ok(Ok("key1")))
        |> or_fail_with("Should decode the key")
      }),
      it("returns the first decode error for a key of another type", fn() {
        // Arrange
        let created = create_string_table("table_decode_key_error")

        // Act
        let result =
          created
          |> result.map(parse_key(_, int(1)))

        // Assert
        result
        |> should
        |> be_equal(Ok(Error(decode.DecodeError("String", "Int", []))))
        |> or_fail_with("Should return the decode error of the key")
      }),
    ]),
    group("encode_value", [
      it("encodes a value with the value encoder of the table", fn() {
        // Arrange
        let created = create_counter("table_encode_value")

        // Act
        let result = created |> result.map(encode_value(_, 42))

        // Assert
        result
        |> should
        |> be_equal(Ok(int(42)))
        |> or_fail_with("Should encode the value as a dynamic Int")
      }),
    ]),
    group("decode_value", [
      it("decodes a value with the value decoder of the table", fn() {
        // Arrange
        let created = create_counter("table_decode_value")

        // Act
        let result =
          created
          |> result.map(parse_value(_, int(42)))

        // Assert
        result
        |> should
        |> be_equal(Ok(Ok(42)))
        |> or_fail_with("Should decode the value")
      }),
      it("returns the first decode error for a value of another type", fn() {
        // Arrange
        let created = create_counter("table_decode_value_error")

        // Act
        let result =
          created
          |> result.map(parse_value(_, string("x")))

        // Assert
        result
        |> should
        |> be_equal(Ok(Error(decode.DecodeError("Int", "String", []))))
        |> or_fail_with("Should return the decode error of the value")
      }),
    ]),
    group("new_table", [
      it("builds a table with the given name", fn() {
        // Arrange
        let created = create_string_table("table_new_table")

        // Act
        let result =
          created
          |> result.map(fn(strings) {
            new_table(
              get_table_ref(strings),
              "other_name",
              string_encoder,
              string_decoder(),
              string_encoder,
              string_decoder(),
            )
            |> get_table_name
          })

        // Assert
        result
        |> should
        |> be_equal(Ok("other_name"))
        |> or_fail_with("Should keep the given name")
      }),
    ]),
    group("sharing an error with the other Dream packages", [
      it(
        "treats a missing table as missing and keeps the error as the cause",
        fn() {
          // Arrange
          let error = TableNotFound

          // Act
          let result = ets_error_to_error(error)

          // Assert
          result
          |> should
          |> be_equal(NotFound(
            "the ETS table does not exist, or it was deleted",
            TableNotFound,
          ))
          |> or_fail_with(
            "Expected a missing thing with the missing table as its cause",
          )
        },
      ),
      it("treats a table name in use as a conflict", fn() {
        // Arrange
        let error = TableAlreadyExists

        // Act
        let result = ets_error_to_error(error)

        // Assert
        result
        |> should
        |> be_equal(Conflict(
          "an ETS table with this name exists",
          TableAlreadyExists,
        ))
        |> or_fail_with("Expected a name in use to be a conflict")
      }),
      it("treats a setting with no key encoder as invalid input", fn() {
        // Arrange
        let error = InvalidKey

        // Act
        let result = ets_error_to_error(error)

        // Assert
        result
        |> should
        |> be_equal(Invalid(
          "the table configuration has no key encoder",
          InvalidKey,
        ))
        |> or_fail_with("Expected no key encoder to be invalid input")
      }),
      it("treats a setting with no value encoder as invalid input", fn() {
        // Arrange
        let error = InvalidValue

        // Act
        let result = ets_error_to_error(error)

        // Assert
        result
        |> should
        |> be_equal(Invalid(
          "the table configuration has no value encoder",
          InvalidValue,
        ))
        |> or_fail_with("Expected no value encoder to be invalid input")
      }),
      it("treats an object that does not decode as a failure", fn() {
        // Arrange
        let error = table.DecodeError(decode.DecodeError("Int", "String", []))

        // Act
        let result = ets_error_to_error(error)

        // Assert
        result
        |> should
        |> be_equal(Failed(
          "a key or value in the ETS table does not decode with the decoder of the table",
          table.DecodeError(decode.DecodeError("Int", "String", [])),
        ))
        |> or_fail_with(
          "Expected an object that does not decode to be a failure",
        )
      }),
      it("treats a failed operation as a failure and keeps the reason", fn() {
        // Arrange
        let error = OperationFailed("ETS refused the operation: badarg")

        // Act
        let result = ets_error_to_error(error)

        // Assert
        result
        |> should
        |> be_equal(Failed(
          "the ETS operation failed: ETS refused the operation: badarg",
          OperationFailed("ETS refused the operation: badarg"),
        ))
        |> or_fail_with(
          "Expected a failed operation to be a failure with its reason",
        )
      }),
    ]),
  ])
}
