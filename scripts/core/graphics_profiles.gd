extends RefCounted
## Grafik profilleri. Yeni ayar eklerken üç profile de ekleyin (test bunu denetler).

const ORDER := ["low", "medium", "high"]

const DATA := {
	"low": {
		"label": "Düşük", "render_scale": 0.6, "msaa": 0, "shadows": false,
		"shadow_size": 1024, "torches": 4, "torch_shadows": 0, "figures": 12, "particles": 150, "glow": false,
	},
	"medium": {
		"label": "Orta", "render_scale": 0.75, "msaa": 0, "shadows": true,
		"shadow_size": 2048, "torches": 6, "torch_shadows": 0, "figures": 24, "particles": 400, "glow": true,
	},
	"high": {
		"label": "Yüksek", "render_scale": 1.0, "msaa": 1, "shadows": true,
		"shadow_size": 4096, "torches": 8, "torch_shadows": 2, "figures": 40, "particles": 900, "glow": true,
	},
}


static func get_profile(id: String) -> Dictionary:
	return DATA.get(id, DATA["medium"])


static func next_id(id: String) -> String:
	return ORDER[(ORDER.find(id) + 1) % ORDER.size()]
