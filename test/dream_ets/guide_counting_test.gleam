//// Tests for the snippets of the counting guide
//// (docs/guides/counting.md). Each test runs a snippet and asserts the
//// exact value that the guide shows. The output that the guide shows is
//// compared with the files in test/outputs.

import dream_ets/encoders.{
  int_decoder, int_encoder, string_decoder, string_encoder,
}
import dream_ets/helpers.{create_counter, create_string_table}
import dream_ets/operations.{get, set}
import dream_ets/table.{DecodeError, OperationFailed, get_table_ref, new_table}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import fixtures/other_process.{run}
import fixtures/output_file.{calls, read}
import gleam/option.{Some}
import gleam/string.{inspect}
import snippets/guide_counting_counter_process.{start} as counter
import snippets/guide_counting_many_processes.{count_from_ten_processes}
import snippets/guide_counting_page_views.{count_three_views, views_of}
import snippets/guide_counting_quota.{NotEnoughCredits, refund_one, spend}

pub fn tests() -> TestSuite {
  describe("counting guide", [
    it("step 1: count_three_views returns the count of /", fn() {
      // Act
      let views = count_three_views()

      // Assert
      views
      |> should
      |> be_equal(Ok(2))
      |> or_fail_with("Expected two views of /")
    }),
    it("step 2: the readers give the output that the guide shows", fn() {
      // Arrange
      let assert Ok(views) = create_counter("guide_count_readers")
      let assert Ok(_) = helpers.increment(views, "/about")
      let assert Ok(_) = helpers.increment(views, "/")
      let assert Ok(_) = helpers.increment(views, "/")

      // Act
      let pricing = views_of(views, "/pricing")
      let report = guide_counting_page_views.report(views)

      // Assert
      calls([
        #("views_of(views, \"/pricing\")", inspect(pricing)),
        #("report(views)", inspect(report)),
      ])
      |> should
      |> be_equal(read("guide_counting_readers"))
      |> or_fail_with("Expected the output of guide_counting_readers.txt")
    }),
    it(
      "step 5: spend and refund_one give the output that the guide shows",
      fn() {
        // Arrange
        let assert Ok(spent) = create_counter("guide_count_quota")

        // Act
        let first = spend(spent, "user:1", 30)
        let refused = spend(spent, "user:1", 80)
        let refunded = refund_one(spent, "user:1")

        // Assert
        calls([
          #("spend(spent, \"user:1\", 30)", inspect(first)),
          #("spend(spent, \"user:1\", 80)", inspect(refused)),
          #("refund_one(spent, \"user:1\")", inspect(refunded)),
        ])
        |> should
        |> be_equal(read("guide_counting_quota"))
        |> or_fail_with("Expected the output of guide_counting_quota.txt")
      },
    ),
    it("step 5: a refused spend gives its credits back", fn() {
      // Arrange
      let assert Ok(spent) = create_counter("guide_count_give_back")
      let assert Ok(_) = spend(spent, "user:1", 30)
      let assert Error(_) = spend(spent, "user:1", 80)

      // Act
      let total = get(spent, "user:1")

      // Assert
      total
      |> should
      |> be_equal(Ok(Some(30)))
      |> or_fail_with("Expected 30 credits spent")
    }),
    it("step 5: a refused spend never reports fewer than 0 credits", fn() {
      // Arrange
      let assert Ok(spent) = create_counter("guide_count_left_zero")
      let assert Ok(Nil) = set(spent, "user:1", 120)

      // Act
      let left = spend(spent, "user:1", 10)

      // Assert
      left
      |> should
      |> be_equal(Error(NotEnoughCredits(left: 0)))
      |> or_fail_with("Expected NotEnoughCredits with 0 left")
    }),
    it("step 3: ten processes that increment 1000 times each give 10000", fn() {
      // Act
      let hits = count_from_ten_processes()

      // Assert
      hits
      |> should
      |> be_equal(Ok(Some(10_000)))
      |> or_fail_with("Expected every increment to count")
    }),
    it("step 4: another process reads a count", fn() {
      // Arrange
      let assert Ok(views) = start("guide_count_process_read")
      let assert Ok(_) = counter.increment(views, "/")

      // Act
      let count = run(fn() { counter.count(views, "/") })

      // Assert
      count
      |> should
      |> be_equal(Ok(Ok(1)))
      |> or_fail_with("Expected the count from another process")
    }),
    it("step 4: a direct write from another process is refused", fn() {
      // Arrange
      let assert Ok(views) = start("guide_count_process_refused")

      // Act
      let written = helpers.increment(counter.counts(views), "/")

      // Assert
      written
      |> should
      |> be_equal(Error(OperationFailed("ETS refused the operation: badarg")))
      |> or_fail_with("Expected the protected table to refuse the write")
    }),
    it("failures: increment on a value that is not an Int is refused", fn() {
      // Arrange
      let assert Ok(names) = create_string_table("guide_count_not_int")
      let assert Ok(Nil) = set(names, "/", "many")
      let counts =
        new_table(
          get_table_ref(names),
          "guide_count_not_int",
          string_encoder,
          string_decoder(),
          int_encoder,
          int_decoder(),
        )

      // Act
      let assert Error(DecodeError(_)) = helpers.increment(counts, "/")

      // Assert
      get(names, "/")
      |> should
      |> be_equal(Ok(Some("many")))
      |> or_fail_with("Expected the value to stay")
    }),
  ])
}
