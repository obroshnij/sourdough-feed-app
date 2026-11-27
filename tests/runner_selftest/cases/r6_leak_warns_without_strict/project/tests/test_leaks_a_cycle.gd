extends TestCase
## Runner self-test for the leak guard (D-063, OD-34): the same reference cycle that leaked in Phase 3. The
## test holds an emitter whose signal holds a lambda that writes the test's own member, so neither is freed and
## Godot reports "ObjectDB instances were leaked at exit" after RESULT.


class Emitter:
	extends RefCounted
	signal pinged()


var emitter: Emitter = null
var hits: int = 0


func test_a_cycle_that_leaks_at_exit() -> void:
	emitter = Emitter.new()
	emitter.pinged.connect(func() -> void: hits += 1)
	emitter.pinged.emit()
	check_eq(hits, 1, "the lambda ran")
