extends RefCounted
## Local, bounded report analysis. Engine counters are contextual, not causal proof.
const MAX_FRAMES := 250000
const MAX_BYTES := 30000000

static func number(value: Variant) -> String:
	return "%.2f" % float(value) if (value is float or value is int) and is_finite(float(value)) else "N/A"

# Saved files are external data; never cast arbitrary JSON values to numbers.
static func finite_number(value: Variant, fallback: float = 0.0) -> float:
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback

static func valid_event(event: Variant) -> bool:
	if not event is Dictionary:
		return false
	var frame := finite_number(event.get("frame"), -1.0)
	var elapsed := finite_number(event.get("elapsed_ms"), -1.0)
	var ms := finite_number(event.get("frame_ms"), -1.0)
	return frame >= 1 and frame <= MAX_FRAMES and frame == floorf(frame) and elapsed >= ms and ms > 0.0

static func read_summary(path: String) -> Dictionary:
	var f := FileAccess.open(path.path_join("summary.json"), FileAccess.READ)
	if f == null or f.get_length() > 4000000: return {}
	var parser := JSON.new()
	if parser.parse(f.get_as_text()) != OK or not parser.data is Dictionary: return {}
	var data: Dictionary = parser.data
	var count := finite_number(data.get("frame_count"), -1.0)
	var duration := finite_number(data.get("duration_ms"), -1.0)
	if count < 0 or count > MAX_FRAMES or count != floorf(count) or duration < 0 or (count > 0 and duration <= 0.0): return {}
	data["duration_ms"] = duration
	data["spike_threshold_ms"] = clampf(finite_number(data.get("spike_threshold_ms"), 33.333), 8.0, 1000.0)
	var valid: Array[Dictionary] = []
	var raw: Variant = data.get("spikes", [])
	if raw is Array:
		for event in raw:
			if valid.size() >= 100: break
			if valid_event(event) and float(event.frame) <= count and float(event.elapsed_ms) <= duration + 0.001:
				valid.append(event)
	data["spikes"] = valid
	data["retained_spike_count"] = valid.size()
	return data

static func load_session(path: String) -> Dictionary:
	var data := read_summary(path)
	if data.is_empty(): return {}
	var csv := FileAccess.open(path.path_join("frames.csv"), FileAccess.READ)
	var frames := PackedFloat64Array()
	if csv != null and csv.get_length() <= MAX_BYTES:
		var header := csv.get_csv_line()
		if header.size() >= 3 and header[0] == "frame" and header[1] == "elapsed_ms" and header[2] == "frame_ms":
			var elapsed := 0.0
			var valid_rows := true
			while not csv.eof_reached():
				var row := csv.get_csv_line()
				if row.size() == 1 and row[0].is_empty(): continue
				if frames.size() >= MAX_FRAMES or row.size() < 3 or not row[0].is_valid_int() or int(row[0]) != frames.size() + 1 or not row[1].is_valid_float() or not row[2].is_valid_float():
					valid_rows = false
					break
				var ms := float(row[2])
				var timestamp := float(row[1])
				elapsed += ms
				# The recorder stores both values to six decimal places. Allow only
				# cumulative rounding error, not arbitrary conflicting timestamps.
				var tolerance := 0.001 + (frames.size() + 1) * 0.0000005
				if not is_finite(ms) or ms <= 0.0 or not is_finite(timestamp) or absf(timestamp - elapsed) > tolerance:
					valid_rows = false
					break
				frames.append(ms)
			if not valid_rows or frames.size() != int(data.frame_count) or absf(elapsed - float(data.duration_ms)) > 0.001 + frames.size() * 0.0000005:
				frames.clear()
	return {"summary": data, "frames": frames}

static func peaks(frames: PackedFloat64Array, limit: int = 420) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var stride := maxi(1, ceili(float(frames.size()) / maxi(1, limit)))
	var elapsed := 0.0
	for start in range(0, frames.size(), stride):
		var best := {"frame": start + 1, "elapsed_ms": elapsed, "frame_ms": -1.0}
		for i in range(start, mini(start + stride, frames.size())):
			elapsed += frames[i]
			if frames[i] > float(best.frame_ms):
				best = {"frame": i + 1, "elapsed_ms": elapsed, "frame_ms": frames[i]}
		result.append(best)
	return result

static func event_for(report: Dictionary, frame: int) -> Dictionary:
	var events: Variant = report.get("spikes", [])
	if events is Array:
		for event in events:
			if valid_event(event) and int(event.frame) == frame: return event
	return {}

static func hints(event: Dictionary) -> String:
	var context: Variant = event.get("context", {})
	if not context is Dictionary or context.is_empty(): return "No retained context for this frame. Cause unknown."
	var ms := finite_number(event.get("frame_ms"))
	var ranked: Array[String] = []
	if ms <= 0.0: return "Cause unknown."
	for entry in [["render_gpu_ms", "GPU rendering"], ["render_cpu_ms", "CPU rendering"], ["physics_ms", "Physics"], ["process_ms", "Main process"]]:
		var value: Variant = context.get(entry[0])
		if (value is float or value is int) and is_finite(float(value)) and float(value) >= ms * 0.5:
			ranked.append(entry[1])
	if ranked.is_empty(): return "No dominant measured timing. Inspect scripts, loading, synchronization or other stalls."
	return "Investigate: " + ", ".join(ranked) + ". Timing counters may overlap or lag; not proof of cause."

static func describe(report: Dictionary, point: Dictionary) -> String:
	var frame := int(clampf(finite_number(point.get("frame")), 0, MAX_FRAMES))
	var event := event_for(report, frame)
	var lines := PackedStringArray(["Frame #%d   |   %.3f s   |   %s ms" % [frame, finite_number(point.get("elapsed_ms")) / 1000.0, number(point.get("frame_ms"))], hints(event)])
	var context: Variant = event.get("context", {})
	if context is Dictionary and not context.is_empty():
		lines.append("Render CPU: %s ms   |   Render GPU: %s ms" % [number(context.get("render_cpu_ms")), number(context.get("render_gpu_ms"))])
		lines.append("Process: %s ms   |   Physics: %s ms   |   Draw calls: %s" % [number(context.get("process_ms")), number(context.get("physics_ms")), number(context.get("draw_calls"))])
		if context.has("host_poll_age_ms"): lines.append("Host counters age: %s ms" % number(context.get("host_poll_age_ms")))
	return "\n".join(lines)

static func comparison(older: Dictionary, newer: Dictionary, chronological: bool = true) -> String:
	var lines := PackedStringArray(["Older → newer (candidate - baseline)" if chronological else "Baseline → candidate (change in %)" ])
	for item in [["average_fps", "Average FPS"], ["one_percent_low_fps", "1% low FPS"], ["p95_frame_ms", "P95 ms"], ["p99_frame_ms", "P99 ms"], ["worst_frame_ms", "Worst ms"]]:
		var a: Variant = older.get(item[0]); var b: Variant = newer.get(item[0])
		var delta := "N/A"
		if (a is float or a is int) and (b is float or b is int) and is_finite(float(a)) and is_finite(float(b)) and float(a) > 0.0:
			delta = "%+.1f%%" % ((float(b) / float(a) - 1.0) * 100.0)
		lines.append("%s: %s → %s (%s)" % [item[1], number(a), number(b), delta])
	var aenv: Variant = older.get("environment", {}); var benv: Variant = newer.get("environment", {})
	if aenv is Dictionary and benv is Dictionary:
		for key in ["godot", "renderer", "cpu", "gpu", "hud_visible_at_start", "render_timing_enabled", "viewport_px", "fps_cap", "vsync"]:
			if aenv.get(key) != benv.get(key): lines.append("Environment differs: " + key)
	var duration_a := finite_number(older.get("duration_ms"))
	var duration_b := finite_number(newer.get("duration_ms"))
	if duration_a > 0.0 and duration_b > 0.0 and absf(duration_a - duration_b) > maxf(duration_a, duration_b) * 0.05:
		lines.append("Different durations: %.1f s vs %.1f s." % [duration_a / 1000.0, duration_b / 1000.0])
	var threshold_a := finite_number(older.get("spike_threshold_ms"))
	var threshold_b := finite_number(newer.get("spike_threshold_ms"))
	if threshold_a > 0.0 and threshold_b > 0.0 and not is_equal_approx(threshold_a, threshold_b):
		lines.append("Different spike thresholds; do not compare spike counts.")
	lines.append("Compare identical workloads, resolution, settings and capture durations. Lower frame time is better.")
	return "\n".join(lines)

static func report_text(report: Dictionary) -> String:
	var lines := PackedStringArray(["FrameGauge local diagnostics", "Session: " + str(report.get("session_id", "unknown")), "Average FPS: " + number(report.get("average_fps")), "1% low FPS: " + number(report.get("one_percent_low_fps")), "P95 / P99 (ms): %s / %s" % [number(report.get("p95_frame_ms")), number(report.get("p99_frame_ms"))], "Spikes: %s (retained %s)" % [str(report.get("spike_count", 0)), str(report.get("retained_spike_count", 0))], "", "Environment: " + JSON.stringify(report.get("environment", {})), "", "Interpretation: timings may overlap or lag; root causes are hypotheses. Only retained spikes have contextual counters."])
	var events: Variant = report.get("spikes", [])
	if events is Array:
		for event in events:
			if valid_event(event):
				lines.append("\n" + describe(report, event))
				lines.append("Context: " + JSON.stringify(event.get("context", {})))
	return "\n".join(lines)

static func export_reports(path: String, report: Dictionary) -> Dictionary:
	var body := report_text(report)
	var ai := FileAccess.open(path.path_join("analysis.txt"), FileAccess.WRITE)
	if ai == null: return {"ok": false, "error": "Cannot write analysis.txt"}
	ai.store_string(body)
	var err := ai.get_error(); ai.close()
	if err != OK: return {"ok": false, "error": "Text write failed"}
	var html := FileAccess.open(path.path_join("report.html"), FileAccess.WRITE)
	if html == null: return {"ok": false, "error": "Cannot write report.html"}
	var safe := body.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
	html.store_string("<!doctype html><html lang=\"en\"><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>FrameGauge report</title><style>body{background:#24282f;color:#e3e6eb;font:16px system-ui;max-width:960px;margin:32px auto;padding:0 20px}h1{color:#81d6b4}pre{white-space:pre-wrap;overflow-wrap:anywhere;background:#303640;padding:24px;border-radius:6px;line-height:1.6}</style><h1>FrameGauge / Session report</h1><pre>" + safe + "</pre></html>")
	err = html.get_error(); html.close()
	return {"ok": err == OK, "error": "HTML write failed" if err != OK else "", "path": path}
