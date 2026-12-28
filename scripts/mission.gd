class_name Mission extends RefCounted
## What every mission file in /missions fills in. See missions/01_st_mihiel.gd.

var name := ""
var date := ""
var plane := "player"                  ## picture of the player's plane
var handling := 1.0                    ## below 1 is heavier than the SPAD
var goal := "squads"                   ## what the middle counter shows: squads, balloons, supplies or bombers
var goal_label := "Squads freed"
var intro := ""
var won_title := ""
var ground := ""                       ## folder with the painted ground
var ground_loop := Vector2i(0, 0)      ## first and last ground pictures that repeat if the mission runs long
var scroll := 55.0                     ## how fast the ground moves, in units per second
var checkpoints: Array[float] = [0.0]  ## after being shot down you restart at the last one you passed
var start_y := 0.78                    ## where the plane starts, 0 = top of the screen, 1 = bottom
var light := Color.WHITE               ## tint for the ground and planes, for dusk or bad weather
var bullet_speed := 1.0                ## how fast enemy bullets fly compared with mission 1
var pace := 1.0                        ## how often enemies shoot compared with mission 1
var rear_gunner := false               ## a second crewman who shoots at planes behind you
var supplies := false                  ## the extra button flies low and drops a parcel
var supplies_needed := 0
var wingman := false                   ## tap an enemy to send your wingman after it
var bombers := false                   ## three friendly bombers fly below you
var won_text := ""
var hints: Array[Dictionary] = []
var waves: Array[Dictionary] = []


## How many waves of one kind the mission has
func count(type: String) -> int:
	return waves.filter(func(w: Dictionary) -> bool: return w.type == type and w.get("squad", true) and (type != "balloon" or w.get("guarded", false))).size()


## The second medal is different in each mission: [earned, description]. The other two are always
## finishing the mission, and taking 1 hit or none.
func medal(sim: Sim) -> Array:
	var need := count("nest") - 1
	return [sim.freed >= need, "Free %d of %d squads (you freed %d)" % [need, need + 1, sim.freed]]
