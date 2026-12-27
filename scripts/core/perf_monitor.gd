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


## Takılmanın türünü ayırmak için kare süresi dağılımı. Uzun kare sayısı kısa
## kare sayısına yakınsa sorun yükten çok kare zamanlamasındadır.
func spike_text() -> String:
	var over_40 := 0
	var over_50 := 0
	var over_70 := 0
	var short := 0
	var early := 0
	var longest := 0.0
	var at := 0.0
	for seconds in frame_times:
		at += seconds
		longest = maxf(longest, seconds)
		if seconds < 0.028:
			short += 1
		if seconds > 0.040:
			over_40 += 1
			if at <= 30.0:
				early += 1
		if seconds > 0.050:
			over_50 += 1
		if seconds > 0.070:
			over_70 += 1
	return "Kare: %d | >40 ms: %d (ilk 30 sn: %d) | >50 ms: %d | >70 ms: %d | <28 ms: %d | en uzun %.0f ms" % [
		frame_times.size(), over_40, early, over_50, over_70, short, longest * 1000.0,
	]
