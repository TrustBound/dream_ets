//// Tests for `dream_ets/encoders`.

import dream_ets/encoders.{
  bool_decoder, bool_encoder, float_decoder, float_encoder, int_decoder,
  int_encoder, string_decoder, string_encoder,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import gleam/dynamic.{bool, float, int, string}
import gleam/dynamic/decode.{DecodeError, run}

pub fn tests() -> TestSuite {
  describe("dream_ets/encoders", [
    group("string_encoder", [
      it("encodes a String as a dynamic String", fn() {
        // Arrange
        let text = "hello"

        // Act
        let result = string_encoder(text)

        // Assert
        result
        |> should
        |> be_equal(string("hello"))
        |> or_fail_with("Should encode the String unchanged")
      }),
    ]),
    group("string_decoder", [
      it("decodes a dynamic String", fn() {
        // Arrange
        let data = string("hello")

        // Act
        let result = run(data, string_decoder())

        // Assert
        result
        |> should
        |> be_equal(Ok("hello"))
        |> or_fail_with("Should decode the String")
      }),
      it("rejects a dynamic Int", fn() {
        // Arrange
        let data = int(1)

        // Act
        let result = run(data, string_decoder())

        // Assert
        result
        |> should
        |> be_equal(Error([DecodeError("String", "Int", [])]))
        |> or_fail_with("Should reject the Int")
      }),
    ]),
    group("int_encoder", [
      it("encodes an Int as a dynamic Int", fn() {
        // Arrange
        let number = 42

        // Act
        let result = int_encoder(number)

        // Assert
        result
        |> should
        |> be_equal(int(42))
        |> or_fail_with("Should encode the Int unchanged")
      }),
    ]),
    group("int_decoder", [
      it("decodes a dynamic Int", fn() {
        // Arrange
        let data = int(42)

        // Act
        let result = run(data, int_decoder())

        // Assert
        result
        |> should
        |> be_equal(Ok(42))
        |> or_fail_with("Should decode the Int")
      }),
      it("rejects a dynamic String", fn() {
        // Arrange
        let data = string("42")

        // Act
        let result = run(data, int_decoder())

        // Assert
        result
        |> should
        |> be_equal(Error([DecodeError("Int", "String", [])]))
        |> or_fail_with("Should reject the String")
      }),
    ]),
    group("bool_encoder", [
      it("encodes a Bool as a dynamic Bool", fn() {
        // Arrange
        let flag = True

        // Act
        let result = bool_encoder(flag)

        // Assert
        result
        |> should
        |> be_equal(bool(True))
        |> or_fail_with("Should encode the Bool unchanged")
      }),
    ]),
    group("bool_decoder", [
      it("decodes a dynamic Bool", fn() {
        // Arrange
        let data = bool(False)

        // Act
        let result = run(data, bool_decoder())

        // Assert
        result
        |> should
        |> be_equal(Ok(False))
        |> or_fail_with("Should decode the Bool")
      }),
      it("rejects a dynamic Int", fn() {
        // Arrange
        let data = int(1)

        // Act
        let result = run(data, bool_decoder())

        // Assert
        result
        |> should
        |> be_equal(Error([DecodeError("Bool", "Int", [])]))
        |> or_fail_with("Should reject the Int")
      }),
    ]),
    group("float_encoder", [
      it("encodes a Float as a dynamic Float", fn() {
        // Arrange
        let number = 3.5

        // Act
        let result = float_encoder(number)

        // Assert
        result
        |> should
        |> be_equal(float(3.5))
        |> or_fail_with("Should encode the Float unchanged")
      }),
    ]),
    group("float_decoder", [
      it("decodes a dynamic Float", fn() {
        // Arrange
        let data = float(3.5)

        // Act
        let result = run(data, float_decoder())

        // Assert
        result
        |> should
        |> be_equal(Ok(3.5))
        |> or_fail_with("Should decode the Float")
      }),
      it("rejects a dynamic Int", fn() {
        // Arrange
        let data = int(3)

        // Act
        let result = run(data, float_decoder())

        // Assert
        result
        |> should
        |> be_equal(Error([DecodeError("Float", "Int", [])]))
        |> or_fail_with("Should reject the Int")
      }),
    ]),
  ])
}
