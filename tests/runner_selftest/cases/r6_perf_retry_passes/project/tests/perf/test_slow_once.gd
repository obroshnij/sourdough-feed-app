extends TestCase
## Runner self-test for OD-39: a timed test that is over budget on the first run only (as under heavy load
## from other processes). A marker file in the throwaway project tells the retry it already ran once.
## run.sh must retry tests/perf/ once in a fresh process, print both runs, and pass with the note.

const MARKER: String = "res://perf_first_run_done.txt"


func test_over_budget_only_on_the_first_run() -> void:
	if FileAccess.file_exists(MARKER):
		check(true, "the retry is inside the budget")
		return
	var f: FileAccess = FileAccess.open(MARKER, FileAccess.WRITE)
	f.store_string("first run done")
	f.close()
	check(false, "the first run is over budget")
