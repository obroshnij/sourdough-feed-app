extends TestCase
## R-7 (OD-57): with --shard=2/2 only this file runs. The control test sorts first, so it is shard 1's, and
## "RESULT: 1 passed" proves it did not run here.


func test_second_passes() -> void:
	check(true, "the second file's test")
