//// Tests for the snippets of the saving guide
//// (docs/guides/saving-to-disk.md). Each test runs a snippet and asserts
//// the exact value that the guide shows.

import dream_ets/config.{
  access_protected, create, new, set_string_key, set_string_value,
}
import dream_ets/helpers.{create_counter, create_string_table, increment}
import dream_ets/operations.{get, save_to_file, set}
import dream_ets/table.{DecodeError, OperationFailed, TableNotFound}
import dream_test/matchers.{be_equal, or_fail_with, should}
import dream_test/suite.{type TestSuite}
import dream_test/unit.{describe, it}
import fixtures/ets_info.{table_info}
import fixtures/other_process.{run}
import gleam/option.{Some}
import snippets/guide_saving_load.{load_settings}
import snippets/guide_saving_restart.{
  save_to_missing_directory, survive_a_restart,
}
import snippets/guide_saving_save.{save_settings}

pub fn tests() -> TestSuite {
  describe("saving guide", [
    it("step 1: save_settings writes the file", fn() {
      // Act
      let saved =
        save_settings("guide_saving_step_1", "build/guide_saving_step_1.ets")

      // Assert
      saved
      |> should
      |> be_equal(Ok(Nil))
      |> or_fail_with("Expected the file to be written")
    }),
    it("step 1: a loaded table keeps the settings it was saved with", fn() {
      // Arrange
      let name = "guide_saving_keeps_access"
      let path = "build/guide_saving_keeps_access.ets"
      let assert Ok(Ok(Nil)) =
        run(fn() {
          let assert Ok(settings) =
            new(name)
            |> config.access(access_protected())
            |> set_string_key()
            |> set_string_value()
            |> create()
          save_to_file(settings, path)
        })
      let assert Ok(settings) = load_settings(name, path)

      // Act
      let access = table_info(settings, "protection")

      // Assert
      access
      |> should
      |> be_equal("protected")
      |> or_fail_with("Expected the saved access mode")
    }),
    it("step 1: a second save replaces the file", fn() {
      // Arrange
      let name = "guide_saving_replace"
      let path = "build/guide_saving_replace.ets"
      let assert Ok(Ok(Nil)) =
        run(fn() {
          let assert Ok(settings) = create_string_table(name)
          let assert Ok(Nil) = set(settings, "theme", "dark")
          let assert Ok(Nil) = save_to_file(settings, path)
          let assert Ok(Nil) = set(settings, "theme", "light")
          save_to_file(settings, path)
        })
      let assert Ok(settings) = load_settings(name, path)

      // Act
      let theme = get(settings, "theme")

      // Assert
      theme
      |> should
      |> be_equal(Ok(Some("light")))
      |> or_fail_with("Expected the value of the second save")
    }),
    it("step 2: the name argument only labels the loaded table", fn() {
      // Arrange
      let path = "build/guide_saving_label.ets"
      let assert Ok(Ok(Nil)) =
        run(fn() { save_settings("guide_saving_label", path) })
      let assert Ok(settings) = load_settings("another_label", path)

      // Act
      let theme = get(settings, "theme")

      // Assert
      theme
      |> should
      |> be_equal(Ok(Some("dark")))
      |> or_fail_with("Expected the table of the file name to answer")
    }),
    it("step 2: load_settings reads a saved value", fn() {
      // Arrange
      let path = "build/guide_saving_step_2.ets"
      // The table of the other process goes away when that process stops
      let assert Ok(Ok(Nil)) =
        run(fn() { save_settings("guide_saving_step_2", path) })
      let assert Ok(settings) = load_settings("guide_saving_step_2", path)

      // Act
      let theme = get(settings, "theme")

      // Assert
      theme
      |> should
      |> be_equal(Ok(Some("dark")))
      |> or_fail_with("Expected the saved theme")
    }),
    it("step 2: load_settings refuses a table that exists", fn() {
      // Arrange
      let name = "guide_saving_exists"
      let path = "build/guide_saving_exists.ets"
      let assert Ok(Nil) = save_settings(name, path)

      // Act
      let loaded = load_settings(name, path)

      // Assert
      loaded
      |> should
      |> be_equal(Error(OperationFailed("cannot_create_table")))
      |> or_fail_with("Expected cannot_create_table")
    }),
    it("step 2: load_settings reports a missing file", fn() {
      // Act
      let loaded =
        load_settings("guide_saving_missing", "build/no_such_settings.ets")

      // Assert
      loaded
      |> should
      |> be_equal(
        Error(OperationFailed(
          "{read_error,{file_error,\"build/no_such_settings.ets\",enoent}}",
        )),
      )
      |> or_fail_with("Expected the enoent error")
    }),
    it("step 3: a value survives a restart", fn() {
      // Act
      let theme = survive_a_restart("build/guide_saving_restart.ets")

      // Assert
      theme
      |> should
      |> be_equal(Ok(Some("dark")))
      |> or_fail_with("Expected the theme after the restart")
    }),
    it("failures: save_to_file reports a missing directory", fn() {
      // Act
      let saved = save_to_missing_directory()

      // Assert
      saved
      |> should
      |> be_equal(
        Error(OperationFailed(
          "{file_error,\"/no/such/directory/settings.ets\",enoent}",
        )),
      )
      |> or_fail_with("Expected the enoent error")
    }),
    it(
      "failures: a loaded table goes away with the process that loaded it",
      fn() {
        // Arrange
        let name = "guide_saving_loader_owner"
        let path = "build/guide_saving_loader_owner.ets"
        let assert Ok(Ok(Nil)) = run(fn() { save_settings(name, path) })
        let assert Ok(Ok(settings)) = run(fn() { load_settings(name, path) })

        // Act
        let theme = get(settings, "theme")

        // Assert
        theme
        |> should
        |> be_equal(Error(TableNotFound))
        |> or_fail_with("Expected TableNotFound")
      },
    ),
    it("failures: the types come from your code, not the file", fn() {
      // Arrange
      let name = "guide_saving_wrong_types"
      let path = "build/guide_saving_wrong_types.ets"
      let assert Ok(Ok(Nil)) =
        run(fn() {
          let assert Ok(counts) = create_counter(name)
          let assert Ok(_) = increment(counts, "theme")
          save_to_file(counts, path)
        })
      let assert Ok(settings) = load_settings(name, path)

      // Act
      let assert Error(DecodeError(error)) = get(settings, "theme")

      // Assert
      #(error.expected, error.found)
      |> should
      |> be_equal(#("String", "Int"))
      |> or_fail_with("Expected a String decoder to find an Int")
    }),
  ])
}
