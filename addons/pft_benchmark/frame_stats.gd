extends RefCounted
## Fixed-capacity ring of real elapsed frame intervals in milliseconds.

var _data := PackedFloat64Array()
var _next := 0
var count := 0
var capacity := 600
var _sum := 0.0

func _init(max_frames: int = 600) -> void:
	capacity = clampi(max_frames, 1, 1200)
	_data.resize(capacity)

func clear() -> void:
	_next = 0
	count = 0
	_sum = 0.0

func push(ms: float) -> void:
	if not is_finite(ms) or ms <= 0.0:
		return
	if count == capacity:
		_sum -= _data[_next]
	else:
		count += 1
	_data[_next] = ms
	_sum += ms
	_next = (_next + 1) % capacity

func latest() -> float:
	return _data[posmod(_next - 1, capacity)] if count > 0 else 0.0

func average_fps() -> float:
	return 1000.0 * count / _sum if count > 0 and _sum > 0.0 else 0.0

func samples(limit: int = 1200) -> PackedFloat64Array:
	var n := clampi(limit, 0, count)
	if n == 0:
		return PackedFloat64Array()
	var start := posmod(_next - n, capacity)
	var end := start + n
	# Native packed-array slices avoid a GDScript loop and modulo per element.
	if end <= capacity:
		return _data.slice(start, end)
	var result := _data.slice(start, capacity)
	result.append_array(_data.slice(0, end - capacity))
	return result

func one_percent_low() -> float:
	# Require 100 frames: otherwise the worst 1% is not meaningful.
	if count < 100:
		return 0.0
	return low_from_samples(samples())

static func low_from_samples(values: PackedFloat64Array) -> float:
	var count := values.size()
	if count < 100:
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var n := maxi(1, ceili(float(count) * 0.01))
	var tail_sum := 0.0
	for i in range(count - n, count):
		tail_sum += sorted[i]
	return 1000.0 * n / tail_sum if tail_sum > 0.0 else 0.0
