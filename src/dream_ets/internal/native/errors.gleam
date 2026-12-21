//// Map the two failures common to operations on an existing ETS table.
//// Keys with several values and iteration sentinels are handled by the caller.

import dream_ets/internal/native/bindings.{type EtsFfiError, InvalidOperation}
import dream_ets/table.{type EtsError, OperationFailed, TableNotFound}

pub fn ffi_error_to_ets_error(error: EtsFfiError) -> EtsError {
  case error {
    InvalidOperation(message) -> OperationFailed(message)
    _ -> TableNotFound
  }
}
