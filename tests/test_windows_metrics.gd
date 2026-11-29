extends SceneTree
const FGWindows = preload("res://addons/pft_benchmark/windows_metrics.gd")
const FGHost = preload("res://addons/pft_benchmark/system_metrics.gd")

func _initialize() -> void:
	var result := FGWindows.normalize({"cpu": 42.5, "gpu": 100, "process_ram": 1048576})
	var bad := FGWindows.normalize({"cpu": 101, "gpu": "42", "process_ram": -1})
	var empty := FGWindows.normalize(null)
	var ok: bool = result.cpu == 42.5 and result.gpu == 100.0 and result.process_ram == 1048576 and bad.cpu == -1.0 and bad.gpu == -1.0 and bad.process_ram == -1 and empty.cpu == -1.0
	var script := FGWindows.build_script("C:/test/o'brien", 123, true, true, true)
	ok = ok and script.contains("o''brien") and script.contains("Get-Process -Id 123") and script.find("Get-Process") < script.find("Get-CimInstance")
	ok = ok and not FGWindows.build_script("C:/test", 123, false, false, true).contains("Get-CimInstance")
	var worker := FGWindows.new()
	worker._path = ProjectSettings.globalize_path("user://fg-test-" + str(Time.get_ticks_usec()))
	var checkpoint := FileAccess.open(worker._path + ".1", FileAccess.WRITE)
	checkpoint.store_string(JSON.stringify({"cpu": -1, "gpu": -1, "process_ram": 123456, "status": "RAM OK"}))
	checkpoint.close()
	worker._collect(100)
	ok = ok and worker._cached.process_ram == 123456 and worker._stage == 1 and worker._sampled == 100
	worker._collect(200)
	ok = ok and worker._sampled == 100
	worker.stop()
	var host := FGHost.new()
	var local := host.sample(false, false, false, true, false)
	if OS.get_name() == "Linux":
		ok = ok and int(local.process_ram) > 0
	elif OS.get_name() == "Windows":
		ok = ok and int(local.process_ram) == -1
	host.shutdown()
	if not ok:
		push_error("Hardware normalization or opt-in check failed")
		quit(1)
		return
	print("Hardware normalization, opt-in and local memory checks passed")
	quit(0)
