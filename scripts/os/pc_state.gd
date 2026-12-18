class_name PCState
extends RefCounted
## Keadaan sebuah komputer dalam game: spesifikasi, proses, beban, berkas virtual.
## Tahap 3 akan mengisi spesifikasi dari komponen yang dirakit pemain.

signal powered_changed(on: bool)

const HISTORY_LEN := 60
const BASE_RAM_MB := 420.0

var hostname := "engineer-pc"
var os_name := "ITOS 1.0"
var cpu := {"model": "Quadcore Q4-3000", "cores": 4, "ghz": 3.0}
var ram_gb := 8
var gpu := {"model": "Grafis Terintegrasi", "vram_gb": 0}
var storage := [{"model": "SSD 256GB", "gb": 256}]
var psu_watts := 350

var powered := false
var vfs := VirtualFS.new()
var processes: Array[Dictionary] = []

var cpu_usage := 0.0
var ram_used_mb := 0.0
var cpu_temp := 34.0
var history_cpu: Array[float] = []
var history_ram: Array[float] = []

var _next_pid := 600
var _boot_ticks := 0


func ram_total_mb() -> float:
	return ram_gb * 1024.0


func disk_total_gb() -> float:
	var total := 0.0
	for s in storage:
		total += float(s["gb"])
	return total


func disk_used_gb() -> float:
	return 18.5 + float(vfs._size(vfs.root)) / 1.0e9


func uptime_seconds() -> float:
	return (Time.get_ticks_msec() - _boot_ticks) / 1000.0 if powered else 0.0


func power_on() -> void:
	if powered:
		return
	powered = true
	_boot_ticks = Time.get_ticks_msec()
	processes.clear()
	_add_proc(1, "systemd", 0.2, 38.0, "system")
	_add_proc(212, "itos-shell", 1.5, 180.0, "system")
	_add_proc(301, "netd", 0.1, 22.0, "system")
	_add_proc(415, "journald", 0.1, 31.0, "system")
	_add_proc(520, "audiod", 0.2, 26.0, "system")
	cpu_usage = 3.0
	cpu_temp = 34.0
	history_cpu.clear()
	history_ram.clear()
	powered_changed.emit(true)


func power_off() -> void:
	if not powered:
		return
	powered = false
	processes.clear()
	cpu_usage = 0.0
	ram_used_mb = 0.0
	powered_changed.emit(false)


func spawn(p_name: String, cpu_base: float, mem_mb: float, kind := "app") -> int:
	var pid := _next_pid
	_next_pid += 1
	_add_proc(pid, p_name, cpu_base, mem_mb, kind)
	return pid


func kill(pid: int) -> bool:
	for i in processes.size():
		if processes[i]["pid"] == pid:
			processes.remove_at(i)
			return true
	return false


func tick(_delta: float) -> void:
	if not powered:
		return
	var load_pct := 2.0
	var mem := BASE_RAM_MB
	for p in processes:
		p["cpu"] = float(p["cpu_base"]) * randf_range(0.6, 1.4)
		load_pct += p["cpu"]
		mem += float(p["mem_mb"])
	cpu_usage = lerpf(cpu_usage, clampf(load_pct, 0.0, 100.0), 0.5)
	ram_used_mb = minf(mem, ram_total_mb())
	cpu_temp = lerpf(cpu_temp, 32.0 + cpu_usage * 0.45, 0.15)
	history_cpu.append(cpu_usage)
	history_ram.append(ram_used_mb / ram_total_mb() * 100.0)
	if history_cpu.size() > HISTORY_LEN:
		history_cpu.pop_front()
		history_ram.pop_front()


func to_dict() -> Dictionary:
	return {"hostname": hostname, "vfs": vfs.to_dict()}


func from_dict(d: Dictionary) -> void:
	hostname = str(d.get("hostname", hostname))
	var v: Variant = d.get("vfs")
	if v is Dictionary:
		vfs.from_dict(v)


func _add_proc(pid: int, p_name: String, cpu_base: float, mem_mb: float, kind: String) -> void:
	processes.append({"pid": pid, "name": p_name, "kind": kind,
			"cpu_base": cpu_base, "cpu": cpu_base, "mem_mb": mem_mb})
