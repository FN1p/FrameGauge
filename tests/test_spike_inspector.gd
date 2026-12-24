extends SceneTree
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("Spike inspector: " + message)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	const PATH := "res://addons/pft_benchmark/spike_inspector.gd"
	if not ResourceLoader.exists(PATH):
		check(false, "completed-benchmark inspector is missing")
		quit(1)
		return
	var inspector = load(PATH).new()
	root.add_child(inspector)
	inspector.size = Vector2(510, 320)
	var frames := PackedFloat64Array()
	frames.resize(840)
	frames.fill(12.0)
	frames[503] = 90.75
	frames[502] = 40.0 # retained but visually under the larger peak in the same bucket
	var report := {"duration_ms": 10186.75, "frame_count": 840, "spike_count": 2, "spike_threshold_ms": 33.333, "spikes": [
		{"frame":503,"elapsed_ms":6064.0,"frame_ms":40.0,"context":{}},
		{"frame":504,"elapsed_ms":6154.75,"frame_ms":90.75,"context":{"process_ms":5.25,"physics_ms":0,"render_gpu_ms":3.5,"draw_calls":81}},
	]}
	inspector.set_result(frames, report)
	await process_frame
	var graph = inspector.graph
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = graph._point_position(report.spikes[1])
	graph._gui_input(click)
	check(graph.cursor.get("frame") == 504, "actual pointer locks frame 504")
	check(inspector.heading.text.contains("90.75 ms") and inspector.heading.text.contains("6.155 s"), "frame duration and timestamp")
	var text: String = inspector.detail.text
	check(text.contains("5.25 ms") and text.contains("0.00 ms") and text.contains("3.50 ms") and text.contains("81"), "exact recorded context, including zero")
	check(text.contains("Render CPU: N/A"), "missing renderer counter is not zero")
	check(not text.contains("Investigate:"), "no inferred cause")
	var left := InputEventKey.new()
	left.pressed = true
	left.keycode = KEY_LEFT
	graph._gui_input(left)
	check(graph.cursor.get("frame") == 503 and inspector.detail.text.contains("not recorded"), "keyboard can inspect a retained non-bucket-maximum, truthfully missing context")
	inspector.set_result(PackedFloat64Array([12.0]), {"duration_ms":12.0,"frame_count":1,"spike_count":0,"spikes":[]})
	check(graph.cursor.is_empty() and not inspector.detail.text.contains("5.25"), "new run clears pointer and readings")
	inspector.set_result(PackedFloat64Array(), report)
	check(graph.points.is_empty() and graph.markers.size() == 2, "missing CSV retains isolated JSON markers without a fabricated trace")
	click.position = graph._point_position(report.spikes[1])
	graph._gui_input(click)
	check(graph.cursor.get("frame") == 504 and inspector.heading.text.contains("90.75 ms"), "summary-only retained spike remains inspectable")
	inspector.clear_result()
	check(graph.points.is_empty() and graph.cursor.is_empty() and not inspector.detail.text.contains("81"), "reset clears stale data")
	inspector.set_result(PackedFloat64Array(), {})
	check(graph.points.is_empty(), "empty report is safe")
	inspector.queue_free()
	await process_frame
	print("Spike inspector: %d failure(s)" % failures)
	quit(0 if failures == 0 else 1)
