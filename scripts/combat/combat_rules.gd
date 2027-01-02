extends RefCounted
## Savaşın sayıları ve saf hesapları. Sahneye bağlı değildir; birim testleriyle denetlenir.

## Süreler gerçek saniyedir; vuruş pencereleri kılıç ucunun hızından ölçülmüştür.
## swing: asıl klibin süresi, ardından rec klibi oynar. chain_from: sonraki vuruşa geçiş.
const MOVES := {
	"light1": {"clip": "Sword_Regular_A", "rec": "Sword_Regular_A_Rec", "speed": 1.0, "swing": 0.43,
		"hit_start": 0.19, "hit_end": 0.33, "chain_from": 0.40, "end": 0.95, "damage": 12.0,
		"range": 2.2, "arc": 130.0, "stamina": 8.0, "lunge": 2.2, "next": "light2"},
	"light2": {"clip": "Sword_Regular_B", "rec": "Sword_Regular_B_Rec", "speed": 1.0, "swing": 0.53,
		"hit_start": 0.22, "hit_end": 0.34, "chain_from": 0.48, "end": 1.05, "damage": 14.0,
		"range": 2.2, "arc": 130.0, "stamina": 8.0, "lunge": 2.2, "next": "light3"},
	"light3": {"clip": "Sword_Regular_C", "rec": "", "speed": 1.15, "swing": 1.74,
		"hit_start": 0.53, "hit_end": 0.66, "chain_from": 99.0, "end": 1.1, "damage": 22.0,
		"range": 2.4, "arc": 110.0, "stamina": 12.0, "lunge": 1.8, "next": "light1"},
	"heavy": {"clip": "Sword_Attack", "rec": "", "speed": 0.9, "swing": 1.7,
		"hit_start": 0.40, "hit_end": 0.56, "chain_from": 99.0, "end": 1.2, "damage": 32.0,
		"range": 2.4, "arc": 100.0, "stamina": 22.0, "lunge": 1.4, "next": "light1"},
	"counter": {"clip": "Sword_Regular_B", "rec": "Sword_Regular_B_Rec", "speed": 1.25, "swing": 0.43,
		"hit_start": 0.17, "hit_end": 0.29, "chain_from": 0.45, "end": 0.8, "damage": 30.0,
		"range": 2.8, "arc": 130.0, "stamina": 0.0, "lunge": 5.0, "next": "light2", "crit": true},
	# Savaşçı yetenekleri. element: hasar türü, status: bıraktığı etki, dash: atılma hızı.
	"ember": {"clip": "Sword_Regular_B", "rec": "Sword_Regular_B_Rec", "speed": 0.8, "swing": 0.66,
		"hit_start": 0.18, "hit_end": 0.50, "chain_from": 99.0, "end": 0.9, "damage": 22.0,
		"range": 2.9, "arc": 360.0, "stamina": 20.0, "lunge": 0.0, "next": "light1",
		"element": "fire", "status": "burn"},
	"frost": {"clip": "Sword_Attack", "rec": "", "speed": 0.9, "swing": 1.7,
		"hit_start": 0.44, "hit_end": 0.58, "chain_from": 99.0, "end": 1.1, "damage": 20.0,
		"range": 5.2, "arc": 50.0, "stamina": 20.0, "lunge": 0.0, "next": "light1",
		"element": "ice", "status": "chill"},
	"bolt": {"clip": "Sword_Dash", "rec": "", "speed": 1.0, "swing": 1.57,
		"hit_start": 0.10, "hit_end": 0.45, "chain_from": 99.0, "end": 0.85, "damage": 24.0,
		"range": 1.7, "arc": 360.0, "stamina": 20.0, "lunge": 0.0, "next": "light1",
		"element": "lightning", "status": "shock", "dash": 12.0},
	# Büyücü: sol elden büyü. shot: fırlatılan mermi (speed m/sn, splash patlama yarıçapı).
	"spark1": {"clip": "Spell_Simple_Shoot", "rec": "", "speed": 1.0, "swing": 0.5,
		"hit_start": 0.14, "hit_end": 0.20, "chain_from": 0.36, "end": 0.62, "damage": 11.0,
		"range": 0.0, "arc": 0.0, "stamina": 6.0, "lunge": 0.0, "next": "spark2",
		"shot": {"look": "orb", "speed": 17.0}},
	"spark2": {"clip": "Punch_Jab", "rec": "", "speed": 1.2, "swing": 0.72,
		"hit_start": 0.16, "hit_end": 0.22, "chain_from": 0.38, "end": 0.66, "damage": 11.0,
		"range": 0.0, "arc": 0.0, "stamina": 6.0, "lunge": 0.0, "next": "spark1",
		"shot": {"look": "orb", "speed": 17.0}},
	"orb": {"clip": "Spell_Simple_Enter", "rec": "Spell_Simple_Shoot", "speed": 0.8, "swing": 0.66,
		"hit_start": 0.62, "hit_end": 0.70, "chain_from": 99.0, "end": 1.15, "damage": 28.0,
		"range": 0.0, "arc": 0.0, "stamina": 22.0, "lunge": 0.0, "next": "spark1",
		"shot": {"look": "big_orb", "speed": 12.0, "splash": 2.0}},
	"mage_counter": {"clip": "Spell_Simple_Shoot", "rec": "", "speed": 1.2, "swing": 0.42,
		"hit_start": 0.08, "hit_end": 0.14, "chain_from": 0.32, "end": 0.55, "damage": 28.0,
		"range": 0.0, "arc": 0.0, "stamina": 0.0, "lunge": 0.0, "next": "spark1", "crit": true,
		"shot": {"look": "big_orb", "speed": 20.0, "splash": 1.5}},
	# area: hedefe gecikmeli patlama. chain: düşmandan düşmana sıçrayan şimşek.
	"meteor": {"clip": "OverhandThrow", "rec": "", "speed": 1.0, "swing": 1.33,
		"hit_start": 0.34, "hit_end": 0.40, "chain_from": 99.0, "end": 0.95, "damage": 30.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "spark1",
		"element": "fire", "status": "burn", "area": {"delay": 0.5, "radius": 2.6, "reach": 12.0, "ahead": 5.0}},
	"nova": {"clip": "Sword_Regular_B", "rec": "Sword_Regular_B_Rec", "speed": 0.9, "swing": 0.59,
		"hit_start": 0.20, "hit_end": 0.45, "chain_from": 99.0, "end": 0.85, "damage": 14.0,
		"range": 3.8, "arc": 360.0, "stamina": 20.0, "lunge": 0.0, "next": "spark1",
		"element": "ice", "status": "chill"},
	"chain": {"clip": "Spell_Simple_Shoot", "rec": "", "speed": 1.0, "swing": 0.5,
		"hit_start": 0.12, "hit_end": 0.18, "chain_from": 99.0, "end": 0.6, "damage": 22.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "spark1",
		"element": "lightning", "status": "shock", "chain": {"targets": 4, "reach": 11.0, "jump": 4.5}},
	# Avcı: fırlatma bıçakları. count/spread: aynı anda atılan bıçak sayısı ve yayı (derece).
	"knife1": {"clip": "OverhandThrow", "rec": "", "speed": 1.9, "swing": 0.7,
		"hit_start": 0.18, "hit_end": 0.24, "chain_from": 0.34, "end": 0.68, "damage": 10.0,
		"range": 0.0, "arc": 0.0, "stamina": 5.0, "lunge": 0.0, "next": "knife1",
		"shot": {"look": "knife", "speed": 22.0}},
	"knife_heavy": {"clip": "OverhandThrow", "rec": "", "speed": 1.1, "swing": 1.21,
		"hit_start": 0.31, "hit_end": 0.37, "chain_from": 99.0, "end": 0.95, "damage": 30.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "knife1",
		"shot": {"look": "big_knife", "speed": 26.0, "pierce": true}},
	"knife_counter": {"clip": "OverhandThrow", "rec": "", "speed": 2.2, "swing": 0.6,
		"hit_start": 0.15, "hit_end": 0.20, "chain_from": 0.30, "end": 0.6, "damage": 16.0,
		"range": 0.0, "arc": 0.0, "stamina": 0.0, "lunge": 0.0, "next": "knife1", "crit": true,
		"shot": {"look": "knife", "speed": 24.0, "count": 3, "spread": 24.0}},
	"fan": {"clip": "OverhandThrow", "rec": "", "speed": 1.5, "swing": 0.9,
		"hit_start": 0.23, "hit_end": 0.29, "chain_from": 99.0, "end": 0.8, "damage": 13.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "knife1",
		"shot": {"look": "knife", "speed": 20.0, "count": 7, "spread": 80.0}},
	"frost_knife": {"clip": "OverhandThrow", "rec": "", "speed": 1.3, "swing": 1.02,
		"hit_start": 0.27, "hit_end": 0.33, "chain_from": 99.0, "end": 0.85, "damage": 24.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "knife1",
		"element": "ice", "status": "chill", "shot": {"look": "big_knife", "speed": 24.0, "pierce": true}},
	"fire_knife": {"clip": "OverhandThrow", "rec": "", "speed": 1.2, "swing": 1.1,
		"hit_start": 0.29, "hit_end": 0.35, "chain_from": 99.0, "end": 0.9, "damage": 28.0,
		"range": 0.0, "arc": 0.0, "stamina": 20.0, "lunge": 0.0, "next": "knife1",
		"element": "fire", "status": "burn", "shot": {"look": "big_knife", "speed": 18.0, "splash": 2.5}},
	# Antrenman hedefinin yavaş ve okunaklı vuruşu.
	"dummy": {"clip": "Sword_Attack", "rec": "", "speed": 0.62, "swing": 2.45,
		"hit_start": 0.60, "hit_end": 0.80, "chain_from": 99.0, "end": 1.7, "damage": 18.0,
		"range": 2.5, "arc": 100.0, "stamina": 0.0, "lunge": 0.0, "next": "dummy"},
	# Düşman saldırıları: hazırlık süresi oyuncunun okuyabileceği kadar uzundur.
	"claw": {"clip": "Zombie_Scratch", "rec": "", "speed": 1.0, "swing": 1.8,
		"hit_start": 0.56, "hit_end": 0.72, "chain_from": 99.0, "end": 1.45, "damage": 8.0,
		"range": 1.6, "arc": 110.0, "stamina": 0.0, "lunge": 0.8, "next": "claw"},
	"cleaver": {"clip": "Sword_Attack", "rec": "", "speed": 0.8, "swing": 1.9,
		"hit_start": 0.44, "hit_end": 0.62, "chain_from": 99.0, "end": 1.6, "damage": 15.0,
		"range": 2.1, "arc": 100.0, "stamina": 0.0, "lunge": 1.5, "next": "cleaver"},
	"hook": {"clip": "Melee_Hook", "rec": "Melee_Hook_Rec", "speed": 0.5, "swing": 0.93,
		"hit_start": 0.36, "hit_end": 0.56, "chain_from": 99.0, "end": 1.6, "damage": 11.0,
		"range": 2.0, "arc": 140.0, "stamina": 0.0, "lunge": 1.5, "next": "hook"},
	"cleave": {"clip": "Melee_Hook", "rec": "Melee_Hook_Rec", "speed": 0.42, "swing": 1.11,
		"hit_start": 0.46, "hit_end": 0.66, "chain_from": 99.0, "end": 2.0, "damage": 22.0,
		"range": 2.8, "arc": 160.0, "stamina": 0.0, "lunge": 1.2, "next": "cleave"},
	# Celladın ağır darbesi bloklanamaz: kaçınmak gerekir.
	"smash": {"clip": "Sword_Attack", "rec": "", "speed": 0.5, "swing": 3.06,
		"hit_start": 0.76, "hit_end": 0.96, "chain_from": 99.0, "end": 2.5, "damage": 36.0,
		"range": 2.9, "arc": 90.0, "stamina": 0.0, "lunge": 1.0, "next": "smash", "blockable": false},
	# Vuruş yerine ateş topu fırlatır.
	"cast": {"clip": "Spell_Simple_Enter", "rec": "Spell_Simple_Shoot", "speed": 0.6, "swing": 0.88,
		"hit_start": 0.95, "hit_end": 1.05, "chain_from": 99.0, "end": 1.7, "damage": 13.0,
		"range": 0.0, "arc": 0.0, "stamina": 0.0, "lunge": 0.0, "next": "cast", "projectile": true},
}

const PARRY_WINDOW := 0.22
## Blok bırakılıp hemen yeniden basılırsa karşı savunma penceresi açılmaz.
const PARRY_COOLDOWN := 0.4
const COUNTER_TIME := 1.2
const BLOCK_CHIP := 0.2
const BLOCK_COST := 20.0
const DODGE_COST := 25.0
const DODGE_TIME := 0.65
const DODGE_SAFE_FROM := 0.04
const DODGE_SAFE_TO := 0.45
const DODGE_SPEED := 8.0
const HURT_TIME := 0.45
## Oyuncu daha çabuk toparlanır: düşmanların arasından kaçabilsin.
const PLAYER_HURT_TIME := 0.3
## Hareketle kesilen kombo bu süre içinde kaldığı yerden sürer.
const CHAIN_MEMORY := 0.5
const RESPAWN_TIME := 3.5
const STAMINA_REGEN := 32.0
const STAMINA_REGEN_BLOCKING := 8.0
const STAMINA_DELAY := 0.7
## Durum etkileri.
const BURN_TIME := 3.0
const BURN_DPS := 6.0
const BURN_TICK := 0.5
const CHILL_TIME := 3.5
## Yavaşlayanın hareket ve saldırı hızı.
const CHILL_SPEED := 0.5
const SHOCK_TIME := 4.0
## Çarpılanın aldığı hasar çarpanı.
const SHOCK_BONUS := 1.3
const CRIT_CHANCE := 0.15
const CRIT_MULTIPLIER := 1.75
const DAMAGE_SPREAD := 0.1


## roll ve spread 0..1 arası rastgele sayılardır; testte sabit verilir.
static func damage(base: float, roll: float, spread: float, force_crit: bool,
		chance: float = CRIT_CHANCE, multiplier: float = CRIT_MULTIPLIER) -> Dictionary:
	var crit := force_crit or roll < chance
	var amount := base * (1.0 + (spread * 2.0 - 1.0) * DAMAGE_SPREAD)
	if crit:
		amount *= multiplier
	return {"amount": roundf(amount), "crit": crit}


## Hedef, saldıranın önündeki yayın ve menzilin içinde mi? yaw: 0 iken +Z.
static func in_arc(origin: Vector3, yaw: float, target: Vector3, reach: float, arc: float, radius: float) -> bool:
	var to := Vector2(target.x - origin.x, target.z - origin.z)
	var distance := to.length()
	if distance > reach + radius:
		return false
	if distance <= radius:
		return true
	var facing := Vector2(sin(yaw), cos(yaw))
	var slack := asin(clampf(radius / distance, 0.0, 1.0))
	return absf(facing.angle_to(to)) <= deg_to_rad(arc) / 2.0 + slack
