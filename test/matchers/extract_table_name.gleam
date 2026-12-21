//// Custom matcher to extract table name from a Table.

import dream_errors.{get_message}
import dream_ets/table.{
  type EtsError, type Table, ets_error_to_error, get_table_name,
}
import dream_test/types.{
  type MatchResult, AssertionFailure, CustomMatcherFailure, MatchFailed, MatchOk,
}
import gleam/option.{Some}

/// Extract the table name from a Table for further assertions.
pub fn extract_table_name(
  result: MatchResult(Result(Table(k, v), EtsError)),
) -> MatchResult(String) {
  case result {
    MatchFailed(failure) -> MatchFailed(failure)
    MatchOk(Ok(tab)) -> MatchOk(get_table_name(tab))
    MatchOk(Error(error)) -> table_creation_failed(error)
  }
}

fn table_creation_failed(error: EtsError) -> MatchResult(String) {
  MatchFailed(AssertionFailure(
    operator: "extract_table_name",
    message: "Expected Ok result but got Error",
    payload: Some(CustomMatcherFailure(
      actual: get_message(ets_error_to_error(error)),
      description: "Table creation failed",
    )),
  ))
}
