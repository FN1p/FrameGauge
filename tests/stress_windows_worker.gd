extends SceneTree
const FGHost=preload("res://addons/pft_benchmark/system_metrics.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error("FAIL: "+label)
func count_fragments()->int:
	var n:=0
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("framegauge-metrics-"):n+=1
	return n
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	if OS.get_name()!="Windows":
		print("Windows hardware stress skipped on non-Windows host")
		quit(0)
		return
	var host:=FGHost.new()
	var seen_pids:Dictionary={}
	var max_poll_us:=0
	var best:Dictionary={}
	var max_components:=0
	for i in range(110):
		var start:=Time.get_ticks_usec()
		var data:=host.sample(true,true,true,true,true)
		max_poll_us=maxi(max_poll_us,Time.get_ticks_usec()-start)
		if host._windows._pid>0:seen_pids[host._windows._pid]=true
		var components:=int(float(data.cpu)>=0.0)+int(float(data.gpu)>=0.0)+int(int(data.process_ram)>0)
		if components>=max_components:
			max_components=components
			best=data.duplicate(true)
		if components==3:break
		await create_timer(0.15).timeout
	print("FULL_COUNTERS ",JSON.stringify(best)," components=",max_components)
	check(int(best.get("process_ram",-1))>0,"real process RAM acquired")
	host.stop()
	await create_timer(0.5).timeout
	for cycle in range(12):
		for i in range(3):
			var start:=Time.get_ticks_usec()
			var _sample:=host.sample(true,true,true,true,true)
			max_poll_us=maxi(max_poll_us,Time.get_ticks_usec()-start)
			if host._windows._pid>0:seen_pids[host._windows._pid]=true
			await create_timer(0.08).timeout
		host.stop()
		await create_timer(0.25).timeout
		check(count_fragments()==0,"partial output cleaned after cancel %d"%cycle)
	host.shutdown()
	await create_timer(0.5).timeout
	check(count_fragments()==0,"no checkpoint files after shutdown")
	for pid in seen_pids:check(not OS.is_process_running(int(pid)),"worker process terminated")
	check(max_poll_us<50000,"main thread requests remain nonblocking under repeated cancel")
	print("Hardware worker stress: ",checks," checks, ",failures," failures; poll_max_us=",max_poll_us," observed_worker_processes=",seen_pids.size())
	quit(0 if failures==0 else 1)
