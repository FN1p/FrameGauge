@tool
extends VBoxContainer
## Result-only view; values come from the frozen recorder. No _process or polling.
const FGTimeline = preload("res://addons/pft_benchmark/session_timeline.gd")
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
const FGStyle = preload("res://addons/pft_benchmark/ui_style.gd")

var graph := FGTimeline.new()
var heading := Label.new()
var detail := Label.new()
var _tag := Label.new()
var _hint := Label.new()
var _snapshot: Dictionary = {}

func _init() -> void:
	add_theme_constant_override("separation", 5)
	var row := HBoxContainer.new()
	add_child(row)
	var title := Label.new()
	title.text = "Frame time  /  ms"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", FGStyle.INK)
	row.add_child(title)
	_tag.add_theme_font_size_override("font_size", 12)
	_tag.add_theme_color_override("font_color", FGStyle.MUTED)
	row.add_child(_tag)
	graph.custom_minimum_size = Vector2(0, 144)
	graph.spike_mode = true
	graph.tooltip_text = "Click a point to pin it. Use Left / Right to step through retained spikes."
	add_child(graph)
	graph.point_selected.connect(_pin)
	_hint.add_theme_color_override("font_color", FGStyle.MUTED)
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_hint)
	var readout := PanelContainer.new()
	readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	readout.add_theme_stylebox_override("panel", FGStyle.panel(Color("252c34"), FGStyle.LINE, 3, 8))
	add_child(readout)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	readout.add_child(box)
	for label in [heading, detail]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(label)
	heading.add_theme_color_override("font_color", FGStyle.INK)
	heading.add_theme_font_size_override("font_size", 15)
	detail.add_theme_color_override("font_color", Color("bdc8d3"))
	detail.add_theme_font_size_override("font_size", 13)
	clear_result()

func clear_result() -> void:
	_snapshot = {}
	graph.set_timeline([], 1.0, 33.333)
	_tag.text = ""
	_hint.text = ""
	heading.text = "No recorded frames"
	detail.text = "Finish a benchmark to inspect frame timings."

func set_result(frames: PackedFloat64Array, report: Dictionary) -> void:
	clear_result()
	if frames.is_empty() and report.is_empty(): return
	_snapshot = report
	var retained: Array[Dictionary] = []
	var events: Variant = report.get("spikes", [])
	if events is Array:
		for event in events:
			if FGAnalyzer.valid_event(event):
				retained.append(event)
	if frames.is_empty() and retained.is_empty():
		detail.text = "No frame samples or retained spikes are available for this recording."
		return
	retained.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.frame) < int(b.frame))
	var threshold := FGAnalyzer.finite_number(report.get("spike_threshold_ms"), 33.333)
	graph.set_timeline(FGAnalyzer.peaks(frames), FGAnalyzer.finite_number(report.get("duration_ms"), 1.0), threshold, retained)
	var count := int(FGAnalyzer.finite_number(report.get("frame_count"), float(frames.size())))
	var spikes := int(FGAnalyzer.finite_number(report.get("spike_count")))
	var average := FGAnalyzer.finite_number(report.get("average_fps"))
	var avg := ("%.1f FPS avg   ·   " % average) if average > 0.0 else ""
	_tag.text = "%s%d frames   ·   %d %s" % [avg, count, spikes, "spike" if spikes == 1 else "spikes"]
	var legend := "Peak per bucket" if not frames.is_empty() else "No frame CSV: retained spikes only"
	_hint.text = "%s   ·   Threshold %.1f ms   ·   Dashed: 60 FPS (16.7 ms)" % [legend, threshold]
	heading.text = "Select a frame on the graph"
	detail.text = "Click to pin a sample. Left / Right steps through retained spikes." if not retained.is_empty() else "No spikes retained. Click any plotted sample to see its frame time."

static func _metric(context: Dictionary, key: String, unit: String = " ms") -> String:
	var value: Variant = context.get(key)
	if not (value is float or value is int) or not is_finite(float(value)) or float(value) < 0.0:
		return "N/A"
	return "%.2f%s" % [float(value), unit] if not unit.is_empty() else str(int(value))

func _pin(point: Dictionary) -> void:
	var frame := int(point.frame)
	var event := FGAnalyzer.event_for(_snapshot, frame)
	heading.text = "Frame #%d   ·   %.3f s   ·   %.2f ms" % [frame, float(point.elapsed_ms) / 1000.0, float(point.frame_ms)]
	var context: Variant = event.get("context", {})
	if not context is Dictionary or context.is_empty():
		detail.text = "Context not recorded for this frame."
		return
	detail.text = "Process: %s    Physics: %s    Draw calls: %s\nRender CPU: %s    Render GPU: %s" % [_metric(context, "process_ms"), _metric(context, "physics_ms"), _metric(context, "draw_calls", ""), _metric(context, "render_cpu_ms"), _metric(context, "render_gpu_ms")]
