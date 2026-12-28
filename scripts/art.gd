class_name Art extends RefCounted
## Loads the pictures. Pictures are saved at 3 times their size in the game so they stay sharp on phones.

## Which plane markings to show. Each set is a folder in /art/markings with one see-through picture
## per plane, drawn on top of the plain plane.
##   "generic"   plain coloured stripes
##   "historic"  1918 roundels and crosses
const MARKINGS := "generic"

const SCALE := 3.0
const NAMES := ["player", "scout", "twoseater", "ace", "balloon", "nest", "nest_gun", "flak", "flak_gun",
	"wreck", "soldier", "crate", "repair", "cloud", "dot", "bullet"]

var sprites := {}
var markings := {}
var flashes := {}
var ground: Array[Texture2D] = []


func _init(ground_folder: String) -> void:
	for n: String in NAMES:
		sprites[n] = load("res://art/sprites/%s.png" % n)
		var mark := "res://art/markings/%s/%s.png" % [MARKINGS, n]
		if ResourceLoader.exists(mark):
			markings[n] = load(mark)
		var flash := "res://art/flash/%s.png" % n
		if ResourceLoader.exists(flash):
			flashes[n] = load(flash)
	var i := 0
	while ResourceLoader.exists("%s/%02d.webp" % [ground_folder, i]):
		ground.append(load("%s/%02d.webp" % [ground_folder, i]))
		i += 1
