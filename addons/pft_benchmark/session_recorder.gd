extends RefCounted
## Opt-in local frame capture. No network, no native modules, bounded memory.
const MAX_FRAMES := 250000
const MAX_EVENTS := 100
const REPORT_DIR := "user://framegauge/reports"
var active := false
var duration := 60.0
var threshold_ms := 33.333
var elapsed_ms := 0.0
var frames := PackedFloat64Array()
var events: Array[Dictionary] = []
var metadata := {}
var spike_count := 0
var _rolling_ms := 0.0
var _started_at := ""
var _session_id := ""
var _smallest_event := 0
var _preview := PackedFloat64Array()
var _preview_stride := 1
const PREVIEW_LIMIT := 360

func start(seconds: float, threshold: float, context: Dictionary = {}) -> void:
	duration = clampf(seconds, 1.0, 600.0) if is_finite(seconds) else 60.0
	threshold_ms = clampf(threshold, 8.0, 1000.0) if is_finite(threshold) else 33.333
	frames = PackedFloat64Array()
	events.clear()
	_smallest_event = 0
	_preview.clear()
	_preview_stride = 1
	elapsed_ms = 0.0
	spike_count = 0
	_rolling_ms = 0.0
	metadata = context.duplicate(true)
	_started_at = Time.get_datetime_string_from_system(true)
	_session_id = _started_at.replace(":", "-") + "-" + str(Time.get_ticks_usec()) + "-" + Crypto.new().generate_random_bytes(4).hex_encode()
	active = true

func is_spike(ms: float) -> bool:
	return ms >= threshold_ms

## Skip costly contextual sampling when the event cannot enter the retained set.
func wants_context(ms: float) -> bool:
	return is_spike(ms) and (events.size() < MAX_EVENTS or ms > float(events[_smallest_event]["frame_ms"]))

func _reindex_smallest() -> void:
	_smallest_event = 0
	for i in range(1, events.size()):
		if float(events[i]["frame_ms"]) < float(events[_smallest_event]["frame_ms"]):
			_smallest_event = i

## Incremental peak buckets; merge in pairs when the bounded preview fills.
func _push_preview(ms: float) -> void:
	@warning_ignore("integer_division")
	var index := (frames.size() - 1) / _preview_stride
	if index >= PREVIEW_LIMIT:
		var merged := PackedFloat64Array()
		for i in range(0, _preview.size(), 2):
			merged.append(maxf(_preview[i], _preview[i + 1]) if i + 1 < _preview.size() else _preview[i])
		_preview = merged
		_preview_stride *= 2
		@warning_ignore("integer_division")
		index = (frames.size() - 1) / _preview_stride
	if index == _preview.size():
		_preview.append(ms)
	else:
		_preview[index] = maxf(_preview[index], ms)

func preview() -> PackedFloat64Array:
	return _preview.duplicate()

func push(ms: float, context: Dictionary = {}) -> void:
	if not active or frames.size() >= MAX_FRAMES or not is_finite(ms) or ms <= 0.0:
		return
	frames.append(ms)
	_push_preview(ms)
	elapsed_ms += ms
	if is_spike(ms):
		spike_count += 1
		if wants_context(ms):
			var event := {"frame": frames.size(), "elapsed_ms": elapsed_ms, "frame_ms": ms, "prior_ema_ms": _rolling_ms if _rolling_ms > 0.0 else null, "context": context.duplicate(true)}
			if events.size() < MAX_EVENTS:
				events.append(event)
			else:
				events[_smallest_event] = event
			_reindex_smallest()
	_rolling_ms = ms if _rolling_ms == 0.0 else lerpf(_rolling_ms, ms, 0.05)

func should_finish() -> bool:
	return elapsed_ms >= duration * 1000.0 or frames.size() >= MAX_FRAMES

func summary(reason: String = "manual") -> Dictionary:
	var sorted := frames.duplicate()
	sorted.sort()
	var n := sorted.size()
	var low: Variant = null
	if n >= 100:
		var tail := maxi(1, ceili(float(n) * 0.01))
		var total := 0.0
		for i in range(n - tail, n):
			total += sorted[i]
		low = 1000.0 * tail / total
	var chronological := events.duplicate(true)
	chronological.sort_custom(func(a: Dictionary, b: Dictionary): return int(a["frame"]) < int(b["frame"]))
	return {"schema_version": 1, "framegauge_version": "1.0.0-rc.2", "session_id": _session_id, "started_utc": _started_at, "end_reason": reason, "environment": metadata, "duration_ms": elapsed_ms, "frame_count": n, "average_fps": 1000.0 * n / elapsed_ms if elapsed_ms > 0.0 else null, "one_percent_low_fps": low, "p50_frame_ms": _percentile(sorted, 0.50), "p95_frame_ms": _percentile(sorted, 0.95), "p99_frame_ms": _percentile(sorted, 0.99), "worst_frame_ms": sorted[n - 1] if n > 0 else null, "spike_threshold_ms": threshold_ms, "spike_count": spike_count, "retained_spike_count": chronological.size(), "spikes": chronological, "interpretation": "Frame intervals are wall-clock process callback intervals. Context counters can be delayed or averaged by Godot. They are clues, not proof of root cause. Only the largest 100 spikes are retained. No player identifiers or network transmission."}

static func _percentile(sorted: PackedFloat64Array, p: float) -> Variant:
	if sorted.is_empty():
		return null
	return sorted[clampi(ceili(p * sorted.size()) - 1, 0, sorted.size() - 1)]

func finish(reason: String = "manual", directory: String = REPORT_DIR) -> Dictionary:
	if not active:
		return {"ok": false, "error": "No active recording"}
	active = false
	var report := summary(reason)
	var folder := ProjectSettings.globalize_path(directory).path_join(_session_id)
	var error := DirAccess.make_dir_recursive_absolute(folder)
	if error != OK:
		return {"ok": false, "error": "Cannot create report folder: %d" % error}
	var csv := FileAccess.open(folder.path_join("frames.csv"), FileAccess.WRITE)
	if csv == null:
		return {"ok": false, "error": "Cannot write frames.csv"}
	csv.store_csv_line(PackedStringArray(["frame", "elapsed_ms", "frame_ms", "spike"]))
	var total := 0.0
	for i in range(frames.size()):
		var ms := frames[i]
		total += ms
		csv.store_csv_line(PackedStringArray([str(i + 1), "%.6f" % total, "%.6f" % ms, "1" if is_spike(ms) else "0"]))
	error = csv.get_error()
	csv.close()
	if error != OK:
		return {"ok": false, "error": "CSV write failed: %d" % error}
	var json := FileAccess.open(folder.path_join("summary.json.tmp"), FileAccess.WRITE)
	if json == null:
		return {"ok": false, "error": "Cannot write summary.json"}
	json.store_string(JSON.stringify(report, "\t"))
	error = json.get_error()
	json.close()
	if error != OK:
		return {"ok": false, "error": "JSON write failed: %d" % error}
	error = DirAccess.rename_absolute(folder.path_join("summary.json.tmp"), folder.path_join("summary.json"))
	if error != OK:
		return {"ok": false, "error": "Cannot commit report summary: %d" % error}
	return {"ok": true, "path": folder, "report": report}
