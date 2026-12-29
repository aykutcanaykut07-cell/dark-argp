extends RefCounted
## Yeteneklerin adı, bekleme süresi ve rengi. Zamanlama ve hasar combat_rules.gd MOVES içindedir.

const DATA := {
	"ember": {"name": "Kor Girdabı", "label": "Kor", "cooldown": 6.0, "color": Color(1.0, 0.5, 0.12)},
	"frost": {"name": "Buz Yarığı", "label": "Buz", "cooldown": 8.0, "color": Color(0.45, 0.82, 1.0)},
	"bolt": {"name": "Şimşek Atılışı", "label": "Şimşek", "cooldown": 7.0, "color": Color(0.75, 0.68, 1.0)},
	"meteor": {"name": "Kor Göktaşı", "label": "Göktaşı", "cooldown": 8.0, "color": Color(1.0, 0.5, 0.12)},
	"nova": {"name": "Buz Halkası", "label": "Halka", "cooldown": 8.0, "color": Color(0.45, 0.82, 1.0)},
	"chain": {"name": "Zincir Şimşek", "label": "Zincir", "cooldown": 7.0, "color": Color(0.75, 0.68, 1.0)},
	"fan": {"name": "Bıçak Yelpazesi", "label": "Yelpaze", "cooldown": 6.0, "color": Color(0.85, 0.85, 0.75)},
	"frost_knife": {"name": "Buz Bıçağı", "label": "Buz", "cooldown": 6.0, "color": Color(0.45, 0.82, 1.0)},
	"fire_knife": {"name": "Patlayan Bıçak", "label": "Patlat", "cooldown": 9.0, "color": Color(1.0, 0.5, 0.12)},
}
