extends Node
## Graphical smoke: actual recorder + deliberately delayed frame in the bundled 3D demo.
## FRAMEGAUGE_QA_SCREENSHOT is optional and is only set by the local QA launcher.
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("Spike results smoke: " + message)

func _ready() -> void:
	var m := get_node("/root/PFTBenchmark")
	for i in range(35): await get_tree().process_frame
	if not m.start_session(30.0,65.0,0.0):
		push_error("Graphical backend and available recorder required")
		get_tree().quit(1)
		return
	for i in range(30): await get_tree().process_frame
	OS.delay_msec(130)
	for i in range(35): await get_tree().process_frame
	var saved: Dictionary = m.stop_session()
	if not saved.get("ok",false):
		push_error("Recorder did not save session")
		get_tree().quit(1)
		return
	var spike: Dictionary = {}
	for point in saved.report.spikes:
		if float(point.frame_ms) >= 125.0 and absi(int(point.frame) - 30) <= 3:
			spike = point
			break
	check(not spike.is_empty(), "actual 130 ms hitch captured")
	m.open_settings()
	var tabs: TabContainer = m._settings_tabs
	for i in range(tabs.get_tab_count()):
		if tabs.get_tab_title(i) == "Benchmark": tabs.current_tab = i
	for i in range(5): await get_tree().process_frame
	var inspector = m._result_inspector
	check(inspector.is_visible_in_tree() and not m._benchmark_graph.visible, "main results graph replaces only the live preview")
	if not spike.is_empty():
		var graph = inspector.graph
		var point: Vector2 = graph.get_global_transform_with_canvas() * graph._point_position(spike)
		for down in [true,false]:
			var e := InputEventMouseButton.new()
			e.position = point
			e.global_position = point
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			get_viewport().push_input(e, true)
		await get_tree().process_frame
		check(graph.cursor.get("frame") == spike.frame, "viewport mouse click pins the actual recorded frame")
		print("SELECTED ", inspector.heading.text, " | ", inspector.detail.text.replace("\n"," | "), " SOURCE ", JSON.stringify(spike))
		check(inspector.heading.text.contains("%.2f ms" % spike.frame_ms), "visible time agrees with report")
		if spike.context.has("physics_ms"):
			check(inspector.detail.text.contains("Physics: %.2f ms" % spike.context.physics_ms), "visible physics timing agrees with report")
		if not OS.get_environment("FRAMEGAUGE_QA_SCREENSHOT").is_empty():
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			check(img != null and img.save_png(OS.get_environment("FRAMEGAUGE_QA_SCREENSHOT")) == OK, "native screenshot")
	# Reset on re-arm, including cancelled countdown.
	check(m.start_session(1.0,33.333,3.0), "re-arm")
	check(not inspector.visible and inspector.graph.cursor.is_empty(), "new recording removes stale selection")
	m.stop_session()
	print("Graphical result inspector: %d failure(s)" % failures)
	get_tree().quit(0 if failures == 0 else 1)
