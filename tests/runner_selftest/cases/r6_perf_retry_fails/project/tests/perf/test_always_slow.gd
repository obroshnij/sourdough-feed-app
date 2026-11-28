extends TestCase
## Runner self-test for OD-39: a timed test that is over budget on every run. run.sh retries tests/perf/
## once, and the second failure fails the gate.


func test_over_budget_every_time() -> void:
	check(false, "over budget again")
