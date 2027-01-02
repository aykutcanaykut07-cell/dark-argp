extends RefCounted
## Pasif ağaç: üç kol (Güç sol, Zeka sağ, Çeviklik alt). at: ağaç ekranındaki yer.
## Sınıfın kök düğümü bedava bir başlangıç noktasıdır (etki vermez); bir düğüm ancak alınmış bir komşusu varsa alınır.

const ROOTS := {"warrior": "str0", "mage": "int0", "hunter": "dex0"}
const DATA := {
	"str0": {"name": "Güç Yolu", "at": Vector2(-130, -40), "links": ["str1", "str2", "dex0", "int0"], "effect": {"health": 10.0}},
	"str1": {"name": "Sert Deri", "at": Vector2(-250, -105), "links": ["str3"], "effect": {"health": 15.0}},
	"str2": {"name": "Ağır El", "at": Vector2(-250, 40), "links": ["str4"], "effect": {"damage": 0.08}},
	"str3": {"name": "Kale Duruşu", "at": Vector2(-370, -140), "links": ["str5"], "effect": {"block": 0.3}},
	"str4": {"name": "Kan Bağı", "at": Vector2(-370, 80), "links": ["str5"], "effect": {"life_kill": 6.0}},
	"str5": {"name": "Yıkılmaz", "at": Vector2(-490, -30), "links": [], "big": true, "effect": {"health": 40.0, "damage": 0.1}},
	"int0": {"name": "Zeka Yolu", "at": Vector2(130, -40), "links": ["int1", "int2", "dex0"], "effect": {"element": 0.08}},
	"int1": {"name": "Kor Bilgisi", "at": Vector2(250, -105), "links": ["int3"], "effect": {"element": 0.12}},
	"int2": {"name": "Akıcı Zihin", "at": Vector2(250, 40), "links": ["int4"], "effect": {"cooldown": 0.08}},
	"int3": {"name": "Yoğunlaşma", "at": Vector2(370, -140), "links": ["int5"], "effect": {"element": 0.15}},
	"int4": {"name": "Derin Odak", "at": Vector2(370, 80), "links": ["int5"], "effect": {"cooldown": 0.08}},
	"int5": {"name": "Büyü Ustası", "at": Vector2(490, -30), "links": [], "big": true, "effect": {"element": 0.2, "cooldown": 0.1}},
	"dex0": {"name": "Çeviklik Yolu", "at": Vector2(0, 60), "links": ["dex1", "dex2"], "effect": {"stamina": 15.0}},
	"dex1": {"name": "Keskin Göz", "at": Vector2(-110, 140), "links": ["dex3"], "effect": {"crit": 0.06}},
	"dex2": {"name": "Hafif Adım", "at": Vector2(110, 140), "links": ["dex4"], "effect": {"dodge": 0.3}},
	"dex3": {"name": "Ölümcül", "at": Vector2(-140, 245), "links": ["dex5"], "effect": {"crit_mult": 0.4}},
	"dex4": {"name": "Derin Nefes", "at": Vector2(140, 245), "links": ["dex5"], "effect": {"regen": 0.3}},
	"dex5": {"name": "Av Ustası", "at": Vector2(0, 250), "links": [], "big": true, "effect": {"crit": 0.08, "crit_mult": 0.3}},
}


## Bağlantılar iki yönlüdür; yalnız bir tarafta yazılmıştır.
static func linked(a: String, b: String) -> bool:
	return DATA[a]["links"].has(b) or DATA[b]["links"].has(a)


static func effect_text(effect: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in effect:
		var value: float = effect[key]
		var percent := roundi(value * 100.0)
		match key:
			"health": parts.append("+%d can" % int(value))
			"stamina": parts.append("+%d dayanıklılık" % int(value))
			"damage": parts.append("+%%%d hasar" % percent)
			"element": parts.append("+%%%d element hasarı" % percent)
			"crit": parts.append("+%%%d kritik şansı" % percent)
			"crit_mult": parts.append("+%%%d kritik hasarı" % percent)
			"cooldown": parts.append("%%%d kısa bekleme" % percent)
			"regen": parts.append("+%%%d dayanıklılık yenilenmesi" % percent)
			"block": parts.append("blok %%%d ucuz" % percent)
			"dodge": parts.append("yuvarlanma %%%d ucuz" % percent)
			"life_kill": parts.append("öldürünce +%d can" % int(value))
	return ", ".join(parts)
