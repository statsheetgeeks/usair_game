class_name Mission extends RefCounted
## What every mission file in /missions fills in. See missions/01_st_mihiel.gd.

var name := ""
var chapter := 0                       ## which chapter it is listed under, counting from 0
var date := ""
var plane := "player"                  ## picture of the player's plane
var handling := 1.0                    ## below 1 is heavier than the SPAD
var goal := "squads"                   ## what the middle counter shows: squads, balloons, supplies, bombers, ships or runs
var goal_label := "Squads freed"
var intro := ""
var objectives: Array[String] = []     ## what the player must do, listed on the Mission Objective page
var guide: Array[Array] = []           ## how to fly it: [picture, text]. The picture is a sprite, or "button" for the red button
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
var skins := {}                        ## pictures for this era's enemies, such as {"scout": "zero"}
var altitude := 1.0                    ## how far the plane's shadow falls; small when skimming the sea
var light_end := Color.WHITE           ## the tint at the end, when daybreak is true
var daybreak := false                  ## the light changes from light to light_end during the mission
var action := ""                       ## label on the extra button; empty for no button
var ammo := 0                          ## volleys per load, or 0 for no limit. Guns then fire only at a target ahead
var torpedoes := false                 ## the extra button lines up and drops a torpedo
var hold_fire := false                 ## guns fire only while the extra button is held
var careful := false                   ## friendly troops are in the line of fire
var supplies := false                  ## the extra button flies low and drops a parcel
var supplies_needed := 0
var wingman := false                   ## tap an enemy to send your wingman after it
var bombers := false                   ## three friendly bombers fly below you
var formation: Array[Vector2] = [Vector2(0, 118), Vector2(-88, 66), Vector2(88, 66)]
									   ## where the friendly bombers fly: across from the middle, up from the bottom
var bomber_pic := "bomber"
var bomber_size := 1.0
var bombers_lost := "All three bombers were lost. Send your wingman after the planes and guns that attack them."
var roam := false                      ## the formation wanders, so formation is measured from its moving center
var gunners := false                   ## the friendly bombers shoot back at enemies close to them
var turrets := false                   ## the extra button is a stick that aims the guns in any direction
var bombs := false                     ## the extra button drops a bomb ahead of the plane
var unarmed := false                   ## the plane has no guns, and planes in the way don't shoot either
var corridor := 0.0                    ## half the width of the air corridor to stay inside, or 0 for none
var cargo := ""                        ## the extra button drops this at once: "candy" or "section" (a piece of a bridge)
var wind := 0.0                        ## the strongest crosswind, as how far it carries a load before it lands
var fuel := 0.0                        ## how many seconds a full tank lasts, or 0 for no limit
var jet := false                       ## the engine sounds like a jet
var brakes := false                    ## the extra button is the speed brake, which makes a plane behind you shoot past
var floor_y := 1.0                     ## how far down the screen the plane may go, to leave room for planes behind it
var camera := ""                       ## "auto" takes pictures of what is right below; "button" uses the extra button
var radar := false                     ## radar beams can spot the plane, and then missiles come up
var throttle := false                  ## holding the extra button speeds the plane up, which heats the engines
var missiles := ""                     ## the extra button fires these: "shrike" homes on radars, "sparrow" on planes
var chaff := false                     ## holding the extra button lays a trail that hides the bombers behind you
var helicopters := false               ## the big bomb opens landing zones, and helicopters follow you to them
var hoist := false                     ## the flight stops over each type = "pocket" while the helicopter lifts a crew out
var orbit := false                     ## the plane circles an airfield, and its guns point out of its left side
var stealth := false                   ## radar only sees the plane in a beam, or while its bomb doors are open
var identify := false                  ## some planes ahead are friends. No guns, and missiles only after a look
var night_view := false                ## the ground is dark except where the night camera points
var grid := false                      ## a map grid lies over the ground, and a ground team calls out squares to hit
var share := false                     ## keeping a threat in the circle marks it, and a friendly plane then fires at it
var drones := 0                        ## the extra button sends one of these at the nearest danger on the ground
var bomb_wait := 1.5                   ## seconds before the next bomb is ready
var open := Vector2.ZERO               ## the size of an open map, flown in every direction with scripts/open_sim.gd
var start := Vector2.ZERO              ## where the plane starts on it
var rules := ""                         ## which rules an open map uses: "" guards crews, or "siege", "bases", "giant", "training", "contact", "moon" or "team"
var towers: Array[Rect2] = []          ## tall buildings on it that nothing can fly or shoot through
var home := Vector2.ZERO               ## where your own base is, for the "bases" rules
var courses: Array[Dictionary] = []    ## what each ship in the space training has to do
var ground_down := ""                  ## the second map, for the part of the last mission after the landing
var guns := 1                          ## how wide its plane's fire is at the start, up to 4
var guards: Array[Array] = []          ## the groups that attack each crew on it
var roam_gap := 7.0                    ## seconds between enemies that wander over it
var deep := false                      ## it is flown from behind the plane in 3D, with scripts/deep_sim.gd
var trial := false                     ## it stands outside the story: always open, and Play never leads to it
var course: Array[Array] = []          ## the shape of a 3D canyon: [seconds, half its width, turn, climb]
var radar_from := 0.0                  ## when the radar over it switches on
var level_notes: Array[String] = []    ## what each difficulty changes, if it isn't the usual
var won_text := ""
var solemn := false                    ## the page after it tells of real deaths, so no ad plays during or after it
var hints: Array[Dictionary] = []
var waves: Array[Dictionary] = []


## How many waves of one kind the mission has
func count(type: String) -> int:
	return waves.filter(func(w: Dictionary) -> bool: return w.type == type and w.get("squad", true) and (type != "balloon" or w.get("guarded", false))).size()


## Whether your own bullets can hurt your side, as told on the Mission Objective page: [heading, text]
func friendly_fire() -> Array[String]:
	if deep:
		return ["New: you fly behind the plane", "Everything is ahead of you, near or far. Your bullets can't hurt your own side here."]
	if identify:
		return ["New rule: check before you fire", "Some of the planes ahead are on your side, and your missiles can hit them. Shoot down two friends and the mission fails."]
	if grid:
		return ["New rule: confirm before you drop", "Your own team is close to the target. No bomb leaves the plane until they confirm the square."]
	if share:
		return ["No guns on this flight", "Your plane finds and marks threats, and the strike planes fire. Your bombs are for the command posts."]
	if drones > 0:
		return ["No guns on this flight", "Your drones do the shooting. Stay out of sight and send them ahead."]
	if count("homes") > 0:
		return ["New rule: protect the homes", "Your bombs can hit people's homes. Three bombs that do, and the mission fails."]
	if unarmed and bombs:
		return ["No guns on this flight", "Your plane carries only bombs. Stay out of sight instead of fighting."]
	if unarmed:
		return ["No guns on this flight", "Your plane can't shoot. Steer clear of danger instead."]
	if careful:
		return ["New rule: friendly fire is on", "Unlike the missions before this one, your bullets can hit your own troops here. Three bursts into the Marines and the mission fails."]
	return ["Friendly fire is off", "Your bullets can't hurt your own side here."]


## How many planes of one kind the mission sends, counting every plane in each wave
func total(type: String) -> int:
	return waves.reduce(func(n: int, w: Dictionary) -> int: return n + (w.get("n", 1) if w.type == type else 0), 0)


## The second medal is different in each mission: [earned, description]. The other two are always
## finishing the mission, and taking 1 hit or none.
func medal(sim: Sim) -> Array:
	var need := count("nest") - 1
	return [sim.freed >= need, "Free %d of %d squads (you freed %d)" % [need, need + 1, sim.freed]]
