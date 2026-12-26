extends RefCounted
## Kare sürelerinden FPS istatistiği çıkarır.

var elapsed := 0.0
var frame_times := PackedFloat32Array()
var minute_fps: Array[float] = []
var _minute_frames := 0
var _minute_time := 0.0


func add_frame(seconds: float) -> void:
	if seconds <= 0.0:
		return
	elapsed += seconds
	frame_times.append(seconds)
	_minute_frames += 1
	_minute_time += seconds
	if _minute_time >= 60.0:
		minute_fps.append(_minute_frames / _minute_time)
		_minute_frames = 0
		_minute_time = 0.0


func average_fps() -> float:
	return frame_times.size() / elapsed if elapsed > 0.0 else 0.0


## En yavaş %1 karenin ortalama FPS değeri (takılmaları gösterir).
func low_fps() -> float:
	if frame_times.is_empty():
		return 0.0
	var sorted := frame_times.duplicate()
	sorted.sort()
	var count := maxi(1, sorted.size() / 100)
	var total := 0.0
	for i in range(sorted.size() - count, sorted.size()):
		total += sorted[i]
	return count / total
