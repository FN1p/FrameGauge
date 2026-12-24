extends Node
## Native 3D demo QA: five ordered A/B pairs and a 60-second physical workload.
const FGWorkspace = preload("res://addons/pft_benchmark/editor_workspace.gd")
const FGAnalyzer = preload("res://addons/pft_benchmark/session_analyzer.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)
func sample(seconds: float) -> Dictionary:
	var start := Time.get_ticks_usec()
	var previous := start
	var times := PackedFloat64Array()
	while float(Time.get_ticks_usec() - start) < seconds * 1000000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - previous) / 1000.0)
		previous = now
	var elapsed := float(previous - start) / 1000.0
	times.sort()
	return {"fps": 1000.0 * times.size() / elapsed, "mean_ms": elapsed / times.size(), "p99_ms": times[ceili(0.99 * times.size()) - 1]}
func _ready() -> void:
	var m := get_node("/root/PFTBenchmark")
	var demo := get_node("Demo3D")
	await get_tree().process_frame
	demo._cap.button_pressed = true
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(2.0).timeout
	for body in demo._bodies.get_children(): body.freeze = true
	m.set_input_locked(true)
	var pairs: Array = []
	for pair in range(5):
		var results := {}
		var order := [false, true] if pair % 2 == 0 else [true, false]
		for shown in order:
			m.set_overlay_visible(shown)
			await get_tree().create_timer(0.6).timeout
			results["on" if shown else "off"] = await sample(2.0)
		results["delta_ms"] = results.on.mean_ms - results.off.mean_ms
		pairs.append(results)
		print("A/B ", pair + 1, " ", JSON.stringify(results))
	m.set_input_locked(false)
	for body in demo._bodies.get_children(): body.freeze = false
	m.set_overlay_visible(false)
	check(m.start_session(1.0, 60.0, 3.0), "countdown can start")
	m.stop_session()
	check(not m.is_processing(), "cancelled countdown leaves hidden monitor idle")
	check(m.start_session(1.0, 100.0, 0.0), "restart after cancel")
	await get_tree().create_timer(0.2).timeout
	OS.delay_msec(130)
	await get_tree().create_timer(1.1).timeout
	check(not m._session.active, "short capture auto-finishes")
	check(m.start_session(60.0, 50.0, 0.0), "start 60-second recording with hidden HUD")
	while not m._session.active: await get_tree().process_frame
	var started := Time.get_ticks_usec()
	var ticks := 0
	var next_impulse := started
	while m._session.active:
		if Time.get_ticks_usec() >= next_impulse:
			demo._blast()
			next_impulse += 5000000
		await get_tree().process_frame
		ticks += 1
	var elapsed := float(Time.get_ticks_usec() - started) / 1000.0
	var summary: Dictionary = m._session.summary("duration")
	var actual: float = ticks * 1000.0 / elapsed
	check(float(summary.duration_ms) >= 60000.0, "60 seconds captured")
	check(absf(float(summary.average_fps) - actual) / maxf(actual, 1.0) < 0.03, "independent wall-clock reference agrees within 3 percent")
	check(absf(float(summary.frame_count) - ticks) <= 3.0, "independent frame count agrees")
	check(not m.is_processing(), "hidden stopped monitor idle")
	print("60S ", JSON.stringify({"captured_fps":summary.average_fps,"reference_fps":actual,"frames":summary.frame_count,"reference_frames":ticks,"duration_ms":summary.duration_ms,"reference_duration_ms":elapsed,"spikes":summary.spike_count}))
	var canvas := CanvasLayer.new()
	canvas.layer = 120
	add_child(canvas)
	var bg := ColorRect.new()
	bg.color = Color("30363e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)
	var screen := FGWorkspace.new()
	canvas.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(4): await get_tree().process_frame
	screen.refresh()
	check(screen.recent.item_count == 2, "both actual recordings are in editor workspace")
	check(screen.inspector.graph.points.size() > 0, "long report reopens with actual frame timeline")
	check(screen.export_selected().get("ok",false), "full report exports from workspace")
	check(screen.prepare_comparison(), "comparison of actual recordings")
	check(screen._comparison_result.text.contains("Average FPS"), "comparison readout")
	for i in range(3): await get_tree().process_frame
	var shot := OS.get_environment("FRAMEGAUGE_QA_SCREENSHOT")
	if not shot.is_empty():
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(shot) == OK, "native workspace screenshot")
		screen._open_comparison()
		for i in range(3): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(shot.replace(".png", "-compare.png")) == OK, "native comparison screenshot")
		screen._comparison.hide()
	print("Native performance/workspace: ", failures, " failure(s)")
	get_tree().quit(0 if failures == 0 else 1)
