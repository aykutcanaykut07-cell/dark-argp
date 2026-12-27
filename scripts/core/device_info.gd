extends RefCounted
## Cihaz ve bellek bilgisi (raporlar için).


## Sürecin kullandığı RAM. Android'de sistem sorgusu, Linux'ta /proc okunur.
static func memory_text() -> String:
	if OS.get_name() == "Android" and Engine.has_singleton("JavaClassWrapper"):
		var debug: Variant = Engine.get_singleton("JavaClassWrapper").call("wrap", "android.os.Debug")
		if debug != null:
			var kilobytes: Variant = debug.getPss()
			if kilobytes is int and kilobytes > 0:
				return "%.0f MB" % (kilobytes / 1024.0)
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	if file:
		while not file.eof_reached():
			var line := file.get_line()
			if line.begins_with("VmRSS:"):
				return "%.0f MB" % (line.get_slice(":", 1).strip_edges().to_int() / 1024.0)
	return "ölçülemiyor"
