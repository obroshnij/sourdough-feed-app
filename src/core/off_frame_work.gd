class_name OffFrameWork
extends RefCounted
## QA-P6-57 (D-126): pure sim work that Session takes off the frame that asked for it. Each run calls `work` on a
## WorkerThreadPool thread, and `done` with the finished Run on the main thread: from poll() once the task is done,
## or from finish() at once when the answer is needed now. `work` must be a static sim call bound to inputs that
## only it reads (copies), so its answer is the one the main thread would get (the sim is pure, hard rule 1).


class Run:
	## For the [timing] line.
	var label: String = ""
	var work: Callable = Callable()
	## Called once on the main thread, with this Run.
	var done: Callable = Callable()
	var task_id: int = -1
	var result: Variant = null
	## The work's own time on its thread.
	var elapsed_us: int = 0
	## How long the main thread waited for the thread when it took the run back (0 when poll() found it done).
	var waited_us: int = 0
	## Time.get_ticks_usec() when the run started (main thread).
	var started_us: int = 0
	var finished: bool = false

	func _run() -> void:
		var t0: int = Time.get_ticks_usec()
		result = work.call()
		elapsed_us = Time.get_ticks_usec() - t0

	## Drops the callables and their bound inputs once handed back: a bound `done` can hold whatever holds this
	## run (a FeedPreview's wait hook does), and that cycle would never be freed.
	func release() -> void:
		work = Callable()
		done = Callable()


var _runs: Array[Run] = []


## Starts `work` on a worker thread. `done(run)` follows on the main thread (poll() or finish()).
func start(label: String, work: Callable, done: Callable) -> Run:
	var run := Run.new()
	run.label = label
	run.work = work
	run.done = done
	run.started_us = Time.get_ticks_usec()
	run.task_id = WorkerThreadPool.add_task(run._run, true, "Sourdough " + label)
	_runs.append(run)
	return run


## True while any run hasn't been handed back yet.
func busy() -> bool:
	return not _runs.is_empty()


## True while `run` started and wasn't handed back yet.
func is_running(run: Run) -> bool:
	return run != null and not run.finished


## Hands back every run whose task is done, oldest first. Returns how many.
func poll() -> int:
	var n: int = 0
	var i: int = 0
	while i < _runs.size():
		var run: Run = _runs[i]
		if WorkerThreadPool.is_task_completed(run.task_id):
			_hand_back(run)
			n += 1
		else:
			i += 1
	return n


## Waits for `run` (on this thread) and hands it back now. Nothing happens when it was already handed back.
func finish(run: Run) -> void:
	if run == null or run.finished:
		return
	_hand_back(run)


## Waits for every run and hands each back, oldest first.
func finish_all() -> void:
	while not _runs.is_empty():
		_hand_back(_runs[0])


## Waits for every run and drops it, with no `done` call: the owner is going away. Every WorkerThreadPool task
## must be waited for once.
func abandon() -> void:
	for run: Run in _runs:
		WorkerThreadPool.wait_for_task_completion(run.task_id)
		run.finished = true
		run.release()
	_runs.clear()


func _hand_back(run: Run) -> void:
	var t0: int = Time.get_ticks_usec()
	var was_done: bool = WorkerThreadPool.is_task_completed(run.task_id)
	WorkerThreadPool.wait_for_task_completion(run.task_id)
	run.waited_us = 0 if was_done else Time.get_ticks_usec() - t0
	_runs.erase(run)
	run.finished = true
	if run.done.is_valid():
		run.done.call(run)
	run.release()
