extends Control
const FGWorkspace = preload("res://addons/pft_benchmark/editor_workspace.gd")
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + message)
func _ready() -> void:
	var m := get_node("/root/PFTBenchmark")
	await get_tree().process_frame
	m.set_overlay_visible(false)
	for i in range(2):
		check(m.start_session(1.0, 60.0, 0.0), "start actual sample")
		await get_tree().create_timer(1.25).timeout
		check(not m._session.active, "sample finished")
	var bg := ColorRect.new()
	bg.color = Color("30363e")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen := FGWorkspace.new()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(5): await get_tree().process_frame
	screen.refresh()
	check(screen.recent.item_count == 2, "two actual sessions")
	screen._compare_button.pressed.emit()
	for i in range(8): await get_tree().process_frame
	var dialog: AcceptDialog = screen._comparison
	var bounds := get_viewport().get_visible_rect().size
	print("RESULT dialog size ", dialog.size, " / viewport ", bounds)
	for c in dialog.get_children():
		if c is Control: print(c.name, " size=", c.size, " min=", c.get_combined_minimum_size())
	check(dialog.visible and dialog.size.y < bounds.y - 65 and dialog.size.x < bounds.x - 25, "dialog fits within viewport")
	check(dialog.get_ok_button().is_visible_in_tree() and dialog.get_ok_button().position.y + dialog.get_ok_button().size.y <= dialog.size.y, "dialog OK is visible")
	var shot := OS.get_environment("FRAMEGAUGE_QA_SCREENSHOT")
	if not shot.is_empty():
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(shot) == OK, "native screenshot")
	dialog.hide()
	print("Workspace dialog smoke: ", failures, " failure(s)")
	get_tree().quit(0 if failures == 0 else 1)
