@tool
extends MarginContainer
## Read-only editor workspace. No capture, timer, network or per-frame polling.
const FGSession = preload("res://addons/pft_benchmark/session_recorder.gd")
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGInspector = preload("res://addons/pft_benchmark/spike_inspector.gd")
const REPORT_LIMIT := 100
const FGStyle = preload("res://addons/pft_benchmark/ui_style.gd")
var report_directory: String = ProjectSettings.globalize_path(FGSession.REPORT_DIR)
var selected_path := ""
var recent := ItemList.new()
var empty_state := VBoxContainer.new()
var result_view := VBoxContainer.new()
var inspector := FGInspector.new()
var notice := Label.new()
var _count := Label.new()
var _history := VBoxContainer.new()
var _empty_title := Label.new()
var _empty_help := Label.new()
var _title := Label.new()
var _metadata := Label.new()
var _metrics := GridContainer.new()
var _values: Array[Label] = []
var _threshold := Label.new()
var _slow_caption := Label.new()
var _slow := ItemList.new()
var _analysis := BoxContainer.new()
var _ranking := VBoxContainer.new()
var _zoom := 1.0
var _export_button := Button.new()
var _folder_button := Button.new()
var _compare_button := Button.new()
var _action_status := Label.new()
var _comparison := AcceptDialog.new()
var _comparison_baseline := OptionButton.new()
var _comparison_result := RichTextLabel.new()
var _current_report: Dictionary = {}

func _ready() -> void:
	name = "FrameGaugeWorkspace"
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if Engine.is_editor_hint():
		_zoom = EditorInterface.get_editor_scale()
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["top", "bottom", "left", "right"]:
		add_theme_constant_override("margin_" + side, roundi(12 * _zoom))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", roundi(9 * _zoom))
	add_child(body)
	var bar := HBoxContainer.new()
	body.add_child(bar)
	var title := Label.new()
	title.text = "Benchmark results"
	_emphasis(title, 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title)
	var actions := HFlowContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.alignment = FlowContainer.ALIGNMENT_END
	bar.add_child(actions)
	for pair in [[_compare_button, "Compare", "Compare against another saved recording."], [_export_button, "Export", "Save HTML and text reports locally. Review before sharing."], [_folder_button, "Folder", "Open the selected recording's folder."]]:
		var action: Button = pair[0]
		action.text = pair[1]
		action.tooltip_text = pair[2]
		action.disabled = true
		actions.add_child(action)
	_compare_button.pressed.connect(_open_comparison)
	_export_button.pressed.connect(export_selected)
	_folder_button.pressed.connect(_open_folder)
	var button := Button.new()
	button.text = "Refresh"
	if button.has_theme_icon("Reload", "EditorIcons"):
		button.icon = button.get_theme_icon("Reload", "EditorIcons")
	button.tooltip_text = "Read finished benchmark recordings for this project."
	button.pressed.connect(refresh)
	actions.add_child(button)
	_action_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_status.modulate.a = 0.85
	_action_status.hide()
	body.add_child(_action_status)
	_build_comparison()
	body.add_child(HSeparator.new())
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)
	_history.custom_minimum_size.x = 160 * _zoom
	split.add_child(_history)
	var library := Label.new()
	library.text = "Recordings"
	_emphasis(library, 15)
	_history.add_child(library)
	_count.modulate.a = 0.73
	_history.add_child(_count)
	recent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recent.max_text_lines = 2
	recent.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	recent.item_selected.connect(_inspect)
	_history.add_child(recent)
	var pane := MarginContainer.new()
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.add_theme_constant_override("margin_left", roundi(10 * _zoom))
	split.add_child(pane)
	split.split_offset = roundi(12 * _zoom)
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane.add_child(scroller)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.add_child(panel)
	empty_state.add_theme_constant_override("separation", roundi(7 * _zoom))
	panel.add_child(empty_state)
	_empty_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_emphasis(_empty_title, 18)
	empty_state.add_child(_empty_title)
	_empty_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty_help.modulate.a = 0.8
	empty_state.add_child(_empty_help)
	result_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_view.add_theme_constant_override("separation", roundi(8 * _zoom))
	panel.add_child(result_view)
	_emphasis(_title, 18)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_view.add_child(_title)
	_metadata.modulate.a = 0.75
	_metadata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_view.add_child(_metadata)
	_metrics.name = "SummaryMetrics"
	_metrics.columns = 4
	_metrics.add_theme_constant_override("h_separation", roundi(8 * _zoom))
	result_view.add_child(_metrics)
	for caption in ["Average FPS", "1% low FPS", "P99 frame time", "Spikes"]:
		_add_metric(caption)
	_threshold.name = "ThresholdStatus"
	_threshold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_threshold.modulate.a = 0.8
	result_view.add_child(_threshold)
	result_view.add_child(HSeparator.new())
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_view.add_child(notice)
	_analysis.add_theme_constant_override("separation", roundi(12 * _zoom))
	_analysis.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result_view.add_child(_analysis)
	inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inspector.graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_analysis.add_child(inspector)
	_ranking.add_theme_constant_override("separation", roundi(8 * _zoom))
	_analysis.add_child(_ranking)
	_emphasis(_slow_caption, 15)
	_ranking.add_child(_slow_caption)
	_slow.name = "SlowFrames"
	_slow.auto_height = true
	_slow.add_theme_font_size_override("font_size", roundi(13 * _zoom))
	_slow.add_theme_constant_override("v_separation", roundi(2 * _zoom))
	_slow.item_selected.connect(_pin_slow)
	_ranking.add_child(_slow)
	resized.connect(_fit_chart)
	_fit_chart()
	_show_empty("No recordings yet", "Run the project, finish a FrameGauge benchmark, then press Refresh. This lists recordings in the project's local data folder.")
	_count.text = "Local history"
	_count.tooltip_text = report_directory

	# Godot 4.8 shows the native EditorDock directly; older editors call
	# EditorPlugin._make_visible. A CanvasItem signal observes both paths.
	visibility_changed.connect(_refresh_when_shown)
	call_deferred("_refresh_when_shown")

func _refresh_when_shown() -> void:
	if is_inside_tree() and is_visible_in_tree():
		refresh()

func _fit_chart() -> void:
	_history.custom_minimum_size.x = clampf(size.x * 0.12, 144 * _zoom, 170 * _zoom)
	_metrics.columns = 2 if size.x < 860 * _zoom else 4
	_analysis.vertical = size.x < 930 * _zoom
	_ranking.custom_minimum_size.x = 0.0 if _analysis.vertical else 210 * _zoom
	inspector.graph.custom_minimum_size.y = (138 if _analysis.vertical else 155) * _zoom

func _emphasis(label: Label, logical_size: int) -> void:
	label.add_theme_font_size_override("font_size", roundi(logical_size * _zoom))
	if has_theme_font("bold", "EditorFonts"):
		label.add_theme_font_override("font", get_theme_font("bold", "EditorFonts"))

func refresh() -> void:
	var keep := selected_path
	recent.clear()
	var directory := DirAccess.open(report_directory)
	var skipped := 0
	var at := 0
	if directory != null:
		var names := directory.get_directories()
		names.sort()
		names.reverse()
		for folder in names:
			if recent.item_count >= REPORT_LIMIT: break
			var path := report_directory.path_join(folder)
			var report := FGAnalyzer.read_summary(path)
			if report.is_empty():
				skipped += 1
				continue
			var date := _stamp(report, folder)
			# Keep distinguishing seconds visible even when the sidebar is narrow.
			var item := date
			if date.length() >= 19 and date[10] == " ":
				item = "%s  %s" % [date.substr(11, 8), date.substr(5, 5)]
			var index := recent.add_item(item)
			recent.set_item_metadata(index, path)
			recent.set_item_tooltip(index, "%s\n%s" % [date, path])
			if path == keep: at = index
	var number := recent.item_count
	_count.text = "%d saved%s" % [number, " (latest)" if number == REPORT_LIMIT else ""]
	_count.tooltip_text = "%s\nUp to the latest %d valid sessions." % [report_directory, REPORT_LIMIT]
	if number == 0:
		_show_empty("No completed recordings" if skipped else "No recordings yet", "No readable summary was found. Finish a new benchmark and refresh." if skipped else "Run the project, finish a FrameGauge benchmark, then press Refresh. This lists recordings in the project's local data folder.")
		return
	recent.select(at)
	recent.ensure_current_is_visible()
	_inspect(at)

func _stamp(report: Dictionary, fallback: String) -> String:
	var raw: Variant = report.get("started_utc", fallback)
	return str(raw).replace("T", " ").left(32) if raw is String else fallback.left(32)

func _show_empty(title: String, help: String) -> void:
	selected_path = ""
	_current_report.clear()
	_update_actions()
	inspector.clear_result()
	empty_state.show()
	result_view.hide()
	_empty_title.text = title
	_empty_help.text = help

func _inspect(index: int) -> void:
	if index < 0 or index >= recent.item_count: return
	var path := str(recent.get_item_metadata(index))
	var loaded := FGAnalyzer.load_session(path)
	if loaded.is_empty():
		_show_empty("Recording unavailable", "The report was moved or changed. Press Refresh to update the list.")
		return
	selected_path = path
	_action_status.hide()
	_current_report = loaded.summary
	_update_actions()
	empty_state.hide()
	result_view.show()
	var report: Dictionary = loaded.summary
	var frames: PackedFloat64Array = loaded.frames
	# Optional untrusted fields are not necessarily numbers, even in a valid summary.
	report["spike_count"] = maxi(0, int(FGAnalyzer.finite_number(report.get("spike_count"))))
	_title.text = _stamp(report, path.get_file())
	_metadata.text = "UTC    /    %.2f s    /    %d frames" % [float(report.duration_ms) / 1000.0, int(report.frame_count)]
	var p99 := FGAnalyzer.number(report.get("p99_frame_ms"))
	var count := int(report.spike_count)
	var values := [FGAnalyzer.number(report.get("average_fps")), FGAnalyzer.number(report.get("one_percent_low_fps")), p99 + " ms" if report.get("p99_frame_ms") != null else p99, str(count)]
	for i in range(_values.size()):
		_values[i].text = values[i]
	_threshold.text = "%d %s at or above %s ms" % [count, "frame" if count == 1 else "frames", str(report.spike_threshold_ms)] if int(report.frame_count) > 0 else "No frames recorded"
	inspector.set_result(frames, report)
	_fill_slow(frames)
	inspector.visible = not frames.is_empty() or not inspector.graph.markers.is_empty()
	notice.visible = frames.is_empty()
	if int(report.frame_count) == 0:
		notice.text = "No frames were recorded."
	elif inspector.visible:
		notice.text = "Full frame data is missing or invalid. Only retained spikes are shown."
	else:
		notice.text = "Frame data is missing or invalid. Showing the saved summary only."

func _add_metric(caption: String) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", FGStyle.panel(Color("242b33"), Color("35414d"), 4, roundi(9 * _zoom)))
	_metrics.add_child(tile)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	tile.add_child(stack)
	var label := Label.new()
	label.text = caption
	label.modulate.a = 0.76
	stack.add_child(label)
	var value := Label.new()
	_emphasis(value, 22)
	stack.add_child(value)
	_values.append(value)

func _fill_slow(frames: PackedFloat64Array) -> void:
	var ranked: Array[Dictionary] = []
	if frames.is_empty():
		for marker in inspector.graph.markers:
			_rank_point(ranked, marker)
	else:
		var elapsed := 0.0
		for i in range(frames.size()):
			var ms := frames[i]
			elapsed += ms
			if ranked.size() < 5 or ms > float(ranked[-1].frame_ms):
				_rank_point(ranked, {"frame": i + 1, "elapsed_ms": elapsed, "frame_ms": ms})
	_slow_caption.text = "Slowest retained spikes" if frames.is_empty() else "Slowest frames"
	_ranking.visible = not ranked.is_empty()
	_slow.visible = not ranked.is_empty()
	_slow.clear()
	for point in ranked:
		var row := _slow.add_item("#%d   %.3f s   %.2f ms" % [int(point.frame), float(point.elapsed_ms) / 1000.0, float(point.frame_ms)])
		_slow.set_item_metadata(row, point)

func _rank_point(points: Array[Dictionary], point: Dictionary) -> void:
	var at := 0
	while at < points.size():
		var other := points[at]
		if float(point.frame_ms) > float(other.frame_ms) or (float(point.frame_ms) == float(other.frame_ms) and int(point.frame) < int(other.frame)):
			break
		at += 1
	points.insert(at, point)
	if points.size() > 5:
		points.pop_back()

func _pin_slow(index: int) -> void:
	if index >= 0 and index < _slow.item_count:
		inspector.graph.select_point(_slow.get_item_metadata(index))

func _update_actions() -> void:
	var selected := not selected_path.is_empty() and not _current_report.is_empty()
	_export_button.disabled = not selected
	_folder_button.disabled = not selected
	_compare_button.disabled = not selected or recent.item_count < 2
	_action_status.hide()

func _show_action_status(message: String) -> void:
	_action_status.text = message
	_action_status.show()

func export_selected() -> Dictionary:
	if selected_path.is_empty(): return {"ok": false, "error": "Select a recording first."}
	# Read again; the report may have been deleted or changed externally.
	var report := FGAnalyzer.read_summary(selected_path)
	if report.is_empty():
		_show_action_status("Recording unavailable. Refresh the list.")
		return {"ok": false, "error": "Recording unavailable"}
	var result := FGAnalyzer.export_reports(selected_path, report)
	_show_action_status("Saved report.html and analysis.txt. Open Folder to view them." if result.get("ok", false) else str(result.get("error", "Export failed")))
	return result

func _open_folder() -> void:
	if selected_path.is_empty() or not DirAccess.dir_exists_absolute(selected_path):
		_show_action_status("Recording folder unavailable. Refresh the list.")
		return
	if OS.shell_open(selected_path) != OK: _show_action_status("Cannot open the recording folder.")

func _build_comparison() -> void:
	_comparison.title = "Compare benchmark recordings"
	_comparison.min_size = Vector2i(roundi(400 * _zoom), roundi(290 * _zoom))
	add_child(_comparison)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", roundi(10 * _zoom))
	_comparison.add_child(stack)
	var caption := Label.new()
	caption.text = "Baseline recording"
	stack.add_child(caption)
	_comparison_baseline.name = "ComparisonBaseline"
	_comparison_baseline.fit_to_longest_item = false
	_comparison_baseline.item_selected.connect(_update_comparison)
	stack.add_child(_comparison_baseline)
	_comparison_result.name = "ComparisonResult"
	_comparison_result.fit_content = false
	_comparison_result.scroll_active = true
	_comparison_result.selection_enabled = true
	_comparison_result.custom_minimum_size = Vector2(365 * _zoom, 165 * _zoom)
	_comparison_result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comparison_result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(_comparison_result)

func prepare_comparison() -> bool:
	_comparison_baseline.clear()
	_comparison_result.text = "Select another recording."
	if selected_path.is_empty(): return false
	for index in range(recent.item_count):
		var path := str(recent.get_item_metadata(index))
		if path == selected_path: continue
		var data := FGAnalyzer.read_summary(path)
		if data.is_empty(): continue
		_comparison_baseline.add_item("%s | %s FPS" % [_stamp(data, path.get_file()), FGAnalyzer.number(data.get("average_fps"))])
		_comparison_baseline.set_item_metadata(_comparison_baseline.item_count - 1, path)
	if _comparison_baseline.item_count == 0: return false
	_comparison_baseline.select(0)
	_update_comparison(0)
	return true

func _open_comparison() -> void:
	if prepare_comparison():
		_comparison.popup_centered(Vector2i(roundi(480 * _zoom), roundi(365 * _zoom)))
	else:
		_show_action_status("No second readable recording. Refresh the list.")

func _update_comparison(index: int) -> void:
	if index < 0 or index >= _comparison_baseline.item_count: return
	var baseline := FGAnalyzer.read_summary(str(_comparison_baseline.get_item_metadata(index)))
	var candidate := FGAnalyzer.read_summary(selected_path)
	if baseline.is_empty() or candidate.is_empty():
		_comparison_result.text = "One of the recordings is unavailable. Refresh the list."
		return
	_comparison_result.text = "Candidate: %s\n\n%s" % [_stamp(candidate, selected_path.get_file()), FGAnalyzer.comparison(baseline, candidate, false)]
