extends SceneTree
const FGSession=preload("res://addons/pft_benchmark/session_recorder.gd")
const FGWorkspace=preload("res://addons/pft_benchmark/editor_workspace.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+label)
func _initialize()->void:
	call_deferred("_run")
func remove_report(path:String)->void:
	for name in ["frames.csv","summary.json"]:
		var file:=path.path_join(name)
		if FileAccess.file_exists(file):DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(path)
func _run()->void:
	var folder:=ProjectSettings.globalize_path("user://stress-history-%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(folder)
	for i in range(150):
		var recorder:=FGSession.new()
		recorder.start(1.0,33.333,{"index":i})
		recorder.push(10.0+float(i%8))
		recorder.push(42.0+float(i%11))
		var result:=recorder.finish("stress",folder)
		check(result.get("ok",false),"fixture save")
	for i in range(50):
		var path:=folder.path_join("9999-malformed-%03d"%i)
		DirAccess.make_dir_absolute(path)
		var f:=FileAccess.open(path.path_join("summary.json"),FileAccess.WRITE)
		f.store_string("{not valid}")
		f.close()
	var screen:=FGWorkspace.new()
	screen.report_directory=folder
	root.add_child(screen)
	await process_frame
	screen.refresh()
	check(screen.recent.item_count==100,"history bounded at 100 valid sessions")
	var initial_nodes:=int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var durations:=PackedFloat64Array()
	for i in range(24):
		var index:=(i*17)%screen.recent.item_count
		screen.recent.select(index)
		screen._inspect(index)
		var keep:=screen.selected_path
		var start:=Time.get_ticks_usec()
		screen.refresh()
		durations.append(float(Time.get_ticks_usec()-start)/1000.0)
		check(screen.selected_path==keep,"refresh preserves selection")
		check(screen.recent.item_count==100 and screen.inspector.graph.points.size()==2,"history and graph still correct")
		check(screen.prepare_comparison() and screen._comparison_baseline.item_count==99,"comparison list bounded")
		check(screen._comparison_result.text.contains("Average FPS"),"comparison text valid")
		await process_frame
	check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))==initial_nodes,"no UI node growth after repeated history refresh")
	var selected:=screen.selected_path
	remove_report(selected)
	screen.refresh()
	check(screen.selected_path!=selected and screen.recent.item_count==100,"deleted selected report replaced with next valid report")
	durations.sort()
	print("History stress: ",checks," checks, ",failures," failures; refresh median_ms=",durations[durations.size()/2]," max_ms=",durations[-1]," nodes=",initial_nodes)
	screen.free()
	for name in DirAccess.get_directories_at(folder):remove_report(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	quit(0 if failures==0 else 1)
