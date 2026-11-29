extends SceneTree
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var recorder := FGSession.new()
	recorder.start(1.0, 30.0, {"renderer": "test"})
	for i in range(99):
		recorder.push(10.0)
	recorder.push(100.0, {"physics_ms": 12.0})
	recorder.push(-1.0)
	recorder.push(NAN)
	var report := recorder.summary()
	check(report.frame_count == 100, "invalid samples ignored")
	check(is_equal_approx(report.average_fps, 100000.0 / 1090.0), "average FPS")
	check(is_equal_approx(report.one_percent_low_fps, 10.0), "1% low")
	check(report.p99_frame_ms == 10.0 and report.worst_frame_ms == 100.0, "percentiles")
	check(report.spike_count == 1 and report.spikes[0].context.physics_ms == 12.0, "spike context")
	check(recorder.should_finish(), "duration reached")
	var result := recorder.finish("test", "user://fg_qa_reports")
	check(result.get("ok", false), "export succeeds")
	if result.get("ok", false):
		var path: String = result.path
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("summary.json")))
		check(parsed is Dictionary and parsed.frame_count == 100, "JSON reads back")
		var csv := FileAccess.get_file_as_string(path.path_join("frames.csv"))
		check(csv.split("\n", false).size() == 101, "CSV all frames")
		DirAccess.remove_absolute(path.path_join("summary.json"))
		DirAccess.remove_absolute(path.path_join("frames.csv"))
		DirAccess.remove_absolute(path)
	check(not recorder.finish().get("ok", false), "duplicate finish rejected")
	recorder.start(600.0, 30.0)
	for i in range(150):
		recorder.push(40.0 + i)
	report = recorder.summary()
	check(report.spike_count == 150 and report.retained_spike_count == 100, "bounded spike storage")
	check(report.spikes[0].frame == 51 and report.spikes[-1].frame == 150, "worst spikes retained")
	check(not recorder.wants_context(30.0), "unretained event skips context")
	check(recorder.wants_context(500.0), "larger event needs context")
	recorder.start(600.0, 30.0)
	for i in range(2500):
		recorder.push(999.0 if i == 359 else float(i % 100 + 1))
	var preview := recorder.preview()
	check(preview.size() <= FGSession.PREVIEW_LIMIT and preview.has(999.0), "bounded preview preserves peaks through merges")
	var stride := int(recorder.get("_preview_stride"))
	for i in range(preview.size()):
		var peak := 0.0
		for j in range(i * stride, mini((i + 1) * stride, recorder.frames.size())):
			peak = maxf(peak, recorder.frames[j])
		check(preview[i] == peak, "preview matches exact bucket maximum")
	recorder.start(1.0, 30.0)
	recorder.push(10.0)
	check(recorder.summary().one_percent_low_fps == null, "low not fabricated for short recording")
	print("Session recorder: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
