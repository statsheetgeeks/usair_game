class_name Mission extends RefCounted
## What every mission file in /missions fills in. See missions/01_st_mihiel.gd.

var title := ""
var intro := ""
var won_title := ""
var ground := ""                       ## folder with the painted ground
var ground_loop := Vector2i(0, 0)      ## first and last ground pictures that repeat if the mission runs long
var scroll := 55.0                     ## how fast the ground moves, in units per second
var checkpoints: Array[float] = [0.0]  ## after being shot down you restart at the last one you passed
var hints: Array[Dictionary] = []
var waves: Array[Dictionary] = []


func squads() -> int:
	return waves.filter(func(w: Dictionary) -> bool: return w.type == "nest").size()
