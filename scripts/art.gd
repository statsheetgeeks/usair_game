class_name Art extends RefCounted
## Loads the pictures. Pictures are saved at 3 times their size in the game so they stay sharp on phones.

## Which plane markings to show. Each set is a folder in /art/markings with one see-through picture
## per plane, drawn on top of the plain plane.
##   "generic"   plain colored stripes
##   "historic"  the roundels, crosses, stars and discs of each era
const MARKINGS := "generic"

const SCALE := 3.0
const NAMES := ["player", "wingman", "dh4", "bomber", "clearing", "parcel", "chute",
	"p40", "p400", "b26", "zero", "val", "kate", "ship", "destroyer", "carrier", "strip", "torpedo",
	"b17", "p51", "p47", "p38", "bf109", "fw190", "me110", "bunker", "bridge", "truck", "bomb",
	"c54", "c119", "t6", "yak", "f86", "mig15", "f84", "u2", "rf101", "f104", "sr71", "radar", "radar_gun", "sam", "f105", "f4", "mig21", "c130", "b52", "hh53", "huey", "samsite", "shrike", "bigbomb", "landing", "chaff", "ac130", "f117", "f15", "f15e", "tornado", "mig29", "a10", "f16", "b2", "kc135", "scud", "decoy", "m1", "t72", "spg", "command", "f22", "f35", "drone", "cv22", "falcata", "wasp", "lancer", "hive", "fort", "fort_gun", "turret", "core", "station", "engine", "heart", "giant", "dart", "bulwark", "shepherd", "mate", "target", "rock", "meridian", "shade", "mite", "barb", "pod", "moonbase", "blocker", "hauler", "mothership", "node", "mind", "lander", "frigate", "technical", "post", "rider", "homes", "airfield", "pad", "airbase", "site", "storm", "tank", "runway", "dropzone", "section", "child", "candy", "scout", "twoseater", "ace", "balloon", "nest", "nest_gun", "flak", "flak_gun",
	"wreck", "soldier", "crate", "repair", "cloud", "dot", "bullet"]

var sprites := {}
var markings := {}
var flashes := {}
var ground: Array[Texture2D] = []


func _init() -> void:
	for n: String in NAMES:
		sprites[n] = load("res://art/sprites/%s.png" % n)
		var mark := "res://art/markings/%s/%s.png" % [MARKINGS, n]
		if ResourceLoader.exists(mark):
			markings[n] = load(mark)
		var flash := "res://art/flash/%s.png" % n
		if ResourceLoader.exists(flash):
			flashes[n] = load(flash)


func load_ground(ground_folder: String) -> void:
	ground.clear()
	var i := 0
	while ResourceLoader.exists("%s/%02d.webp" % [ground_folder, i]):
		ground.append(load("%s/%02d.webp" % [ground_folder, i]))
		i += 1
