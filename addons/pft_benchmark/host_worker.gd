extends RefCounted
## Single worker, one in-flight request. Only the worker touches system APIs.
## Main-thread polling never waits for the worker; shutdown joins explicitly.
var _thread := Thread.new()
var _mutex := Mutex.new()
var _wake := Semaphore.new()
var _sample: Callable
var _cleanup: Callable
var _pending: Array = []
var _busy := false
var _reset := false
var _quit := false
var _epoch := 0
var _result := {}
var _local := {}
var _local_at := -1
var _result_at := -1
var _signature: Array = []

func start(sample: Callable, cleanup: Callable) -> Error:
	_sample = sample
	_cleanup = cleanup
	return _thread.start(_loop, Thread.PRIORITY_LOW)

func request(args: Array) -> Dictionary:
	if args != _signature:
		_signature = args.duplicate()
		cancel()
	if _mutex.try_lock():
		if not _reset and not _quit:
			if _result_at >= 0:
				_local = _result.duplicate()
				_local_at = _result_at
			if not _busy and _pending.is_empty():
				_pending = args.duplicate()
				_wake.post()
		_mutex.unlock()
	# Do not present stale data indefinitely if the worker cannot answer.
	return _local.duplicate() if _local_at >= 0 and Time.get_ticks_msec() - _local_at <= 20000 else {}

func cancel() -> void:
	_local.clear()
	_local_at = -1
	# The mutex protects only mailbox transfers, never a system call.
	_mutex.lock()
	_epoch += 1
	_pending.clear()
	_result.clear()
	_result_at = -1
	if not _reset:
		_reset = true
		_wake.post()
	_mutex.unlock()

func shutdown() -> void:
	if not _thread.is_started():
		return
	_mutex.lock()
	_quit = true
	_pending.clear()
	_mutex.unlock()
	_wake.post()
	_thread.wait_to_finish()
	_local.clear()
	_sample = Callable()
	_cleanup = Callable()

func _loop() -> void:
	while true:
		_wake.wait()
		_mutex.lock()
		var quitting := _quit
		var resetting := _reset
		var args := _pending.duplicate()
		var epoch := _epoch
		_pending.clear()
		_busy = not args.is_empty()
		_mutex.unlock()
		if quitting:
			_cleanup.call()
			return
		if resetting:
			_cleanup.call()
			_mutex.lock()
			_reset = false
			_busy = false
			_mutex.unlock()
			continue
		if args.is_empty():
			continue
		var data: Dictionary = _sample.callv(args)
		var now := Time.get_ticks_msec()
		_mutex.lock()
		if epoch == _epoch and not _quit:
			_result = data
			_result_at = now
		_busy = false
		_mutex.unlock()
