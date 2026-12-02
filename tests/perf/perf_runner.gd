# res://tests/perf/perf_runner.gd
# Godot --headless --path . -s res://tests/perf/perf_runner.gd -- --scenario=name --output=path
extends SceneTree

var _scenarios = []

func _init() -> void:
	Engine.max_fps = 0
	var scenarios_script = load("res://tests/perf/perf_scenarios.gd")
	_scenarios = scenarios_script.get_scenarios()
	var args = OS.get_cmdline_user_args()
	var selected = ""
	var output_path = ""
	var run_all = false
	for a in args:
		if a.begins_with("--scenario="):
			selected = a.substr("--scenario=".length())
		elif a.begins_with("--output="):
			output_path = a.substr("--output=".length())
		elif a == "--all":
			run_all = true

	var to_run = []
	if selected != "":
		for s in _scenarios:
			if str(s.get("name", "")) == selected:
				to_run.append(s)
		if to_run.is_empty():
			printerr("PERF: unknown scenario: " + selected)
			quit(2)
			return
	else:
		run_all = true
		to_run = _scenarios

	var results = []
	for s in to_run:
		var r = await _run_scenario(s)
		results.append(r)

	var report = {
		"schema": "dragology.perf.v1",
		"timestamp": Time.get_datetime_string_from_system(true, true),
		"machine": {
			"os": OS.get_name(),
			"processor": OS.get_processor_name(),
			"godot": Engine.get_version_info(),
		},
		"scenarios": results,
	}

	var json = JSON.stringify(report, "  ")
	print("PERF_JSON_BEGIN")
	print(json)
	print("PERF_JSON_END")

	if output_path != "":
		var abs_path = output_path
		if abs_path.begins_with("res://"):
			abs_path = ProjectSettings.globalize_path(abs_path)
		DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
		var f = FileAccess.open(output_path, FileAccess.WRITE)
		if f == null:
			printerr("PERF: cannot write output: " + output_path)
			quit(2)
			return
		f.store_string(json)
		f.close()

	var failed = results.any(func(r): return not bool(r.get("ok", false)))
	print("PERF: %d/%d scenarios ok" % [results.filter(func(r): return bool(r.get("ok", false))).size(), results.size()])
	quit(1 if failed else 0)

func _run_scenario(s: Dictionary) -> Dictionary:
	var name = str(s.get("name", ""))
	var scene_path = str(s.get("scene_path", ""))
	var warmup = int(s.get("warmup_frames", 30))
	var measure = int(s.get("measure_frames", 60))
	var seed = int(s.get("seed", 0))
	seed(seed)

	var t0 = Time.get_ticks_usec()
	var res = load(scene_path)
	if res == null:
		return {"name": name, "scene_path": scene_path, "ok": false, "error": "load failed"}
	var instance = res.instantiate()
	if instance == null:
		return {"name": name, "scene_path": scene_path, "ok": false, "error": "instantiate failed"}
	root.add_child(instance)
	await process_frame
	var init_ms = (Time.get_ticks_usec() - t0) / 1000.0

	for i in range(warmup):
		await process_frame

	var frame_ms: Array[float] = []
	for i in range(measure):
		var f0 = Time.get_ticks_usec()
		await process_frame
		var dt = (Time.get_ticks_usec() - f0) / 1000.0
		frame_ms.append(dt)

	var node_count = _count_nodes(instance)
	instance.queue_free()
	await process_frame

	frame_ms.sort()
	var avg = 0.0
	for v in frame_ms:
		avg += v
	avg = avg / float(frame_ms.size()) if frame_ms.size() > 0 else 0.0
	var p95 = frame_ms[int(floor(float(frame_ms.size() - 1) * 0.95))] if frame_ms.size() > 0 else 0.0
	var mx = frame_ms[frame_ms.size() - 1] if frame_ms.size() > 0 else 0.0

	return {
		"name": name,
		"scene_path": scene_path,
		"ok": true,
		"seed": seed,
		"warmup_frames": warmup,
		"measure_frames": measure,
		"init_ms": init_ms,
		"avg_frame_ms": avg,
		"p95_frame_ms": p95,
		"max_frame_ms": mx,
		"node_count": node_count,
	}

func _count_nodes(n: Node) -> int:
	var c = 1
	for ch in n.get_children():
		c += _count_nodes(ch)
	return c
