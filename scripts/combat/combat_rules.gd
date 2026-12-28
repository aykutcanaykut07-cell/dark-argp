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
		"range": 2.8, "arc": 130.0, "stamina": 0.0, "lunge": 5.0, "next": "light2"},
	# Antrenman hedefinin yavaş ve okunaklı vuruşu.
	"dummy": {"clip": "Sword_Attack", "rec": "", "speed": 0.62, "swing": 2.45,
		"hit_start": 0.60, "hit_end": 0.80, "chain_from": 99.0, "end": 1.7, "damage": 18.0,
		"range": 2.5, "arc": 100.0, "stamina": 0.0, "lunge": 0.0, "next": "dummy"},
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
const RESPAWN_TIME := 3.5
const STAMINA_REGEN := 32.0
const STAMINA_REGEN_BLOCKING := 8.0
const STAMINA_DELAY := 0.7
const CRIT_CHANCE := 0.15
const CRIT_MULTIPLIER := 1.75
const DAMAGE_SPREAD := 0.1


## roll ve spread 0..1 arası rastgele sayılardır; testte sabit verilir.
static func damage(base: float, roll: float, spread: float, force_crit: bool) -> Dictionary:
	var crit := force_crit or roll < CRIT_CHANCE
	var amount := base * (1.0 + (spread * 2.0 - 1.0) * DAMAGE_SPREAD)
	if crit:
		amount *= CRIT_MULTIPLIER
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
