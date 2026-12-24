extends SceneTree
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
var failures := 0
var checks := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
func _initialize() -> void:
	var recorder := FGSession.new()
	recorder.start(NAN, INF)
	check(recorder.duration == 60.0 and is_equal_approx(recorder.threshold_ms, 33.333), "nonfinite capture settings default")
	for i in range(FGSession.MAX_FRAMES + 10):
		recorder.push(2.0)
	check(recorder.frames.size() == FGSession.MAX_FRAMES and recorder.should_finish(), "hard frame cap")
	check(recorder.preview().size() <= FGSession.PREVIEW_LIMIT, "long capture preview bounded")
	check(is_equal_approx(float(recorder.summary().average_fps), 500.0), "long capture statistics")
	var folder := ProjectSettings.globalize_path("user://fg_regression_qa")
	DirAccess.make_dir_recursive_absolute(folder)
	var summary := folder.path_join("summary.json")
	var csv := folder.path_join("frames.csv")
	write(summary, "{invalid")
	check(FGAnalyzer.load_session(folder).is_empty(), "invalid JSON rejected")
	write(summary, JSON.stringify({"frame_count": [], "duration_ms": {}}))
	check(FGAnalyzer.load_session(folder).is_empty(), "invalid JSON types rejected")
	var data := {"frame_count": 2, "duration_ms": 60, "spike_threshold_ms": [], "spikes": [{"frame": [], "elapsed_ms": {}, "frame_ms": "bad"}, {"frame": 2, "elapsed_ms": 60, "frame_ms": 50}, {"frame": 3, "elapsed_ms": 70, "frame_ms": 10}]}
	write(summary, JSON.stringify(data))
	write(csv, "frame,elapsed_ms,frame_ms,spike\n1,10,10,0\n")
	var loaded := FGAnalyzer.load_session(folder)
	check(not loaded.is_empty() and loaded.frames.is_empty(), "truncated CSV rejected, summary preserved")
	check(loaded.summary.spikes.size() == 1 and loaded.summary.retained_spike_count == 1, "malformed and out-of-range spikes skipped")
	check(is_equal_approx(float(loaded.summary.spike_threshold_ms), 33.333), "bad threshold defaults")
	write(csv, "frame,elapsed_ms,frame_ms,spike\n1,10,10,0\n2,60,50,1\n")
	loaded = FGAnalyzer.load_session(folder)
	check(loaded.frames.size() == 2, "valid CSV still loads")
	write(csv, "frame,elapsed_ms,frame_ms,spike\n1,10,10,0\n2,60,10,0\n")
	check(FGAnalyzer.load_session(folder).frames.is_empty(), "same-row-count CSV with wrong elapsed duration is rejected")
	write(csv, "frame,elapsed_ms,frame_ms,spike\n1,15,10,0\n2,60,50,1\n")
	check(FGAnalyzer.load_session(folder).frames.is_empty(), "inconsistent per-row elapsed timestamp is rejected")
	write(csv, "frame,elapsed_ms,frame_ms,spike\n1,10,10,0\n2,60,50,1\n")
	check(FGAnalyzer.describe(data, {"frame": 2, "elapsed_ms": 60, "frame_ms": 50}).contains("Frame #2"), "malformed event does not break inspection")
	check(FGAnalyzer.export_reports(folder, loaded.summary).ok, "recovered report exports")
	for name in ["summary.json", "frames.csv", "report.html", "analysis.txt"]:
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Regression hardening: %d checks, %d failure(s)" % [checks, failures])
	quit(1 if failures else 0)
