extends SceneTree
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	var peaks := FGAnalyzer.peaks(PackedFloat64Array([10.0, 50.0, 5.0, 20.0]), 2)
	check(peaks.size() == 2 and peaks[0].frame == 2 and peaks[0].elapsed_ms == 60.0 and peaks[1].frame == 4 and peaks[1].elapsed_ms == 85.0, "peak time and frame mapping")
	var recorder := FGSession.new()
	recorder.start(1, 30, {"gpu": "<script>alert(1)</script>"})
	recorder.push(10)
	recorder.push(60, {"render_gpu_ms": 40.0, "physics_ms": 1.0})
	var saved := recorder.finish("test", "user://fg_analyzer_qa")
	check(saved.get("ok", false), "session saved")
	if saved.get("ok", false):
		var path: String = saved.path
		var loaded := FGAnalyzer.load_session(path)
		check(loaded.frames.size() == 2, "CSV read")
		check(FGAnalyzer.describe(loaded.summary, {"frame": 2, "frame_ms": 60.0, "elapsed_ms": 70.0}).contains("Investigate: GPU rendering"), "GPU clue")
		check(FGAnalyzer.hints({}).contains("unknown"), "no fabricated cause")
		check(FGAnalyzer.comparison({"average_fps": 50}, {"average_fps": 60}).contains("+20.0%"), "comparison")
		var mismatch := FGAnalyzer.comparison({"duration_ms": 1000, "spike_threshold_ms": 30, "environment": {"viewport_px": "(1920, 1080)"}}, {"duration_ms": 60000, "spike_threshold_ms": 50, "environment": {"viewport_px": "(1280, 720)"}}, false)
		check(mismatch.contains("Different durations") and mismatch.contains("Different spike thresholds") and mismatch.contains("viewport_px"), "comparison warns about incompatible measurement conditions")
		check(FGAnalyzer.export_reports(path, loaded.summary).ok, "HTML and text export")
		var html := FileAccess.get_file_as_string(path.path_join("report.html"))
		check(html.contains("&lt;script&gt;") and not html.contains("<script>"), "HTML escaped")
		check(FileAccess.get_file_as_string(path.path_join("analysis.txt")).contains("GPU rendering"), "AI report")
		for name in ["summary.json", "frames.csv", "report.html", "analysis.txt"]: DirAccess.remove_absolute(path.path_join(name))
		DirAccess.remove_absolute(path)
	print("Analyzer: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
