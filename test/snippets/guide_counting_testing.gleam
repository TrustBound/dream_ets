//// Guide: Counting events, testing
////
//// Tests the counter process from step 4 and the quota from step 5 with
//// many processes at once.

import dream_ets/helpers.{create_counter}
import dream_ets/operations.{get}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import gleam/erlang/process.{new_subject, receive_forever, send, spawn}
import gleam/list.{each, fold, repeat, try_each, try_map}
import gleam/option.{Some}
import gleam/result.{is_ok}
import snippets/guide_counting_counter_process.{increment, start} as counter
import snippets/guide_counting_quota.{spend}

pub fn tests() -> TestSuite {
  describe("counting from many processes", [
    it("counts every increment from ten processes", fn() {
      // Arrange
      let assert Ok(views) = start("counter_test_ten_processes")
      let finished = new_subject()
      let workers = repeat(Nil, 10)

      // Act
      each(workers, fn(_) {
        spawn(fn() {
          let added =
            try_each(repeat(Nil, 100), fn(_) { increment(views, "/") })
          send(finished, added)
        })
      })
      let assert Ok(_) = try_map(workers, fn(_) { receive_forever(finished) })

      // Assert
      counter.count(views, "/")
      |> should
      |> be_equal(Ok(1000))
      |> or_fail_with("Expected 10 times 100 increments")
    }),
    it("never spends more than the quota from ten processes", fn() {
      // Arrange
      let assert Ok(spent) = create_counter("quota_test_ten_processes")
      let finished = new_subject()
      let workers = repeat(Nil, 10)

      // Act: 10 processes try to spend 1 credit 20 times each
      each(workers, fn(_) {
        spawn(fn() {
          let accepted =
            list.count(repeat(Nil, 20), fn(_) {
              is_ok(spend(spent, "user:1", 1))
            })
          send(finished, accepted)
        })
      })
      let accepted =
        fold(workers, 0, fn(total, _) { total + receive_forever(finished) })

      // Assert
      #(accepted, get(spent, "user:1"))
      |> should
      |> be_equal(#(100, Ok(Some(100))))
      |> or_fail_with("Expected exactly 100 credits spent")
    }),
  ])
}
