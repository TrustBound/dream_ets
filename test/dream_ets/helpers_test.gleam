//// Tests for `dream_ets/helpers`: the table functions and the counter
//// functions.

import dream_ets/config.{create, new, table_type, table_type_bag}
import dream_ets/encoders.{
  int_decoder, int_encoder, string_decoder, string_encoder,
}
import dream_ets/helpers.{
  decrement, decrement_by, increment, increment_by, new_counter,
  new_string_table,
}
import dream_ets/operations.{get, set}
import dream_ets/table.{
  type EtsError, type Table, DecodeError, OperationFailed, TableAlreadyExists,
  TableNotFound, get_table_name, get_table_ref, new_table,
}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, group, it}
import fixtures/deleted_table.{deleted_counter}
import fixtures/ets_info.{table_info}
import fixtures/guarded_table.{protected_counter}
import fixtures/many_processes.{repeat, run_each}
import fixtures/other_process.{run}
import gleam/dynamic/decode
import gleam/option.{Some}
import gleam/result
import matchers/extract_table_name.{extract_table_name}

pub fn tests() -> TestSuite {
  describe("dream_ets/helpers", [
    group("new_counter", [
      it("creates a table with the given name", fn() {
        // Arrange
        let name = "counter_new_name"

        // Act
        let result = new_counter(name)

        // Assert
        result
        |> should
        |> extract_table_name()
        |> be_equal("counter_new_name")
        |> or_fail_with("Should have the given name")
      }),
      it("creates a set table", fn() {
        // Arrange
        let name = "counter_new_type"

        // Act
        let result =
          new_counter(name)
          |> result.map(table_info(_, "type"))

        // Assert
        result
        |> should
        |> be_equal(Ok("set"))
        |> or_fail_with("Should create a set table")
      }),
      it("stores Int values under String keys", fn() {
        // Arrange
        let name = "counter_new_values"

        // Act
        let result = {
          use counter <- result.try(new_counter(name))
          use _ <- result.try(set(counter, "hits", 12))
          get(counter, "hits")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(12)))
        |> or_fail_with("Should return the stored Int")
      }),
    ]),
    group("new_string_table", [
      it("creates a table with the given name", fn() {
        // Arrange
        let name = "helpers_string_name"

        // Act
        let result = new_string_table(name)

        // Assert
        result
        |> should
        |> extract_table_name()
        |> be_equal("helpers_string_name")
        |> or_fail_with("Should have the given name")
      }),
      it("stores String values under String keys", fn() {
        // Arrange
        let name = "helpers_string_values"

        // Act
        let result = {
          use strings <- result.try(new_string_table(name))
          use _ <- result.try(set(strings, "key", "value"))
          get(strings, "key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some("value")))
        |> or_fail_with("Should return the stored String")
      }),
      it("returns TableAlreadyExists when the name is in use", fn() {
        // Arrange
        let name = "helpers_string_duplicate"

        // Act
        let result = {
          use _first <- result.try(new_string_table(name))
          new_string_table(name)
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableAlreadyExists))
        |> or_fail_with("Should return TableAlreadyExists")
      }),
    ]),
    group("increment", [
      it("returns 1 for a new key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_inc_new"))

          // Act
          increment(counter, "new_key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(1))
        |> or_fail_with("Should start the count at 1")
      }),
      it("stores 1 for a new key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_inc_stored"))

          // Act
          use _ <- result.try(increment(counter, "new_key"))
          get(counter, "new_key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(1)))
        |> or_fail_with("Should store 1")
      }),
      it("adds 1 to an existing key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_inc_existing"))
          use _ <- result.try(set(counter, "key1", 5))

          // Act
          increment(counter, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(6))
        |> or_fail_with("Should increment 5 to 6")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_counter("deleted_increment"))

          // Act
          increment(deleted, "hits")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "increment on a deleted table should return TableNotFound",
        )
      }),
    ]),
    group("increment_by", [
      it("adds the amount to an existing key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_inc_by"))
          use _ <- result.try(set(counter, "score", 10))

          // Act
          increment_by(counter, "score", 5)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(15))
        |> or_fail_with("Should add 5 to 10")
      }),
      it("starts a new key at the amount", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_inc_by_new"))

          // Act
          increment_by(counter, "score", 5)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(5))
        |> or_fail_with("Should start the count at 5")
      }),
    ]),
    group("decrement", [
      it("subtracts 1 from an existing key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_dec_existing"))
          use _ <- result.try(set(counter, "key1", 10))

          // Act
          decrement(counter, "key1")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(9))
        |> or_fail_with("Should decrement 10 to 9")
      }),
      it("returns -1 for a new key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_dec_new"))

          // Act
          decrement(counter, "new_key")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(-1))
        |> or_fail_with("Should start the count at -1")
      }),
      it("returns TableNotFound for a deleted table", fn() {
        // Arrange
        let result = {
          use deleted <- result.try(deleted_counter("deleted_decrement"))

          // Act
          decrement(deleted, "hits")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with(
          "decrement on a deleted table should return TableNotFound",
        )
      }),
    ]),
    group("decrement_by", [
      it("subtracts the amount from an existing key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_dec_by"))
          use _ <- result.try(set(counter, "score", 20))

          // Act
          decrement_by(counter, "score", 7)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(13))
        |> or_fail_with("Should subtract 7 from 20")
      }),
      it("starts a new key at the negative amount", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_dec_by_new"))

          // Act
          decrement_by(counter, "score", 7)
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(-7))
        |> or_fail_with("Should start the count at -7")
      }),
      it("stores the negative amount for a new key", fn() {
        // Arrange
        let result = {
          use counter <- result.try(new_counter("counter_dec_by_new_stored"))

          // Act
          use _ <- result.try(decrement_by(counter, "score", 7))
          get(counter, "score")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(-7)))
        |> or_fail_with("Should store -7")
      }),
    ]),
    group("concurrent callers", [
      it("increment from 10 processes, 1000 times each, gives 10000", fn() {
        // Arrange
        let result = {
          use counter <- result.try(
            new_counter("counter_concurrent_increment")
            |> result.replace_error("create failed"),
          )

          // Act
          use _ <- result.try(
            run_each(10, fn(_) {
              repeat(1000, fn() { increment(counter, "hits") })
            }),
          )
          get(counter, "hits")
          |> result.replace_error("get failed")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(10_000)))
        |> or_fail_with("Should lose no increment")
      }),
      it("increment_by 3 from 10 processes, 1000 times each, gives 30000", fn() {
        // Arrange
        let result = {
          use counter <- result.try(
            new_counter("counter_concurrent_increment_by")
            |> result.replace_error("create failed"),
          )

          // Act
          use _ <- result.try(
            run_each(10, fn(_) {
              repeat(1000, fn() { increment_by(counter, "hits", 3) })
            }),
          )
          get(counter, "hits")
          |> result.replace_error("get failed")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(30_000)))
        |> or_fail_with("Should lose no increment_by")
      }),
      it("decrement from 10 processes, 1000 times each, gives -10000", fn() {
        // Arrange
        let result = {
          use counter <- result.try(
            new_counter("counter_concurrent_decrement")
            |> result.replace_error("create failed"),
          )

          // Act
          use _ <- result.try(
            run_each(10, fn(_) {
              repeat(1000, fn() { decrement(counter, "hits") })
            }),
          )
          get(counter, "hits")
          |> result.replace_error("get failed")
        }

        // Assert
        result
        |> should
        |> be_equal(Ok(Some(-10_000)))
        |> or_fail_with("Should lose no decrement")
      }),
      it(
        "decrement_by 3 from 10 processes, 1000 times each, gives -30000",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              new_counter("counter_concurrent_decrement_by")
              |> result.replace_error("create failed"),
            )

            // Act
            use _ <- result.try(
              run_each(10, fn(_) {
                repeat(1000, fn() { decrement_by(counter, "hits", 3) })
              }),
            )
            get(counter, "hits")
            |> result.replace_error("get failed")
          }

          // Assert
          result
          |> should
          |> be_equal(Ok(Some(-30_000)))
          |> or_fail_with("Should lose no decrement_by")
        },
      ),
      it(
        "5 processes that increment_by 3 and 5 that decrement give 10000",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              new_counter("counter_concurrent_mixed")
              |> result.replace_error("create failed"),
            )

            // Act
            use _ <- result.try(
              run_each(10, fn(index) {
                repeat(1000, fn() { mixed_step(counter, index) })
              }),
            )
            get(counter, "hits")
            |> result.replace_error("get failed")
          }

          // Assert
          result
          |> should
          |> be_equal(Ok(Some(10_000)))
          |> or_fail_with("Should lose no increment and no decrement")
        },
      ),
    ]),
    group("values that are not counters", [
      it(
        "increment_by returns DecodeError for a value that is not an Int",
        fn() {
          // Arrange
          let result = {
            use names <- result.try(new_string_table("counter_not_int_error"))
            use _ <- result.try(set(names, "hits", "many"))

            // Act
            increment_by(int_view(names), "hits", 5)
          }

          // Assert
          result
          |> should
          |> be_equal(
            Error(DecodeError(decode.DecodeError("Int", "String", []))),
          )
          |> or_fail_with("Should return the DecodeError of get")
        },
      ),
      it("decrement_by refuses and keeps a value that is not an Int", fn() {
        // Arrange
        let result = {
          use names <- result.try(new_string_table("counter_not_int_kept"))
          use _ <- result.try(set(names, "hits", "many"))

          // Act
          let refused = decrement_by(int_view(names), "hits", 5)
          Ok(#(refused, get(names, "hits")))
        }

        // Assert
        result
        |> should
        |> be_equal(
          Ok(#(
            Error(DecodeError(decode.DecodeError("Int", "String", []))),
            Ok(Some("many")),
          )),
        )
        |> or_fail_with("Should not change the value")
      }),
      it("increment returns OperationFailed for a bag table", fn() {
        // Arrange
        let result = {
          use counter <- result.try(
            new("counter_bag_refused")
            |> config.counter()
            |> table_type(table_type_bag())
            |> create(),
          )
          use _ <- result.try(set(counter, "hits", 1))

          // Act
          increment(counter, "hits")
        }

        // Assert
        result
        |> should
        |> be_equal(Error(OperationFailed("ETS refused the operation: badarg")))
        |> or_fail_with("Should refuse a counter in a bag table")
      }),
    ]),
    group("refused operations", [
      it(
        "increment returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              protected_counter("refused_increment")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { increment(counter, "hits") })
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
        "increment_by returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              protected_counter("refused_increment_by")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { increment_by(counter, "hits", 5) })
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
        "decrement returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              protected_counter("refused_decrement")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { decrement(counter, "hits") })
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
        "decrement_by returns OperationFailed for a protected table of another process",
        fn() {
          // Arrange
          let result = {
            use counter <- result.try(
              protected_counter("refused_decrement_by")
              |> result.replace_error("create failed"),
            )

            // Act
            run(fn() { decrement_by(counter, "hits", 5) })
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
  ])
}

// Processes with an even index add 3, and processes with an odd index
// subtract 1.
fn mixed_step(
  counter: Table(String, Int),
  index: Int,
) -> Result(Int, EtsError) {
  case index % 2 == 0 {
    True -> increment_by(counter, "hits", 3)
    False -> decrement(counter, "hits")
  }
}

// The same ETS table as `names`, with Int values, so that a counter helper
// meets a value that is not an Int.
fn int_view(names: Table(String, String)) -> Table(String, Int) {
  new_table(
    get_table_ref(names),
    get_table_name(names),
    string_encoder,
    string_decoder(),
    int_encoder,
    int_decoder(),
  )
}
