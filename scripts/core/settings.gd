extends Node
## Kalıcı oyuncu ayarları.

const SaveStore := preload("res://scripts/core/save_store.gd")
const Profiles := preload("res://scripts/core/graphics_profiles.gd")
const Classes := preload("res://scripts/combat/classes.gd")
const Layout := preload("res://scripts/core/control_layout.gd")
const DEFAULTS := {"profile": "medium", "fps_limit": 60, "class": "warrior",
	"controls": {}, "slots": {}}
const FPS_LIMITS := [30, 60, 90]

var values: Dictionary = DEFAULTS.duplicate(true)
var _store := SaveStore.new("user://settings.json")


func _ready() -> void:
	values = sanitize(_store.load_data(DEFAULTS))
	apply()


static func sanitize(input: Dictionary) -> Dictionary:
	var output := DEFAULTS.duplicate(true)
	var profile: Variant = input.get("profile")
	if profile is String and Profiles.ORDER.has(profile):
		output["profile"] = profile
	var limit: Variant = input.get("fps_limit")
	if (limit is int or limit is float) and FPS_LIMITS.has(int(limit)):
		output["fps_limit"] = int(limit)
	var picked: Variant = input.get("class")
	if picked is String and Classes.ORDER.has(picked):
		output["class"] = picked
	output["controls"] = Layout.sanitize(input.get("controls"))
	output["slots"] = Layout.sanitize_slots(input.get("slots"))
	return output


func set_value(key: String, value: Variant) -> void:
	var next := values.duplicate()
	next[key] = value
	values = sanitize(next)
	var error := _store.save(values)
	if error != OK:
		push_warning("Ayarlar kaydedilemedi: %s" % error_string(error))
	apply()


func apply() -> void:
	var profile := Profiles.get_profile(values["profile"])
	Engine.max_fps = values["fps_limit"]
	var viewport := get_viewport()
	viewport.scaling_3d_scale = profile["render_scale"]
	viewport.msaa_3d = profile["msaa"]
	RenderingServer.directional_shadow_atlas_set_size(profile["shadow_size"], true)
