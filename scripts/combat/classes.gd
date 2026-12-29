extends RefCounted
## Karakter sınıfları. Yeni sınıf: buraya bir kayıt, skills.gd ve MOVES içine yetenekleri.
## weapon: "sword", "orb" veya "knife". cloth: kıyafet dokusuna çarpan.

const ORDER: Array[String] = ["warrior", "mage", "hunter"]
const DATA := {
	"warrior": {"name": "Savaşçı", "health": 100.0, "light": "light1", "heavy": "heavy", "counter": "counter",
		"skills": ["ember", "frost", "bolt"], "weapon": "sword", "cloth": Color(1, 1, 1)},
	"mage": {"name": "Büyücü", "health": 80.0, "light": "spark1", "heavy": "orb", "counter": "mage_counter",
		"skills": ["meteor", "nova", "chain"], "weapon": "orb", "cloth": Color(0.95, 0.8, 2.3)},
	"hunter": {"name": "Avcı", "health": 90.0, "light": "knife1", "heavy": "knife_heavy", "counter": "knife_counter",
		"skills": ["fan", "frost_knife", "fire_knife"], "weapon": "knife", "cloth": Color(0.95, 1.55, 0.9)},
}
