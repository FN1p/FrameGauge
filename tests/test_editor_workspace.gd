extends SceneTree

var failures := PackedStringArray()

func _initialize() -> void:
	call_deferred("_test")

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		printerr("FAIL: ", message)

func _test() -> void:
	var script_path := "res://addons/pft_benchmark/editor_workspace.gd"
	if not ResourceLoader.exists(script_path):
		printerr("FAIL: no editor results workspace to review saved sessions")
		quit(1)
		return
	var screen = load(script_path).new()
	root.add_child(screen)
	var folder := OS.get_user_data_dir().path_join("workspace-test-%d" % Time.get_ticks_usec())
	screen.report_directory = folder
	screen.refresh()
	check(screen.recent.item_count == 0 and screen.empty_state.visible and not screen.result_view.visible, "empty state replaces inspector")
	check(not DirAccess.dir_exists_absolute(folder), "inspection does not create report storage")
	var recorder = preload("res://addons/pft_benchmark/session_recorder.gd")
	var first = recorder.new()
	first.start(10.0, 40.0)
	first.push(14.0)
	first.push(120.0, {"draw_calls": 33})
	var first_result: Dictionary = first.finish("test", folder)
	var first_path: String = first_result.path
	screen.refresh()
	check(screen.recent.item_count == 1 and screen.result_view.visible, "manual refresh discovers recorded session")
	check(screen.selected_path == first_path and screen.inspector.graph.points.size() == 2, "recorded frames reach the real inspector")
	var cards := screen.find_child("SummaryMetrics", true, false) as GridContainer
	var rows := screen.find_child("SlowFrames", true, false) as ItemList
	check(cards != null and cards.get_child_count() == 4, "four readable summary metrics")
	check(rows != null and rows.item_count == 2, "rank exact slow frames")
	if rows != null and rows.item_count == 2:
		check(rows.get_item_metadata(0).frame == 2 and rows.get_item_metadata(1).frame == 1, "slow frames are sorted by frame time")
		rows.item_selected.emit(0)
		check(screen.inspector.graph.cursor.get("frame") == 2 and screen.inspector.detail.text.contains("33"), "clicking exact row pins graph and updates context")
	var status := screen.find_child("ThresholdStatus", true, false) as Label
	check(status != null and status.text.contains("1") and status.text.contains("40"), "show actual count and threshold")
	screen.inspector.graph.point_selected.emit(screen.inspector.graph.points[-1])
	check(screen.inspector.heading.text.contains("#2") and screen.inspector.detail.text.contains("33"), "selected spike displays captured details")
	var partial := folder.path_join("9999-partial")
	DirAccess.make_dir_absolute(partial)
	var second = recorder.new()
	second.start(10.0, 40.0)
	second.push(75)
	var recorded: Dictionary = second.finish("test", folder)
	var second_path: String = folder.path_join("9998-newest")
	DirAccess.rename_absolute(recorded.path, second_path)
	DirAccess.remove_absolute(second_path.path_join("frames.csv"))
	screen.refresh()
	check(screen.recent.item_count == 2 and screen.selected_path == first_path, "refresh preserves selection and omits uncommitted reports")
	check(screen.has_method("export_selected") and screen.has_method("prepare_comparison"), "report actions are available from the full editor workspace")
	if screen.has_method("export_selected") and screen.has_method("prepare_comparison"):
		var exported: Dictionary = screen.export_selected()
		check(exported.get("ok", false) and FileAccess.file_exists(first_path.path_join("report.html")) and FileAccess.file_exists(first_path.path_join("analysis.txt")), "export selected report without entering gameplay")
		check(screen.prepare_comparison(), "comparison available with two recordings")
		var baseline: OptionButton = screen.find_child("ComparisonBaseline", true, false)
		var comparison: RichTextLabel = screen.find_child("ComparisonResult", true, false)
		check(baseline != null and baseline.item_count == 1 and baseline.get_item_metadata(0) == second_path, "comparison excludes the current recording")
		check(comparison != null and comparison.text.contains("Average FPS") and comparison.text.contains("14.93") and comparison.text.contains("13.33"), "comparison reflects candidate minus chosen baseline")
		DirAccess.remove_absolute(first_path.path_join("report.html"))
		DirAccess.remove_absolute(first_path.path_join("analysis.txt"))
	screen.recent.item_selected.emit(0)
	check(screen.selected_path == second_path and screen.notice.visible and screen.inspector.visible and screen.inspector.graph.points.is_empty() and not screen.inspector.graph.markers.is_empty(), "bad CSV: honest marker-only view from retained JSON events")
	if rows != null:
		check(rows.item_count == 1 and rows.get_item_metadata(0).frame == 1, "marker-only ranking resets old rows")
	var smooth = recorder.new()
	smooth.start(10.0, 20.0)
	for frame_ms in [4.1, 5.2, 6.3, 5.6, 6.9, 5.4, 5.0]:
		smooth.push(frame_ms)
	var smooth_result: Dictionary = smooth.finish("test", folder)
	recent_select_path(screen, smooth_result.path)
	if status != null:
		check(status.text.contains("0 frames") and status.text.contains("20"), "smooth runs explicitly say zero frames over the threshold")
	if rows != null:
		check(rows.item_count == 5 and rows.get_item_metadata(0).frame == 5, "zero spikes still shows exact five slowest samples")
	for filename in ["frames.csv", "summary.json"]:
		DirAccess.remove_absolute(str(smooth_result.path).path_join(filename))
	DirAccess.remove_absolute(smooth_result.path)
	screen.free()
	for pair in [[first_path, ["frames.csv", "summary.json"]], [second_path, ["summary.json"]], [partial, []]]:
		for filename in pair[1]:
			DirAccess.remove_absolute(str(pair[0]).path_join(filename))
		DirAccess.remove_absolute(pair[0])
	DirAccess.remove_absolute(folder)
	if failures.is_empty():
		print("PASS: FrameGauge editor workspace: immutable enumeration, selection, partial CSV and interactive spike inspection; data root ", OS.get_user_data_dir())
	quit(0 if failures.is_empty() else 1)

func recent_select_path(screen: Control, path: String) -> void:
	screen.refresh()
	for index in range(screen.recent.item_count):
		if screen.recent.get_item_metadata(index) == path:
			screen.recent.item_selected.emit(index)
			return
