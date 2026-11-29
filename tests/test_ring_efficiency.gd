extends SceneTree
const FGStats = preload("res://addons/pft_benchmark/frame_stats.gd")
var failures := 0
func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)
func _previous_samples(ring: FGStats, limit: int) -> PackedFloat64Array:
	var n := clampi(limit, 0, ring.count)
	var result := PackedFloat64Array()
	result.resize(n)
	for i in range(n):
		result[i] = ring._data[posmod(ring._next - n + i, ring.capacity)]
	return result
func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90472
	for capacity in [1, 4, 99, 100, 120, 600, 1200]:
		var ring := FGStats.new(capacity)
		for i in range(capacity * 3 + 7):
			ring.push(rng.randf_range(0.5, 100.0))
			if i % 23 == 0 or i < 5:
				for limit in [0, 1, 7, 120, 600, 1200, 2000]:
					_check(ring.samples(limit) == _previous_samples(ring, limit), "sample order")
		var data := ring.samples()
		var before := data.duplicate()
		var sorted := before.duplicate()
		sorted.sort()
		var tail := maxi(1, ceili(float(sorted.size()) * 0.01))
		var total := 0.0
		for i in range(sorted.size() - tail, sorted.size()):
			total += sorted[i]
		var expected := 1000.0 * tail / total if sorted.size() >= 100 else 0.0
		_check(is_equal_approx(FGStats.low_from_samples(data), expected), "exact low")
		_check(data == before, "low does not mutate data")
		ring.clear()
		_check(ring.samples().is_empty(), "clear")
	var ring := FGStats.new(1200)
	for i in range(1471): ring.push(float(i % 90 + 1))
	for limit in [120, 600, 1200]:
		var old_times: Array[int] = []
		var new_times: Array[int] = []
		var checksum := 0.0
		for repeat in range(5):
			var started := Time.get_ticks_usec()
			for i in range(3000): checksum += _previous_samples(ring, limit)[0]
			old_times.append(Time.get_ticks_usec() - started)
			started = Time.get_ticks_usec()
			for i in range(3000): checksum -= ring.samples(limit)[0]
			new_times.append(Time.get_ticks_usec() - started)
		old_times.sort()
		new_times.sort()
		_check(is_zero_approx(checksum), "benchmark checksum")
		print("Ring extraction %d frames, median of 5 x 3000 calls: previous %d us, optimized %d us" % [limit, old_times[2], new_times[2]])
	print("Ring efficiency: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
