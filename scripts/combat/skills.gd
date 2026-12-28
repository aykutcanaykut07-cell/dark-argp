extends RefCounted
## Yeteneklerin adı, bekleme süresi ve rengi. Zamanlama ve hasar combat_rules.gd MOVES içindedir.

const DATA := {
	"ember": {"name": "Kor Girdabı", "label": "Kor", "cooldown": 6.0, "color": Color(1.0, 0.5, 0.12)},
	"frost": {"name": "Buz Yarığı", "label": "Buz", "cooldown": 8.0, "color": Color(0.45, 0.82, 1.0)},
	"bolt": {"name": "Şimşek Atılışı", "label": "Şimşek", "cooldown": 7.0, "color": Color(0.75, 0.68, 1.0)},
}
