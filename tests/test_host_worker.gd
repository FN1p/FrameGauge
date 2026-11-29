extends SceneTree
const FGWorker = preload("res://addons/pft_benchmark/host_worker.gd")
var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _slow_sample(value: int) -> Dictionary:
	OS.delay_msec(120)
	return {"value": value}

func _cleanup() -> void:
	OS.delay_msec(15)

func _check(ok: bool, label: String) -> void:
	if not ok:
		_failures += 1
		push_error(label)

func _run() -> void:
	var worker := FGWorker.new()
	_check(worker.start(_slow_sample, _cleanup) == OK, "thread start")
	worker.request([1])
	await create_timer(0.05).timeout
	worker.request([1])
	await create_timer(0.03).timeout
	var start := Time.get_ticks_usec()
	var received := worker.request([1])
	var elapsed := Time.get_ticks_usec() - start
	_check(elapsed < 50000, "poll blocked on slow sample")
	_check(received.is_empty(), "sample completed prematurely")
	worker.cancel()
	_check(worker.request([2]).is_empty(), "cancelled result must not leak")
	for i in range(30):
		await create_timer(0.03).timeout
		received = worker.request([2])
		if not received.is_empty():
			break
	_check(received.get("value", -1) == 2, "new result after cancellation")
	worker.shutdown()
	print("Background worker checks: ", _failures, " failure(s); in-flight poll ", elapsed, " us")
	quit(1 if _failures else 0)
