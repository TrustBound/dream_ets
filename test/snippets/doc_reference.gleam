//// Demonstrate the error returned for invalid native options.

import dream_ets/config.{create_reference}
import dream_ets/table.{type EtsError}
import gleam/dynamic.{string}
import gleam/result.{replace}

pub fn validate_options() -> Result(Nil, EtsError) {
  create_reference("config_new_table_rejected", [string("not an option")])
  |> replace(Nil)
}
