//// The reference to an ETS table, as Erlang gives it.
////
//// `operations.load_from_file` gives one, `table.new_table` takes one, and
//// `table.get_table_ref` reads the one of a table. Code can compare two
//// references to tell whether two tables are the same ETS table.

/// The reference to one ETS table. Only Dream ETS makes one. It has no
/// constructor, because Erlang creates the table and its reference.
pub type EtsTableRef
