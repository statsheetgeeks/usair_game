class_name Sim extends RefCounted
## The rules of the game: movement, shooting, damage, winning and losing.
## Nothing here draws or plays sound. view.gd draws this, and main.gd listens to the signals below.

signal sound(sound_name: String)
signal hinted(hint: Dictionary)
signal player_hurt
signal lost(blame: String)
signal won

const W := 360.0        ## the play area is always 360 units wide; its height depends on the phone
const HEALTH := 3       ## the most hits a plane can ever take
const MAX_GUN := 4
const BALLOON_RANGE := 165.0   ## how close you must be to burn a guarded balloon, and how far its guns reach
const BOMBER_HP := 11
const SHIP_HP := 3
const DROP_AHEAD := 70.0       ## supplies land this far in front of the plane
const FRIENDLY_LIMIT := 3       ## bursts into your own side that end the mission
const TORPEDO_SPEED := 150.0
const DROP_REACH := 46.0       ## how near a group a parcel must land to count

const GUARD_RANGE := 125.0     ## how close attackers must get to a roaming formation before they shoot
const BOMB_AHEAD := 120.0      ## a bomb lands this far in front of the plane
const BOMB_REACH := 46.0       ## how wide its blast is
const BOMB_DAMAGE := 65
const SIDE_REACH := 120.0      ## a gunship's big gun hits this far out from its left side
const BAY_TIME := 2.4          ## seconds that a bomb leaves the bomb doors open
const HOME_REACH := 62.0       ## a bomb this close to homes damages them
const FRIENDS_LOST := 2        ## friendly planes shot down that end the mission
const LOOK_TIME := 1.2         ## seconds with a plane ahead before you know whose it is
const TANKER_BACK := 128.0     ## how far behind the tanker's middle you fly to take on fuel
const REFUEL_TIME := 3.2       ## seconds in place behind a tanker to fill up
const CELL := 90.0             ## the size of one square of the map grid
const FIX_TIME := 3.0          ## seconds after a call before the team corrects it
const MARK_REACH := 48.0       ## how near the middle of the circle a threat must be to be marked
const MARK_TIME := 0.8         ## seconds it must stay there
const DRONE_WAIT := 2.0        ## seconds a drone needs after a strike
const RUNWAY_REACH := 24.0     ## how near the middle of a runway the plane must be to land
const LAND_TIME := 1.4         ## seconds lined up over a runway before the plane is down
const LOST_LIMIT := 3          ## parts of the line that can break between two checkpoints
const BRAKE_WAIT := 2.5        ## seconds before the speed brake works again
const BRAKE_REACH := 330.0     ## how far behind you a plane is thrown off by it
const BRAKE_FUEL := 0.02       ## the part of a full tank that one use costs
const RADAR_RANGE := 165.0
const RADAR_WIDTH := 0.5       ## half the width of a radar beam, as an angle
const SAMS := 5                ## missiles fired each time the radar gets a fix
const PHOTO_TIME := 1.3        ## seconds over a target before a U-2 has its pictures
const PHOTO_AHEAD := 110.0     ## the RF-101's camera looks this far in front of the plane
const PHOTO_REACH := {"auto": 36.0, "button": 42.0}
const PHOTO_SHARP := 17.0      ## a target this near the middle of the frame makes a sharp picture
const PHOTO_WAIT := 0.7
const BAND := 0.08             ## how far from a test speed still counts, in Mach numbers
const MACH_LOW := 0.6          ## the speed with the throttle closed
const MACH_SPAN := 1.1         ## how much the throttle adds
const BAIT_RANGE := 185.0      ## a missile battery switches on its radar when you come this close
const BAIT_TIME := 0.9         ## seconds before it does
const RADAR_ON := 5.0          ## seconds it then stays on
const LOCK_TIME := 0.7         ## seconds with a plane ahead before a missile locks on
const LOCK_REACH := 74.0       ## how far to the side that plane may be
const MISSILE_WAIT := 1.3
const HOIST_TIME := 13.0       ## seconds a helicopter hovers to lift one crew out
const CHAFF_WAIT := 0.13       ## seconds between two puffs of a trail
const CHAFF_REACH := 58.0      ## how near a puff hides a bomber
const CHAFF_LASTS := 5.0       ## seconds of trail in a full load
const CHAFF_REFILL := 7.0      ## seconds to refill it
## The loads that are dropped with one press of the button.
##   ahead  how far in front of the plane it lands    fall  seconds until it lands
##   reach  how near the middle it must land          wait  seconds before the next one is ready
const CARGO := {
	"candy": {"ahead": 70.0, "fall": 1.0, "reach": 44.0, "wait": 0.8, "points": 500, "done": "Candy delivered +500", "missed": "Missed them"},
	"clearing": {"ahead": 115.0, "fall": 2.2, "reach": 46.0, "wait": 3.0, "points": 500, "done": "Landing zone open. Lead them in", "missed": "Off the mark"},
	"section": {"ahead": 105.0, "fall": 1.7, "reach": 40.0, "wait": 2.2, "points": 1000, "done": "Bridge section down safely +1000", "missed": "Lost in the snow"},
}

## The difficulty levels. Easy is the game as it was first balanced.
##   pace   how often enemies shoot      tough     how many hits enemies take
##   more   the part of the enemies added to each mission
##   drops  chance that a beaten enemy leaves a crate or repair
##   repair passing a checkpoint repairs the plane
const LEVELS: Array[Dictionary] = [
	{"name": "Easy", "pace": 1.0, "tough": 1.0, "more": 0.0, "drops": 1.0, "repair": true},
	{"name": "Medium", "pace": 1.15, "tough": 1.15, "more": 0.15, "drops": 0.5, "repair": false},
	{"name": "Hard", "pace": 1.3, "tough": 1.3, "more": 0.3, "drops": 0.25, "repair": false},
]

## The enemies that Medium and Hard send more of. Each row is counted together, so that small numbers add
## up over a mission. Targets with a fixed count, such as tanks and missile sites, aren't here.
## Two-seaters, and planes that go straight for the bombers or the helicopter, count too. But they are so
## dangerous that their share joins the next ordinary wave instead.
const MORE := [["scout", "val", "diver", "twoseater", "transport"], ["mig"], ["nest", "flak"], ["destroyer"], ["burst", "sam"], ["radar"], ["storm"], ["t72", "spg"], ["technical"]]

## Feel settings. The sliders on the pause screen change these while you play.
const DEFAULTS := {"handling": 1.25, "fire": 9.0, "shots": 1.0, "tough": 1.0}


class Player:
	var x := W / 2
	var y := 0.0
	var last_x := NAN
	var bank := 0.0
	var hp := HEALTH
	var gun := 1
	var safe := 1.5     ## seconds left during which nothing can hurt the plane
	var cool := 0.0
	var muzzle := 0.0
	var low := 0.0      ## 0 at normal height, 1 at treetop height
	var rear_cool := 0.0
	var ammo := 0
	var steady := 0.0   ## how well a torpedo run is lined up, 0 to 1
	var steady_x := 0.0
	var aim := 0.0      ## where the turrets point: 0 is ahead, clockwise
	var bomb_wait := 0.0
	var rearm := 0.0    ## progress of a landing, 0 to 1
	var fuel := 1.0
	var brake := 0.0    ## seconds left with the speed brake out
	var outside := 0.0  ## seconds spent outside the corridor
	var spotted := 0.0  ## how close the radar is to a fix on the plane, 0 to 1
	var in_beam := false
	var speed := 0.2    ## the throttle, 0 to 1
	var heat := 0.0     ## how hot the engines are, 0 to 1
	var lock := 0.0     ## how close a missile is to locking on, 0 to 1
	var prey: Foe       ## what it is locking on to
	var chaff := 1.0    ## how much chaff is left, 0 to 1
	var turn := 0.0     ## which way a circling gunship is heading
	var open := 0.0     ## seconds until the bomb doors close
	var pull := 0.0     ## seconds left of engine trouble
	var pull_way := 1.0 ## which way it drags the plane

class Foe:
	var type := ""
	var move := ""
	var i := 0
	var hp := 1
	var max_hp := 1
	var r := 0.0
	var ground := false
	var age := 0.0
	var x := 0.0
	var y := -34.0
	var x0 := 0.0
	var ang := PI
	var cool := 0.0
	var flash := 0.0
	var wait := 0.0     ## a diving scout's pause before it drops
	var look := 0.0
	var dx := 0.0
	var dy := 0.0
	var volleys := 0
	var squad: Squad
	var guarded := false   ## a balloon ringed by ground guns
	var heat := 0.0        ## how angry those guns are, 0 to 1
	var near := false      ## the player is inside a guarded balloon's ring
	var at_bombers := false
	var paired := false
	var left := 0.0        ## seconds until a tank breaks through the troops below it
	var full := 0.0
	var friend := false    ## it is on your side
	var known := 0.0       ## how sure you are whose plane it is, 0 to 1
	var seek := false      ## it fires guided missiles
	var called := false    ## the ground team has asked for a strike on it
	var fix := false       ## the team is about to correct that call
	var gone := false

class Shot:
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var by := ""
	var at_bombers := false
	var gone := false

## A guided missile. It flies at the enemy it was fired at, or at you if there is none.
class Seeker:
	var x := 0.0
	var y := 0.0
	var ang := 0.0
	var speed := 165.0
	var turn := 1.25    ## how fast it can turn; you can turn faster
	var left := 4.2     ## seconds of fuel
	var ours := false
	var mark: Foe
	var gone := false

## A helicopter that follows you to a landing zone
class Helo:
	var x := 0.0
	var y := 0.0
	var side := 0.0
	var gone := false
	var down: Pocket    ## where it has landed

## A drone that flies beside you until you send it at something
class Drone:
	var x := W / 2
	var y := 0.0
	var side := 1.0
	var ang := 0.0
	var wait := 0.0
	var mark: Foe

class Shell:
	var x := 0.0
	var y := 0.0
	var by := "flak"
	var on_ground := false   ## a falling bomb, which moves with the ground
	var left := 1.25
	var full := 1.25
	var r := 42.0
	var gone := false

class Drop:
	var x := 0.0
	var y := 0.0
	var age := 0.0
	var kind := ""
	var gone := false

class Squad:
	var x := 0.0
	var y := 0.0
	var free := false
	var age := 0.0
	var foe: Foe
	var wreck := false
	var gone := false

## A cut-off group of soldiers waiting for supplies
class Pocket:
	var x := 0.0
	var y := -50.0
	var seen := false
	var shown := 0.0
	var age := 0.0
	var fed := false
	var pic := ""       ## the picture of a target for the cameras
	var landed := false ## helicopters are down here
	var film := 0.0     ## how much of it has been photographed, 0 to 1
	var gone := false

class Parcel:
	var x := 0.0
	var y := 0.0
	var fall := 1.0     ## seconds until it lands
	var landed := false
	var full := 1.0
	var drift := 0.0    ## how far the wind carries it on the way down
	var gone := false

class Wingman:
	var x := W / 2 + 46.0
	var y := 0.0
	var bank := 0.0
	var side := 1.0
	var cool := 0.0
	var target: Foe

## A friendly ship that dive bombers go after
class Ship:
	var x := 0.0
	var y := -110.0
	var hp := SHIP_HP
	var flash := 0.0
	var gone := false

## A grass strip where the plane can rearm
class Strip:
	var x := 0.0
	var y := -170.0
	var used := false
	var runway := false ## a Berlin runway, where lining up is enough to land
	var gone := false

class Carrier:
	var x := 0.0
	var y := -140.0
	var x0 := 0.0
	var age := 0.0
	var cool := 2.5
	var turning := 0.0   ## seconds since a good run made it turn away
	var way := 1.0
	var gone := false

class Torpedo:
	var x := 0.0
	var y := 0.0
	var gone := false

## Something with no rules of its own that is only there to be seen or aimed at:
## "river" under a bridge, "friend" for a friendly plane passing by, or "fog"
class Extra:
	var kind := ""
	var pic := ""
	var x := 0.0
	var y := 0.0
	var age := 0.0
	var leave := 0.0    ## when a friend turns away
	var way := 0.0      ## which way it turns: -1 left, 1 right, 0 straight on ahead
	var size := 1.0
	var film := 0.0     ## how full your tank is behind a tanker, 0 to 1
	var foe: Foe        ## the bridge over a river
	var gone := false

## A bomb on its way down
class Bomb:
	var x := 0.0
	var y := 0.0
	var left := 0.6     ## seconds until it lands
	var full := 0.6
	var gone := false

class Bomber:
	var x := 0.0
	var y := 0.0
	var x0 := 0.0
	var back := 0.0     ## distance up from the bottom of the screen
	var hp := BOMBER_HP
	var cool := 0.0
	var flash := 0.0
	var gone := false

class Fx:
	var kind := ""
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var r := 6.0
	var age := 0.0
	var life := 0.5
	var text := ""
	var big := false


var mission: Mission
var tune := DEFAULTS.duplicate()
var level := LEVELS[0]:  ## the difficulty being flown
	set(to):
		level = to
		_reinforce()
var extra: Array[int] = []  ## for each wave, how many enemies this difficulty adds
var height := 640.0
var clear_top := 140.0  ## how far down the score and the messages under it reach
var calm := false       ## true when the phone asks for less motion: no shaking or freezing
var steer := Vector2.ZERO
var action := false     ## the extra button is being held
var tries := 0          ## how many times in a row the player was shot down
var hurt_by := {}

var p: Player
var time := 0.0
var scroll := 0.0
var score := 0
var freed := 0
var hits := 0
var checkpoint := 0
var saved := {}
var foes: Array[Foe] = []
var shots: Array[Shot] = []
var fire: Array[Shot] = []
var shells: Array[Shell] = []
var drops: Array[Drop] = []
var squads: Array[Squad] = []
var fx: Array[Fx] = []
var pockets: Array[Pocket] = []
var parcels: Array[Parcel] = []
var bombers: Array[Bomber] = []
var ships: Array[Ship] = []
var strips: Array[Strip] = []
var torpedoes: Array[Torpedo] = []
var extras: Array[Extra] = []
var bombs: Array[Bomb] = []
var loads := 0          ## landings made with a full load
var held := 0           ## parts of the line that were saved
var broken := 0         ## parts of the line lost since the last checkpoint
var downed := 0         ## MiGs shot down
var sharp := 0          ## pictures with the target in the middle
var tests := 0          ## test speeds held long enough
var overheats := 0
var sites := 0          ## missile batteries destroyed
var guns_out := 0       ## guns and strongpoints a gunship has destroyed
var stopped := 0        ## missile launchers destroyed in time
var fleet: Array[Drone] = []
var tanker: Extra       ## the tanker that is waiting for you
var landings := 0       ## landing zones with helicopters down
var seekers: Array[Seeker] = []
var helos: Array[Helo] = []
var hover := 0.0        ## 0 while flying on, 1 while stopped over a crew
var danger := 0.0       ## seconds of missile fire at the bombers still to come
var test := {}          ## the test speed being flown: mach, secs and how much is done
var targets := 0        ## bridges and strongpoints destroyed
var stick := Vector2.ZERO   ## how the aiming stick is pushed
var center := Vector2.ZERO  ## the middle of a roaming formation
var carrier: Carrier
var wingman: Wingman
var ships_safe := 0     ## ships that got through
var runs := 0           ## good torpedo runs
var friendly := 0       ## bursts that hit your own side
var friendly_wait := 0.0
var strip_wait := 0.0
var failed := ""        ## why the mission failed, if it wasn't the plane being shot down
var balloons := 0       ## guarded balloons burned
var supplied := 0       ## groups that got their supplies
var wasted := 0         ## parcels that reached nobody
var passes := 0         ## extra passes needed at balloons
var ground_speed := 0.0
var elapsed := 0.0      ## like time, but it keeps running while a gate holds the mission
var detour := 0.0       ## extra ground covered while a gate held the mission
var gate := {}          ## the wave that must be dealt with before the mission goes on
var gate_target: RefCounted
var gate_wait := 0.0
var queue: Array[Dictionary] = []
var owed := {}          ## fractions of a hit point still to be handed out, by type of enemy
var next_wave := 0
var next_hint := 0
var shake := 0.0
var freeze := 0.0
var note := ""             ## added to the text on the winning screen
var won_for := 0.0      ## seconds since the ace went down, 0 while the fight is on
var dead_for := 0.0     ## seconds since the player was shot down, 0 while flying


func _init(m: Mission) -> void:
	mission = m
	_reinforce()
	reset()


## Work out which waves get another enemy. The extra ones are spread evenly over the mission.
func _reinforce() -> void:
	extra.clear()
	var sent := {}
	var added := {}
	for w in mission.waves:
		var row := MORE.find_custom(func(types: Array) -> bool: return w.type in types)
		if row < 0 or w.get("gate", false) or w.get("guarded", false) or w.get("friend", false):
			extra.append(0)
			continue
		sent[row] = sent.get(row, 0) + w.get("n", 1)
		var due := 0 if w.type == "twoseater" or w.get("move", "") in ["raid", "tail", "hunt"] else roundi(sent[row] * level.more) - int(added.get(row, 0))
		added[row] = added.get(row, 0) + due
		extra.append(due)


## Start from the beginning, forgetting earlier attempts.
func start_over() -> void:
	tries = 0
	hurt_by = {}
	reset()


## Try again from the last checkpoint. Hits still count toward the medal.
func retry() -> void:
	var keep := saved.duplicate()
	keep.hits = hits
	hurt_by = {}
	reset(checkpoint, keep)


## A second chance: fly on from right here with a full repair, and a few seconds in which nothing can hurt you.
func fly_on() -> void:
	dead_for = 0.0
	hurt_by = {}
	fire.clear()
	shells.clear()
	seekers = seekers.filter(func(m: Seeker) -> bool: return m.ours)
	p.hp = HEALTH
	p.heat = 0.0
	p.safe = 4.0


func reset(cp := 0, keep := {}) -> void:
	checkpoint = cp
	time = mission.checkpoints[cp]
	elapsed = time
	detour = keep.get("detour", 0.0)
	scroll = time * mission.scroll + detour
	balloons = keep.get("balloons", 0)
	supplied = keep.get("supplied", 0)
	wasted = keep.get("wasted", 0)
	passes = keep.get("passes", 0)
	ships_safe = keep.get("ships_safe", 0)
	runs = keep.get("runs", 0)
	targets = keep.get("targets", 0)
	loads = keep.get("loads", 0)
	held = keep.get("held", 0)
	downed = keep.get("downed", 0)
	sharp = keep.get("sharp", 0)
	tests = keep.get("tests", 0)
	overheats = keep.get("overheats", 0)
	sites = keep.get("sites", 0)
	landings = keep.get("landings", 0)
	guns_out = keep.get("guns_out", 0)
	stopped = keep.get("stopped", 0)
	fleet.clear()
	for i in mission.drones:
		var d := Drone.new()
		d.side = i * 2.0 - 1.0
		d.x = W / 2 + d.side * 46.0
		d.y = height * mission.start_y + 20.0
		fleet.append(d)
	tanker = null
	danger = 0.0
	hover = 0.0
	test = {}
	broken = 0
	stick = Vector2.ZERO
	center = Vector2(W / 2, height * 0.5)
	friendly = keep.get("friendly", 0)
	failed = ""
	carrier = null
	strip_wait = 0.0
	score = keep.get("score", 0)
	freed = keep.get("freed", 0)
	hits = keep.get("hits", 0)
	p = Player.new()
	p.y = height * mission.start_y
	p.gun = keep.get("gun", 1)
	p.ammo = mission.ammo
	if mission.fuel and cp > 0:   # always enough to finish, with some to spare for the speed brake
		p.fuel = minf(1.0, maxf(keep.get("fuel", 1.0), fuel_need() + 0.2))
	for list: Array in [foes, shots, fire, shells, drops, squads, fx, queue, pockets, parcels, bombers, ships, strips, torpedoes, extras, bombs, seekers, helos]:
		list.clear()
	shake = 0.0
	freeze = 0.0
	won_for = 0.0
	dead_for = 0.0
	action = false
	gate = {}
	gate_target = null
	owed = {}
	wingman = null
	if mission.wingman:
		wingman = Wingman.new()
		wingman.y = p.y + 26.0
	var fleet: Array = keep.get("bombers", mission.formation.map(func(_at: Vector2) -> int: return 1) if mission.bombers else [])
	for i in fleet.size():
		var b := Bomber.new()
		b.x0 = 180.0 + mission.formation[i].x
		b.back = mission.formation[i].y
		b.x = b.x0
		b.y = height - b.back
		b.gone = fleet[i] == 0
		bombers.append(b)
	next_wave = mission.waves.filter(func(w: Dictionary) -> bool: return w.t < time).size()
	next_hint = mission.hints.filter(func(h: Dictionary) -> bool: return h.t < time).size()
	_save()


func _save() -> void:
	saved = {"score": score, "freed": freed, "hits": hits, "gun": p.gun, "detour": detour, "balloons": balloons,
		"supplied": supplied, "wasted": wasted, "passes": passes, "ships_safe": ships_safe,
		"runs": runs, "friendly": friendly, "targets": targets, "loads": loads, "held": held, "downed": downed, "fuel": p.fuel, "sharp": sharp, "tests": tests, "overheats": overheats, "sites": sites, "landings": landings, "guns_out": guns_out, "stopped": stopped, "bombers": bombers.map(func(b: Bomber) -> int: return 0 if b.gone else 1)}


## Move the plane by a finger's movement on the screen.
func drag(by: Vector2) -> void:
	if dead_for > 0.0:
		return
	var k: float = tune.handling * mission.handling * _stiff()
	_place(p.x + by.x * k, p.y + by.y * k)


## The faster a plane with a throttle goes, the heavier it is to steer.
func _stiff() -> float:
	return lerpf(1.1, 0.5, p.speed) if mission.throttle else 1.0


func _place(x: float, y: float) -> void:
	p.x = clampf(x, 18.0, W - 18.0)
	p.y = clampf(y, 70.0, minf(height * mission.floor_y, height - 34.0))


## The extra button was pressed or let go. What it does depends on the plane.
func press(down: bool) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		action = false
		return
	if mission.grid and down and not action:
		_call_back()
	elif mission.bombs and down and not action:
		_drop_bomb()
	if mission.drones and down and not action:
		_send_drone()
	if mission.cargo and down and not action:
		_drop_cargo()
	if mission.brakes and down and not action:
		_brake()
	if mission.missiles and down and not action:
		_fire_missile()
	if mission.camera == "button" and down and not action:
		_photograph()
	if mission.torpedoes and action and not down:
		if p.steady >= 1.0 and carrier and carrier.turning == 0.0:
			_launch()
		else:
			_say(p.x, p.y - 40.0, "Hold until the lines meet" if carrier else "Wait for a carrier", -10, 1.0, true)
	if mission.supplies:
		if action and not down:
			if p.low > 0.6:
				_drop_parcel()
			else:
				_say(p.x, p.y - 40.0, "Hold longer to fly low", -10, 1.0, true)
	action = down and mission.action != ""


## Point the turrets. The stick works in any direction, and the guns keep firing that way when it is let go.
func aim(way: Vector2) -> void:
	stick = way
	if way != Vector2.ZERO:
		p.aim = way.angle() + PI / 2.0


## Send the wingman after the enemy at this spot. Returns false if there is none.
func order(x: float, y: float) -> bool:
	if wingman == null or dead_for > 0.0 or won_for > 0.0:
		return false
	var best: Foe = null
	var reach := 46.0
	for f in foes:
		var d := Vector2(f.x - x, f.y - y).length()
		if not f.gone and f.y > -10.0 and d < reach + f.r * 0.5:
			reach = d - f.r * 0.5
			best = f
	if best == null:
		return false
	wingman.target = best
	sound.emit("order")
	return true


## How far along the mission's own goal is: [done, total]
func progress() -> Array[int]:
	match mission.goal:
		"balloons":
			return [balloons, mission.count("balloon")]
		"supplies":
			return [supplied, mission.count("pocket")]
		"ships":
			return [ships_safe, mission.count("ship")]
		"runs":
			return [runs, mission.count("carrier")]
		"bombers":
			return [bombers.filter(func(b: Bomber) -> bool: return not b.gone).size(), mission.formation.size()]
		"targets":
			return [targets, mission.count("bunker") + mission.count("bridge") + mission.count("command")]
		"calls":
			return [targets, mission.waves.filter(func(w: Dictionary) -> bool: return w.get("call", false)).size()]
		"loads":
			return [loads, mission.count("runway")]
		"line":
			return [held, mission.count("tank")]
		"photos":
			return [supplied, mission.count("site")]
		"sites":
			return [sites, mission.count("samsite")]
		"guns":
			return [guns_out, total("nest") + total("flak") + mission.count("bunker")]
		"scuds":
			return [stopped, mission.count("scud")]
		"landings":
			return [landings, mission.count("pocket")]
		"tests":
			return [tests, mission.count("test")]
		"migs":
			return [downed, total("mig")]
	return [freed, mission.count("nest")]


## How many enemies of one kind this difficulty sends
func total(type: String) -> int:
	var n := mission.total(type)
	for i in extra.size():
		if mission.waves[i].type == type:
			n += extra[i]
	return n


# ---- One tick of the game (1/60 second)

func step(dt: float) -> void:
	if freeze > 0.0:
		freeze -= dt
		return
	elapsed += dt
	ground_speed = mission.scroll * (1.0 - (0.65 if p.rearm > 0.0 else 0.45) * p.low) * (0.6 if p.brake > 0.0 else 1.0) * (1.0 + 2.4 * p.speed if mission.throttle else 1.0)
	if mission.hoist:
		ground_speed *= 1.0 - hover
	scroll += ground_speed * dt
	if gate.is_empty():
		time += dt
	detour = scroll - time * mission.scroll
	shake *= 0.88
	p.safe -= dt
	_checkpoints()
	while next_wave < mission.waves.size() and mission.waves[next_wave].t <= time:
		var w := mission.waves[next_wave]
		if extra[next_wave] > 0:
			w = w.duplicate()
			w.base = w.get("n", 1)
			w.n = w.base + extra[next_wave]
			w.gap = maxf(w.get("gap", 0.0), 0.0 if w.get("move", "") in ["vee", "raid", "tail"] else 0.6)
		next_wave += 1
		if w.type == "end":
			won_for = 0.01
			fire.clear()
			continue
		for i: int in w.get("n", 1):
			queue.append({"at": elapsed + w.get("gap", 0.0) * i, "i": i, "wave": w})
	var due := queue.filter(func(q: Dictionary) -> bool: return q.at <= elapsed)
	queue = queue.filter(func(q: Dictionary) -> bool: return q.at > elapsed)
	for q: Dictionary in due:
		_make(q.wave, q.i)
	if next_hint < mission.hints.size() and time >= mission.hints[next_hint].t:
		next_hint += 1
		hinted.emit(mission.hints[next_hint - 1])

	_step_gate(dt)
	if dead_for == 0.0:
		_fly(dt)
	if wingman:
		_step_wingman(dt)
	_step_bombers(dt)
	_step_supplies(dt)
	_step_ships(dt)
	_step_strips(dt)
	_step_carrier(dt)
	_step_extras(dt)
	_step_bombs(dt)
	if mission.grid:
		_step_call(dt)
	if mission.share:
		_step_marks(dt)
	_step_drones(dt)
	_step_seekers(dt)
	_step_helos(dt)
	_step_foes(dt)
	_step_shots(dt)
	_step_fire(dt)
	_step_shells(dt)
	_step_drops(dt)
	for s in squads:
		s.y += ground_speed * dt
		if s.free:
			s.age += dt
			s.y -= minf(1.0, s.age * 2.0) * 88.0 * dt
	for e in fx:
		e.age += dt
		e.x += e.vx * dt
		e.y += e.vy * dt
	_tidy()

	if dead_for > 0.0:
		dead_for += dt
		if dead_for > 1.3:
			tries += 1
			lost.emit(_worst())
	if won_for > 0.0:
		won_for += dt
		if won_for > 2.6:
			won.emit()


func _checkpoints() -> void:
	for i in mission.checkpoints.size():
		if i > checkpoint and time >= mission.checkpoints[i] and dead_for == 0.0:
			checkpoint = i
			broken = 0
			if level.repair:
				p.hp = HEALTH
			_save()
			_say(W / 2, height * 0.3, "Checkpoint, plane repaired" if level.repair else "Checkpoint", 0.0, 1.6, true)


func _fly(dt: float) -> void:
	var before := p.x
	if mission.orbit:
		_circle(dt)
	if steer != Vector2.ZERO:
		var speed: float = (0.71 if steer.x != 0.0 and steer.y != 0.0 else 1.0) * 190.0 * tune.handling * mission.handling * _stiff() * dt
		_place(p.x + signf(steer.x) * speed, p.y + signf(steer.y) * speed)
	if mission.wind:   # the same wind that carries the load pushes the plane
		_place(p.x + gust() * 0.45 * dt, p.y)
	if is_nan(p.last_x):
		p.last_x = before
	p.bank += (clampf((p.x - p.last_x) / dt / 260.0, -1.0, 1.0) - p.bank) * minf(1.0, dt * 10.0)
	p.last_x = p.x
	p.cool -= dt
	if p.cool <= 0.0 and _may_fire():
		p.ammo -= 1 if mission.ammo else 0
		if mission.ammo and p.ammo == 0:
			_say(p.x, p.y - 40.0, "Out of ammunition. Land to rearm", -8, 2.2, true)
		p.cool = 1.0 / tune.fire
		p.muzzle = 0.05
		sound.emit("gun")
		_shoot(-4, 0)
		_shoot(4, 0)
		if p.gun > 1:
			_shoot(-7, -0.1)
			_shoot(7, 0.1)
		if p.gun > 2:
			_shoot(-10, -0.21)
			_shoot(10, 0.21)
		if p.gun > 3:
			_shoot(-14, 0)
			_shoot(14, 0)
	p.muzzle -= dt
	p.low = move_toward(p.low, 1.0 if action and (mission.supplies or mission.ammo) or p.rearm > 0.0 and mission.goal == "loads" else 0.0, dt * 2.5)
	if mission.torpedoes:
		_line_up(before, dt)
	if mission.rear_gunner:
		_rear_gun(dt)
	p.bomb_wait -= dt
	p.brake -= dt
	p.open -= dt
	if mission.radar:
		_step_radar(dt)
	if mission.throttle:
		_step_throttle(dt)
	if mission.missiles in ["sparrow", "maverick"]:
		_lock_on(dt)
	if mission.chaff:
		_lay_chaff(dt)
	if mission.corridor:
		_keep_inside(dt)
	if mission.fuel and won_for == 0.0 and tanker == null:
		p.fuel = maxf(0.0, p.fuel - dt / mission.fuel)
		if p.fuel <= 0.0:
			_fail("You ran out of fuel." + (" The speed brake burns extra, so save it for a MiG that is right behind you." if mission.brakes else ""))
	if p.hp <= 1 and randf() < 0.3:
		_puff(p.x, p.y, "smoke", 0, 70, 5, 0.6)


## The part of a full tank needed to get home, or to the next tanker
func fuel_need() -> float:
	var until: float = mission.waves[-1].t
	for w in mission.waves:
		if w.type == "tanker" and w.t > time:
			until = w.t + 8.0
			break
	return maxf(0.0, (until - time) / mission.fuel)


## The middle of the airfield that a gunship circles
func field() -> Vector2:
	return Vector2(W / 2, height * 0.46)


## A gunship keeps its left side toward the airfield, and drifts around it by itself.
func _circle(dt: float) -> void:
	var out := Vector2(p.x, p.y) - field()
	if out.length() > 12.0:
		p.turn += angle_difference(p.turn, out.angle()) * minf(1.0, dt * 6.0)
	var go := Vector2.UP.rotated(p.turn) * 22.0 * dt
	_place(p.x + go.x, p.y + go.y)
	p.aim = p.turn - PI / 2.0


## Where a bomb, or a gunship's big gun, would hit
func bomb_mark() -> Vector2:
	if mission.orbit:
		return Vector2(p.x, p.y) + Vector2.LEFT.rotated(p.turn) * SIDE_REACH
	return Vector2(p.x, p.y - BOMB_AHEAD)


func _may_fire() -> bool:
	if won_for > 0.0 or mission.unarmed or mission.identify or (mission.hold_fire and not action):
		return false
	if mission.ammo == 0:
		return true
	if p.ammo <= 0 or p.low > 0.3:
		return false
	for f in foes:
		if not f.gone and f.y > -12.0 and f.y < p.y - 20.0 and absf(f.x - p.x) < f.r + 12.0:
			return true
	return false


func _shoot(x: float, a: float) -> void:
	var s := Shot.new()
	a += p.aim
	var from := Vector2(x, -24.0).rotated(p.aim)
	s.x = p.x + from.x
	s.y = p.y + from.y
	s.vx = sin(a) * 520.0
	s.vy = -cos(a) * 520.0
	shots.append(s)


## The DH-4's second crewman shoots at enemies beside and behind the plane.
func _rear_gun(dt: float) -> void:
	p.rear_cool -= dt
	if p.rear_cool > 0.0 or won_for > 0.0:
		return
	for f in foes:
		if not f.gone and not f.ground and f.y > p.y - 70.0 and _near(f.x, f.y, p.x, p.y, 200.0):
			var a := atan2(f.y - p.y - 14.0, f.x - p.x)
			var s := Shot.new()
			s.x = p.x
			s.y = p.y + 14.0
			s.vx = cos(a) * 440.0
			s.vy = sin(a) * 440.0
			shots.append(s)
			p.rear_cool = 0.16
			return


func _step_foes(dt: float) -> void:
	for f in foes:
		_move(f, dt)
		var passing := f.type == "mig" and f.wait > 0.0 and f.y > p.y - 70.0   # it is going by, not into you
		if not f.ground and not f.friend and not passing and dead_for == 0.0 and _near(f.x, f.y, p.x, p.y, f.r + 5.0):
			_hurt("ram")
			if f.type in ["scout", "diver"] and not mission.unarmed and p.safe > 1.5 and not f.gone:
				_kill(f)


func _step_shots(dt: float) -> void:
	for b in shots:
		b.x += b.vx * dt
		b.y += b.vy * dt
		for f in foes:
			if f.gone or f.y <= -12.0:
				continue
			var hit: bool
			if f.type == "balloon":
				hit = absf(f.x - b.x) < 27.0 and absf(f.y - b.y) < 54.0
			elif f.type == "destroyer":
				hit = absf(f.x - b.x) < 17.0 and absf(f.y - b.y) < 70.0
			else:
				hit = _near(f.x, f.y, b.x, b.y, f.r + 3.0)
			if hit:
				b.gone = true
				if f.guarded and not f.near:   # fire bullets only work up close
					_puff(b.x, b.y, "smoke", 0, 30, 3, 0.2)
					break
				if Enemies.KIND[f.type].get("armored", false):   # bullets bounce off
					_puff(b.x, b.y, "spark", (randf() - 0.5) * 160.0, 90, 6, 0.15)
					break
				f.hp -= 1
				f.flash = 0.05
				sound.emit("hit")
				_puff(b.x, b.y, "spark", (randf() - 0.5) * 120.0, 60, 6, 0.15)
				if f.hp <= 0:
					_kill(f)
				break
		if mission.careful and not b.gone:
			_check_friendly(b)


func _step_fire(dt: float) -> void:
	for b in fire:
		b.x += b.vx * dt
		b.y += b.vy * dt
		if _near(b.x, b.y, p.x, p.y, 11.0):
			if p.safe <= 0.0:
				b.gone = true
			_hurt(b.by)
		elif b.at_bombers:
			for a in bombers:
				if not a.gone and _near(b.x, b.y, a.x, a.y, 20.0):
					b.gone = true
					_hit_bomber(a, 1)
					break


func _step_shells(dt: float) -> void:
	for s in shells:
		s.left -= dt
		if s.on_ground:
			s.y += ground_speed * dt
		if s.left <= 0.0:
			s.gone = true
			_boom(s.x, s.y, 1.3)
			if _near(s.x, s.y, p.x, p.y, s.r):
				_hurt(s.by)
			for a in ships:
				if s.on_ground and a.hp > 0 and absf(a.x - s.x) < 40.0 and absf(a.y - s.y) < 100.0:
					_hit_ship(a)
			for a in bombers:
				if s.by != "decoy" and not a.gone and _near(s.x, s.y, a.x, a.y, s.r):
					_hit_bomber(a, 3)


func _step_drops(dt: float) -> void:
	for d in drops:
		d.age += dt
		d.y += 62.0 * dt
		if dead_for == 0.0 and _near(d.x, d.y, p.x, p.y, 32.0):
			d.gone = true
			sound.emit("good")
			if d.kind == "crate":
				p.gun = mini(MAX_GUN, p.gun + 1)
			else:
				p.hp = mini(HEALTH, p.hp + 1)
			_say(d.x, d.y, "Wider fire" if d.kind == "crate" else "Repaired", -25, 1.0, true)


## A burst that strikes your own side. Several bullets close together count once.
func _check_friendly(b: Shot) -> void:
	for s in squads:
		if s.wreck or s.free or s.y < -10.0 or not _near(b.x, b.y, s.x, s.y + 5.0, 24.0):
			continue
		b.gone = true
		if friendly_wait <= elapsed and dead_for == 0.0 and won_for == 0.0:
			friendly_wait = elapsed + 0.7
			friendly += 1
			sound.emit("hurt")
			player_hurt.emit()
			_say(s.x, s.y - 26.0, "Those are our Marines! %d of %d" % [friendly, FRIENDLY_LIMIT], -12, 1.6, true)
			if friendly >= FRIENDLY_LIMIT:
				_fail("Your guns hit the Marines' own line. Let go of FIRE whenever they are in front of you.")
		return


func _fail(why: String) -> void:
	if dead_for == 0.0 and won_for == 0.0:
		failed = why
		dead_for = 0.01


func _step_ships(dt: float) -> void:
	for a in ships:
		a.y += ground_speed * dt
		a.flash = maxf(0.0, a.flash - dt)
		if a.hp < SHIP_HP and randf() < (0.5 if a.hp <= 0 else 0.15):
			_puff(a.x + (randf() - 0.5) * 20.0, a.y + (randf() - 0.5) * 60.0, "smoke", 8, 20, 7, 0.9)
		if a.y > height + 100.0:
			a.gone = true
			if a.hp > 0:
				ships_safe += 1
				score += 1000
				_say(a.x, height - 50.0, "Ship safe +1000", -20, 1.4, true)
	ships = ships.filter(func(a: Ship) -> bool: return not a.gone)


func _hit_ship(a: Ship) -> void:
	a.hp -= 1
	a.flash = 0.1
	if a.hp == 0:
		_say(a.x, a.y - 20.0, "Ship on fire", -14, 1.6, true)


## Hold LAND over a grass strip to touch down, rearm and patch up the plane.
func _step_strips(dt: float) -> void:
	if mission.goal == "loads":
		_step_runways(dt)
		return
	if mission.ammo == 0:
		return
	var over: Strip = null
	for s in strips:
		s.y += ground_speed * dt
		if not s.used and absf(p.x - s.x) < 40.0 and absf(p.y - s.y) < 155.0:
			over = s
	strips = strips.filter(func(s: Strip) -> bool: return s.y < height + 180.0)
	if over and p.low > 0.9 and dead_for == 0.0:
		p.rearm += dt / 1.1
		if p.rearm >= 1.0:
			over.used = true
			p.ammo = mission.ammo
			p.hp = mini(HEALTH, p.hp + 1)
			sound.emit("good")
			_say(p.x, p.y - 40.0, "Rearmed and repaired", -20, 1.5, true)
	if over == null or over.used or p.low < 0.5:
		p.rearm = 0.0
	# Never leave a pilot with empty guns and nowhere to land
	if p.ammo <= 0 and strips.all(func(s: Strip) -> bool: return s.used or s.y > p.y):
		strip_wait += dt
		if strip_wait > 2.0:
			strip_wait = 0.0
			_make({"type": "strip", "x": 84.0}, 0)


## Stay over the middle of a runway for a moment to land. There is one try at each.
func _step_runways(dt: float) -> void:
	var over: Strip = null
	for s in strips:
		s.y += ground_speed * dt
		if s.y >= height + 180.0:
			s.gone = true
		if s.used:
			continue
		if absf(p.x - s.x) < RUNWAY_REACH and absf(p.y - s.y) < 150.0:
			over = s
		elif s.y > p.y + 170.0:
			s.used = true
			_say(W / 2, height * 0.3, "Missed the runway. No second tries", 0, 1.8, true)
	strips = strips.filter(func(s: Strip) -> bool: return not s.gone)
	if over == null or dead_for > 0.0:
		p.rearm = 0.0
		return
	p.rearm += dt / LAND_TIME
	if p.rearm >= 1.0:
		p.rearm = 0.0
		over.used = true
		over.gone = false
		loads += 1
		score += 1000
		p.hp = mini(HEALTH, p.hp + 1)
		sound.emit("good")
		_say(p.x, p.y - 44.0, "10 tons delivered +1000", -20, 1.6, true)


## The middle of the air corridor at one height on the screen
func corridor(y: float) -> float:
	return 180.0 + 44.0 * sin((scroll + height - y) / 1700.0 * TAU)


## Outside the corridor, guns on the ground open up after a moment.
func _keep_inside(dt: float) -> void:
	if absf(p.x - corridor(p.y)) < mission.corridor or won_for > 0.0:
		p.outside = 0.0
		return
	if p.outside == 0.0:
		_say(p.x, p.y - 44.0, "Back into the corridor!", -10, 1.2, true)
	p.outside += dt
	if p.outside > 1.0:
		p.outside = 0.01
		_make({"type": "burst"}, 0)


## A torpedo run is lined up by holding the button and not moving sideways. Moving up and down is fine.
func _line_up(before: float, dt: float) -> void:
	if not action or carrier == null or carrier.turning > 0.0 or carrier.y < 0.0:
		p.steady = 0.0
	elif absf(p.x - before) / dt < 45.0 and absf(p.x - p.steady_x) < 7.0:
		p.steady = minf(1.0, p.steady + dt / 1.8)
	else:
		p.steady = maxf(0.0, p.steady - 0.25)
		p.steady_x = p.x


func _launch() -> void:
	var t := Torpedo.new()
	t.x = p.x
	t.y = p.y - 20.0
	torpedoes.append(t)
	p.steady = 0.0
	sound.emit("drop")


func _step_carrier(dt: float) -> void:
	for t in torpedoes:
		t.y -= TORPEDO_SPEED * dt
		if randf() < 0.6:
			_puff(t.x + (randf() - 0.5) * 4.0, t.y + 18.0, "foam", 0, ground_speed, 3, 0.9)
		if carrier and carrier.turning == 0.0 and t.y < carrier.y + 118.0:
			t.gone = true
			if absf(t.x - carrier.x) < 36.0:
				carrier.turning = 0.01
				carrier.way = 1.0 if t.x < carrier.x else -1.0
				runs += 1
				score += 2000
				sound.emit("good")
				_say(carrier.x, carrier.y + 60.0, "She has to turn away! +2000", -14, 1.9, true)
			else:
				wasted += 1
				_say(t.x, t.y, "Wide. Aim ahead of her", -10, 1.6, true)
	torpedoes = torpedoes.filter(func(t: Torpedo) -> bool: return not t.gone and t.y > -30.0)
	var c := carrier
	if c == null:
		return
	c.age += dt
	if c.turning > 0.0:
		c.turning += dt
		c.x += c.way * minf(1.0, c.turning) * 95.0 * dt
		c.y -= 14.0 * dt
		if c.x < -160.0 or c.x > W + 160.0:
			c.gone = true
			carrier = null
		return
	c.y += (height * 0.17 - c.y) * minf(1.0, dt * 0.9)
	c.x = c.x0 + sin(c.age * 0.42) * 74.0
	c.cool -= dt * mission.pace * level.pace
	if c.cool <= 0.0 and dead_for == 0.0:
		c.cool = 1.25
		var gun := Foe.new()   # the guns fire from different places along the deck
		gun.type = "carrier"
		gun.x = c.x + (32.0 if randf() < 0.5 else -32.0)
		gun.y = c.y + randf_range(-60.0, 100.0)
		for spread: float in [-0.17, 0.17]:
			_aim(gun, spread, 118.0)


## The wingman flies beside you until you name a target, then hunts it until it is gone.
func _step_wingman(dt: float) -> void:
	var g := wingman
	if g.target and (g.target.gone or g.target.y > height - 60.0 or not foes.has(g.target)):
		g.target = null
	if p.x < 70.0:
		g.side = 1.0
	elif p.x > W - 70.0:
		g.side = -1.0
	var to := Vector2(p.x + g.side * 48.0, p.y + 26.0)
	if g.target:
		to = Vector2(g.target.x, clampf(g.target.y + 120.0, 110.0, height - 60.0))
	var before := g.x
	var go := (Vector2(to.x - g.x, to.y - g.y) * 6.0).limit_length(330.0)
	g.x = clampf(g.x + go.x * dt, 18.0, W - 18.0)
	g.y += go.y * dt
	g.bank += (clampf((g.x - before) / dt / 260.0, -1.0, 1.0) - g.bank) * minf(1.0, dt * 10.0)
	g.cool -= dt
	if g.target and g.cool <= 0.0 and absf(g.target.x - g.x) < 16.0 and g.target.y < g.y - 30.0:
		g.cool = 0.12
		for side: float in [-4.0, 4.0]:
			var s := Shot.new()
			s.x = g.x + side
			s.y = g.y - 24.0
			s.vy = -520.0
			shots.append(s)


func _step_bombers(dt: float) -> void:
	if mission.roam:
		var to := Vector2(180.0 + 62.0 * sin(elapsed * 0.23), height * 0.52 + 46.0 * sin(elapsed * 0.31) - won_for * won_for * 70.0)
		center = _hoist(to, dt) if mission.hoist else to
	for i in bombers.size():
		var b := bombers[i]
		b.flash = maxf(0.0, b.flash - dt)
		if mission.gunners and not b.gone:
			_defend(b, dt)
		b.x = b.x0 + sin(elapsed * 0.5 + i) * 7.0
		b.y = height - b.back + sin(elapsed * 0.7 + i * 2.0) * 4.0 - won_for * won_for * 70.0
		if mission.roam:
			b.x = center.x + mission.formation[i].x
			b.y = center.y + mission.formation[i].y
		if mission.chaff:   # the heavy bombers keep to their route
			b.y = height - b.back - won_for * won_for * 70.0
			b.x = corridor(b.y) + mission.formation[i].x
		if not b.gone and b.hp <= 3 and randf() < 0.25:
			_puff(b.x + 14.0, b.y, "smoke", 0, 60, 5, 0.6)


## Fly the rescue helicopter to the next crew on the ground, and hold it there while they are lifted out.
func _hoist(to: Vector2, dt: float) -> Vector2:
	var crew: Pocket = null
	for k in pockets:
		if not k.fed and (crew == null or k.y > crew.y):
			crew = k
	if crew and won_for == 0.0:
		to.x = crew.x
		to.y = maxf(crew.y, height * 0.46)
	var there := crew != null and crew.y > height * 0.46 - 12.0
	hover = move_toward(hover, 1.0 if there else 0.0, dt * 1.6)
	var at := center + (to - center).limit_length((900.0 if won_for > 0.0 else 75.0) * dt)
	if there and dead_for == 0.0 and at.distance_to(Vector2(crew.x, crew.y)) < 8.0:
		crew.film += dt / HOIST_TIME
		if crew.film >= 1.0:
			crew.fed = true
			supplied += 1
			bombers[0].hp = mini(BOMBER_HP, bombers[0].hp + 4)   # a moment to patch the helicopter up
			score += 1500
			sound.emit("good")
			_say(crew.x, crew.y - 50.0, "Crew aboard +1500", -14, 1.6, true)
	return at


func _hit_bomber(b: Bomber, damage: int) -> void:
	if won_for > 0.0 or dead_for > 0.0:
		return
	b.hp -= damage
	b.flash = 0.08
	sound.emit("hit")
	if b.hp <= 0:
		b.gone = true
		_boom(b.x, b.y, 2.0)
		if bombers.size() > 1:
			_say(b.x, b.y - 20.0, "Bomber lost", -16, 1.5, true)
		if bombers.all(func(a: Bomber) -> bool: return a.gone):
			_fail(mission.bombers_lost)


## The gunners aboard a friendly bomber shoot at the nearest enemy, but not very fast.
func _defend(b: Bomber, dt: float) -> void:
	b.cool -= dt
	if b.cool > 0.0 or won_for > 0.0:
		return
	for f in foes:
		if not f.gone and not f.ground and _near(f.x, f.y, b.x, b.y, 135.0):
			b.cool = 0.55
			var way := Vector2(f.x - b.x, f.y - b.y).normalized()
			var s := Shot.new()
			s.x = b.x
			s.y = b.y
			s.vx = way.x * 440.0
			s.vy = way.y * 440.0
			shots.append(s)
			return


# ---- Guided missiles, chaff and helicopters

func _fire_missile() -> void:
	if p.bomb_wait > 0.0:
		return
	var mark: Foe = p.prey if p.lock >= 1.0 else null
	if mission.missiles == "shrike":
		for f in foes:
			if f.type == "samsite" and f.left > 0.0 and not f.gone and (mark == null or absf(f.y - p.y) < absf(mark.y - p.y)):
				mark = f
	if mark == null:
		_say(p.x, p.y - 44.0, "No radar is on" if mission.missiles == "shrike" else "No lock yet", -10, 0.9, true)
		return
	p.bomb_wait = MISSILE_WAIT
	p.lock = 0.0
	var m := Seeker.new()
	m.x = p.x
	m.y = p.y - 26.0
	m.ours = true
	m.mark = mark
	m.speed = 400.0
	m.turn = 5.0
	m.left = 3.0
	seekers.append(m)
	sound.emit("drop")


## A missile locks on to a plane that stays ahead of you for a moment.
func _lock_on(dt: float) -> void:
	var best: Foe = null
	for f in foes:
		if f.ground != (mission.missiles == "maverick") or f.gone or f.y < 6.0 or f.y > p.y - 40.0 or absf(f.x - p.x) > LOCK_REACH + (16.0 if f == p.prey else 0.0):
			continue
		if best == null or f == p.prey or (best != p.prey and absf(f.x - p.x) < absf(best.x - p.x)):
			best = f
	if best != p.prey:
		p.prey = best
		p.lock = 0.0
	if best:
		var before := p.lock
		p.lock = minf(1.0, p.lock + dt / LOCK_TIME)
		if mission.identify and best.known < 1.0:
			best.known = minf(1.0, best.known + dt / LOOK_TIME)
			if best.known >= 1.0:
				_say(best.x, best.y - 34.0, "Friend" if best.friend else "Enemy", -8, 1.0, true)
				sound.emit("good" if best.friend else "warn")
		if before < 1.0 and p.lock >= 1.0:
			sound.emit("order")


func _launch_at_you(f: Foe) -> void:
	var m := Seeker.new()
	m.x = f.x
	m.y = f.y
	m.ang = atan2(p.x - f.x, f.y - p.y)
	m.turn *= 1.0 + level.more * 0.5
	m.speed *= mission.bullet_speed * (1.0 - 0.1 * mini(2, tries)) * tune.shots
	seekers.append(m)
	sound.emit("warn")


func _step_seekers(dt: float) -> void:
	for m in seekers:
		m.left -= dt
		if m.mark and m.mark.gone:
			m.mark = null
		var to := Vector2(p.x, p.y)
		if m.ours:
			to = Vector2(m.mark.x, m.mark.y) if m.mark else Vector2(m.x, m.y - 100.0)
		var want := atan2(to.x - m.x, m.y - to.y)
		m.ang += clampf(angle_difference(m.ang, want), -m.turn * dt, m.turn * dt)
		m.x += sin(m.ang) * m.speed * dt
		m.y -= cos(m.ang) * m.speed * dt
		if randf() < 0.7:
			_puff(m.x - sin(m.ang) * 14.0, m.y + cos(m.ang) * 14.0, "trail", 0, 0, 4, 0.6)
		if m.left <= 0.0:
			m.gone = true
			_puff(m.x, m.y, "smoke", 0, 0, 8, 0.4)
		elif m.ours and m.mark and _near(m.x, m.y, to.x, to.y, m.mark.r + 4.0):
			m.gone = true
			m.mark.hp -= 40
			if m.mark.hp <= 0:
				_kill(m.mark)
		elif not m.ours and dead_for == 0.0 and _near(m.x, m.y, p.x, p.y, 15.0):
			m.gone = true
			_boom(m.x, m.y, 1.0)
			_hurt("seeker")
		if won_for > 0.0:
			m.gone = true
	seekers = seekers.filter(func(m: Seeker) -> bool: return not m.gone and m.y > -60.0 and m.y < height + 60.0)


## A hidden battery turns on its radar when you come close, fires twice, and can be hit until it goes dark.
## heat is how close it is to switching on, and left is how long it stays on.
func _bait(f: Foe, dt: float) -> void:
	var close := dead_for == 0.0 and won_for == 0.0 and f.y > 0.0 and _near(f.x, f.y, p.x, p.y, BAIT_RANGE)
	if f.left > 0.0:
		var before := f.left
		f.left -= dt
		var gap: float = 1.9 / level.pace   # a missile every couple of seconds, so finish it quickly
		if f.left > 0.0 and dead_for == 0.0 and floori((RADAR_ON - f.left - 0.5) / gap) > floori((RADAR_ON - before - 0.5) / gap):
			_launch_at_you(f)
			owed.seeker = owed.get("seeker", 0.5) + level.more   # some fire a second one right behind it
			if owed.seeker >= 1.0:
				owed.seeker -= 1.0
				_launch_at_you(f)
				seekers[-1].y -= 46.0
				seekers[-1].left += 0.3
		if f.left <= 0.0:
			f.heat = 0.0
	else:
		f.heat = clampf(f.heat + (dt / BAIT_TIME if close else -dt), 0.0, 1.0)
		if f.heat >= 1.0:
			f.left = RADAR_ON
			_say(f.x, f.y - 44.0, "Radar on!", -8, 1.0, true)


func _lay_chaff(dt: float) -> void:
	if not action or p.chaff <= 0.0:
		p.chaff = minf(1.0, p.chaff + (0.0 if action else dt / CHAFF_REFILL))
	else:
		p.chaff = maxf(0.0, p.chaff - dt / CHAFF_LASTS)
		if p.bomb_wait <= 0.0:
			p.bomb_wait = CHAFF_WAIT
			var e := Extra.new()
			e.kind = "chaff"
			e.x = p.x
			e.y = p.y + 30.0
			extras.append(e)
	_step_danger(dt)


## Where the bombers' route crosses a danger zone, missiles come up at them. Chaff around a bomber fools them.
func _step_danger(dt: float) -> void:
	var exposed := bombers.filter(func(b: Bomber) -> bool:
		return not b.gone and extras.any(func(e: Extra) -> bool: return e.kind == "danger" and absf(e.y - b.y) < e.size))
	if exposed.is_empty() or won_for > 0.0:
		danger = minf(danger, 0.35)
		return
	danger -= dt * level.pace
	if danger > 0.0:
		return
	danger = 1.0
	var b: Bomber = exposed[randi() % exposed.size()]
	if hidden(b):
		_say(b.x, b.y - 30.0, "Missed in the chaff", -14, 0.9)
		score += 100
		var s := _sam_at(b.x + (70.0 if b.x < 180.0 else -70.0), b.y - 50.0)
		s.by = "decoy"
	else:
		_sam_at(b.x, b.y)


func hidden(b: Bomber) -> bool:
	return extras.any(func(e: Extra) -> bool: return e.kind == "chaff" and _near(e.x, e.y, b.x, b.y, CHAFF_REACH))


func _sam_at(x: float, y: float) -> Shell:
	var s := Shell.new()
	s.x = x
	s.y = y
	s.left = 0.9
	s.full = 0.9
	s.r = 30.0
	s.by = "sam"
	shells.append(s)
	sound.emit("warn")
	return s


func _send_helos() -> void:
	for h in helos:
		if h.down == null:
			h.gone = true
	for i in 2:
		var h := Helo.new()
		h.side = -20.0 if i == 0 else 20.0
		h.x = (W - 40.0 if p.x < W / 2 else 40.0) + h.side * 0.8
		h.y = height + 40.0 + i * 26.0
		helos.append(h)


## Helicopters stay behind you until a cleared landing zone passes under them.
func _step_helos(dt: float) -> void:
	for h in helos:
		if h.down:
			h.y += ground_speed * dt
			continue
		var y := minf(p.y + 98.0, height - 34.0) + (0.0 if h.side < 0.0 else 22.0)
		h.x += clampf(p.x + h.side - h.x, -95.0 * dt, 95.0 * dt)
		h.y += clampf(y - h.y, -120.0 * dt, 120.0 * dt)
		for k in pockets:
			if k.fed and _near(k.x, k.y, h.x, h.y, 52.0):
				h.down = k
				if not k.landed:
					k.landed = true
					landings += 1
					score += 1500
					sound.emit("good")
					_say(k.x, k.y - 50.0, "Helicopters down +1500", -14, 1.6, true)
	helos = helos.filter(func(h: Helo) -> bool: return not h.gone and h.y < height + 90.0)


# ---- Cameras, radar and test flying

func _got_photo(k: Pocket, in_middle: bool) -> void:
	k.fed = true
	supplied += 1
	sharp += 1 if in_middle else 0
	score += 1500 if in_middle else 1000
	sound.emit("good")
	_say(k.x, k.y - 40.0, "Perfectly sharp +1500" if in_middle else "Photographed +1000", -16, 1.4, true)


## Take one picture of whatever is in the frame ahead.
func _photograph() -> void:
	if p.bomb_wait > 0.0:
		return
	p.bomb_wait = PHOTO_WAIT
	sound.emit("order")
	_puff(p.x, p.y - PHOTO_AHEAD, "ring", 0, 0, 46, 0.25)
	for k in pockets:
		var miss := Vector2(k.x - p.x, k.y - p.y + PHOTO_AHEAD).length()
		if not k.fed and miss < PHOTO_REACH.button:
			_got_photo(k, miss < PHOTO_SHARP)
			return
	wasted += 1
	_say(p.x, p.y - PHOTO_AHEAD, "Nothing in the frame", -10, 0.8, true)


## While a beam is on the plane the radar gets closer to a fix. At a full fix, missiles come up one after another.
func _step_radar(dt: float) -> void:
	p.in_beam = false
	for f in foes:   # a loop, because Godot can't extend this class with an inline function that calls lit()
		if f.type == "radar" and lit(f, p.x, p.y):
			p.in_beam = true
	p.spotted = clampf(p.spotted + (dt * level.pace / 0.9 if p.in_beam else -dt / 9.0), 0.0, 1.0)
	if p.spotted >= 1.0 and won_for == 0.0:
		p.spotted = 0.35
		_say(p.x, p.y - 50.0, "Missiles! Keep moving", -10, 1.6, true)
		_make({"type": "sam"}, 0)
		for i in range(1, SAMS):
			queue.append({"at": elapsed + i * 0.45, "i": i, "wave": {"type": "sam"}})


## Whether a radar's beam is on this spot
func lit(f: Foe, x: float, y: float) -> bool:
	var to := Vector2(x - f.x, y - f.y)
	if p.open > 0.0 and to.length() < RADAR_RANGE * 1.25:   # open bomb doors show up from every side
		return true
	return to.length() < RADAR_RANGE and absf(angle_difference(f.look, to.angle())) < RADAR_WIDTH


## The throttle, the heat in the engines, engine trouble, and the test speed to hold
func _step_throttle(dt: float) -> void:
	p.speed = clampf(p.speed + (0.3 if action and p.pull <= 0.0 else -0.2) * dt, 0.0, 1.0)
	p.heat = clampf(p.heat + (0.3 * p.speed * p.speed * level.pace - 0.09) * dt, 0.0, 1.0)
	if p.heat >= 1.0 and won_for == 0.0:
		p.heat = 0.55
		p.speed *= 0.4
		overheats += 1
		_say(p.x, p.y - 60.0, "Engines overheated!", -10, 1.5, true)
		_hurt("heat")
	if p.pull > 0.0:
		p.pull -= dt
		_place(p.x + p.pull_way * 62.0 * level.pace * dt, p.y)
		if randf() < 0.5:
			_puff(p.x + p.pull_way * 21.0, p.y + 40.0, "smoke", 0, 120, 5, 0.5)
	if test.is_empty() or won_for > 0.0:
		return
	if absf(mach() - test.mach) <= BAND:
		test.done += dt / test.secs
	else:
		test.done = maxf(0.0, test.done - dt * 0.05)
	if test.done >= 1.0:
		tests += 1
		score += 1500
		sound.emit("good")
		_say(p.x, p.y - 60.0, "Mach %.1f, test done +1500" % test.mach, -16, 1.6, true)
		test = {}


func mach() -> float:
	return MACH_LOW + MACH_SPAN * p.speed


# ---- Bombs, loads and the speed brake

## The crosswind right now: how far to the side a load would drift. It swings from one side to the other.
func gust() -> float:
	return mission.wind * level.pace * (0.75 * sin(elapsed * 0.45) + 0.25 * sin(elapsed * 1.2))


## Where a load dropped right now would land
func cargo_mark() -> Vector2:
	return Vector2(p.x + gust(), p.y - CARGO[mission.cargo].ahead)


func _drop_cargo() -> void:
	if p.bomb_wait > 0.0:
		return
	var kind: Dictionary = CARGO[mission.cargo]
	var at := cargo_mark()
	p.bomb_wait = kind.wait
	var c := Parcel.new()
	c.x = at.x
	c.y = at.y   # the circle marks a spot on the ground, which keeps moving while the load comes down
	c.fall = kind.fall
	c.full = kind.fall
	c.drift = at.x - p.x
	parcels.append(c)
	sound.emit("drop")


## Slow down so suddenly that a plane close behind flies past, into your guns.
func _brake() -> void:
	if p.bomb_wait > 0.0:
		return
	p.bomb_wait = BRAKE_WAIT
	p.brake = 0.7
	p.fuel -= BRAKE_FUEL
	sound.emit("drop")
	for f in foes:
		if f.type == "mig" and f.wait == 0.0 and f.y > p.y and f.y - p.y < BRAKE_REACH and f.y < height:
			f.wait = 0.01
			f.dx = 1.0 if f.x > p.x or f.x < 60.0 else -1.0
			f.x0 = clampf(p.x + f.dx * 34.0, 30.0, W - 30.0)
			f.cool = 1.0
			_say(p.x, p.y - 44.0, "It flew past you!", -14, 1.1, true)


func _drop_bomb() -> void:
	if p.bomb_wait > 0.0:
		return
	p.bomb_wait = mission.bomb_wait
	if mission.stealth:
		p.open = BAY_TIME
	sound.emit("drop")
	var o := Bomb.new()
	o.x = bomb_mark().x
	o.y = bomb_mark().y
	bombs.append(o)


## A bomb destroys or damages everything on the ground around the spot where it lands.
func _step_bombs(dt: float) -> void:
	for o in bombs:
		o.left -= dt
		o.y += ground_speed * dt
		if o.left > 0.0:
			continue
		o.gone = true
		_boom(o.x, o.y, 2.0)
		for e in extras:
			if e.kind == "homes" and _near(e.x, e.y, o.x, o.y, HOME_REACH):
				friendly += 1
				sound.emit("hurt")
				_say(e.x, e.y - 30.0, "Homes hit!", -12, 1.6, true)
				if friendly >= FRIENDLY_LIMIT:
					_fail("%d of your bombs hit people's homes. If the circle touches a roof, wait or move to the far side of the target." % FRIENDLY_LIMIT)
				break
		for f in foes:
			if f.gone or not f.ground or not _near(f.x, f.y, o.x, o.y, BOMB_REACH + f.r * 0.6):
				continue
			f.hp -= BOMB_DAMAGE
			f.flash = 0.1
			if f.hp <= 0:
				_kill(f)
	bombs = bombs.filter(func(o: Bomb) -> bool: return not o.gone)


## Hold still in the box behind the tanker until the tank is full.
func _step_tanker(e: Extra, dt: float) -> void:
	if e.film >= 1.0:
		e.y -= 90.0 * dt
		return
	e.y += clampf(height * 0.24 - e.y, 0.0, 90.0) * minf(1.0, dt * 1.6)
	e.x = 180.0 + 46.0 * sin(e.age * 0.55 * (1.0 + level.more))
	var near := dead_for == 0.0 and _near(p.x, p.y, e.x, e.y + TANKER_BACK, 32.0)
	e.film = clampf(e.film + (dt / REFUEL_TIME if near else -dt * 0.12), 0.0, 1.0)
	if e.film >= 1.0:
		p.fuel = 1.0
		tanker = null
		score += 1000
		sound.emit("good")
		_say(p.x, p.y - 44.0, "Tank full +1000", -14, 1.5, true)


func _step_extras(dt: float) -> void:
	var due: Array[Extra] = []
	for e in extras:
		e.age += dt
		if e.kind == "tanker":
			_step_tanker(e, dt)
		elif e.kind == "jump":   # a transport drops paratroopers along the runway
			var before := e.y
			e.y -= 105.0 * dt
			if floori(e.y / 34.0) != floori(before / 34.0) and e.y > height * 0.12 and e.y < height * 0.84:
				var c := Extra.new()
				c.kind = "trooper"
				c.x = e.x + (14.0 if floori(e.y / 34.0) % 2 else -14.0)
				c.y = e.y + 20.0
				due.append(c)
		elif e.kind == "trooper":
			e.x += 7.0 * dt
			e.gone = e.age > 5.0
		elif e.kind in ["chaff", "danger"]:
			e.y += ground_speed * dt
		elif e.kind == "fog":
			e.y += ground_speed * 1.1 * dt
		elif e.kind == "friend":
			if e.age > e.leave:
				e.x += e.way * minf(1.0, e.age - e.leave) * 120.0 * dt
				e.y -= (30.0 if e.way else 34.0) * dt
		else:
			e.y += ground_speed * dt
	extras.append_array(due)
	extras = extras.filter(func(e: Extra) -> bool: return not e.gone and e.y > -260.0 and e.y < height + (260.0 if e.kind == "danger" else 120.0) and e.x > -120.0 and e.x < W + 120.0)


## The Normandy road, which the painted ground, the trucks and the bridges all follow
func road(y: float) -> float:
	return 180.0 + 26.0 * sin((scroll + height - y) / 1920.0 * TAU)


func _step_supplies(dt: float) -> void:
	for k in pockets:
		k.age += dt
		k.y += ground_speed * dt
		if mission.camera == "auto" and not k.fed and dead_for == 0.0 and _near(k.x, k.y, p.x, p.y, PHOTO_REACH.auto):
			k.film += dt / PHOTO_TIME
			if k.film >= 1.0:
				_got_photo(k, false)
		if not k.seen and dead_for == 0.0 and _near(k.x, k.y, p.x, p.y, 190.0):
			k.seen = true
			_say(k.x, k.y - 40.0, "Found them", -14, 1.2, true)
		if k.seen:
			k.shown = minf(1.0, k.shown + dt * 3.0)
	for c in parcels:
		c.y += ground_speed * dt
		if c.landed:
			continue
		c.fall -= dt
		if c.fall <= 0.0:
			c.landed = true
			_land(c)


func _drop_parcel() -> void:
	var c := Parcel.new()
	c.x = p.x
	c.y = p.y - DROP_AHEAD
	parcels.append(c)
	sound.emit("drop")


func _land(c: Parcel) -> void:
	if mission.cargo == "clearing":
		_boom(c.x, c.y, 3.0)
	var kind: Dictionary = CARGO.get(mission.cargo, {"reach": DROP_REACH, "points": 1000, "done": "Supplies delivered +1000", "missed": "Missed"})
	for k in pockets:
		var miss := Vector2(k.x - c.x, k.y - c.y).length()
		if miss < kind.reach and not k.fed:
			k.fed = true
			k.seen = true
			supplied += 1
			if mission.helicopters:
				_send_helos()
			var spot_on := miss < 18.0
			score += kind.points + (500 if spot_on else 0)
			sound.emit("good")
			_say(k.x, k.y - 30.0, "Right on target +%d" % (kind.points + 500) if spot_on else kind.done, -16, 1.5, true)
			return
	wasted += 1
	_say(c.x, c.y - 14.0, kind.missed, -14, 1.0, true)


# ---- Gates: something the mission waits for

func _step_gate(dt: float) -> void:
	if gate.is_empty() or dead_for > 0.0:
		return
	if gate.type == "test":   # hold the speed for as long as it takes, with storms still coming
		gate_wait -= dt
		if test.is_empty():
			gate = {}
			gate_wait = 0.0
		elif gate_wait <= 0.0:
			gate_wait = 2.6 / level.pace
			_make({"type": "storm", "x": randf_range(50.0, W - 50.0)}, 0)
		return
	if gate.type == "clear":   # the jump waits until every gun is out
		if queue.is_empty() and not foes.any(func(f: Foe) -> bool: return f.ground and not f.gone):
			gate = {}
			_say(W / 2, height * 0.3, "All clear. Here they come", 0, 1.8, true)
		return
	if gate.type == "tanker":
		if tanker == null:
			gate = {}
		return
	if gate.type == "carrier":   # it stays until a torpedo run makes it turn away
		if carrier == null:
			gate = {}
		return
	if gate_target and not gate_target.gone:
		if gate_target.y < height + 40.0:
			if gate.type in ["pocket", "site"] and (gate_target.landed if mission.helicopters else gate_target.fed) or gate.type == "runway" and gate_target.used:
				if progress()[0] >= mission.supplies_needed:
					gate = {}
				else:   # one more is needed, so another comes along
					gate_target = null
					gate_wait = 2.5
			return
		gate_target.gone = true
	elif gate_target and gate.type in ["samsite", "scud", "command"] and progress()[0] < mission.supplies_needed:   # one more is needed
		gate_target = null
		gate_wait = 2.5
		gate.erase("hp")
	elif gate_target and gate.type in ["balloon", "bridge", "samsite", "scud", "command"]:   # it was destroyed
		gate = {}
		return
	if gate.type in ["pocket", "site", "samsite", "scud", "command"] and progress()[0] >= mission.supplies_needed:
		gate = {}
		return
	# It slipped past, so circle round for another try
	if gate_target:
		gate_wait = 1.5
		if gate_target is Foe:
			gate.hp = gate_target.hp
		gate_target = null
		passes += 1
		_say(W / 2, height * 0.3, "Back for another load" if gate.type == "runway" else "Circling round for another pass", 0, 1.6, true)
	gate_wait -= dt
	if gate_wait <= 0.0:
		_make(gate, 0)


## Forget everything that is finished or has left the screen.
func _tidy() -> void:
	var live := func(o: Variant) -> bool:
		return not o.gone and o.y < height + 80.0 and o.y > -160.0 and o.x > -120.0 and o.x < W + 120.0
	foes = foes.filter(live)
	shots = shots.filter(live)
	fire = fire.filter(live)
	shells = shells.filter(live)
	drops = drops.filter(live)
	squads = squads.filter(live)
	pockets = pockets.filter(func(k: Pocket) -> bool: return not k.gone and k.y < height + 80.0)
	parcels = parcels.filter(live)
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)


# ---- Enemies

func _make(w: Dictionary, i: int) -> void:
	if w.has("base") and i >= w.base and w.has("x") and not w.has("move") and w.type != "storm":   # an added one that would sit on top of another
		w = w.duplicate()
		w.x = W - w.x if absf(W - w.x * 2.0) > 90.0 else w.x + (110.0 if w.x < W / 2 else -110.0)
		w.squad = false
	if w.get("gate", false):
		gate = w.duplicate()
	if w.type == "test":
		test = {"mach": w.mach, "secs": w.secs, "done": 0.0}
		return
	if w.type == "clear":
		return
	if w.type in ["tanker", "jump", "homes", "riders"]:
		var e := Extra.new()
		e.kind = w.type
		e.x = w.get("x", 180.0)
		e.y = {"tanker": -110.0, "jump": height + 70.0, "riders": _row_above()}.get(w.type, -50.0)
		extras.append(e)
		if w.type == "tanker":
			tanker = e
		return
	if w.type == "danger":   # a stretch of the bombers' route within reach of missiles
		var e := Extra.new()
		e.kind = w.type
		e.size = w.long / 2.0
		e.y = -e.size
		extras.append(e)
		return
	if w.type == "trouble":
		p.pull = 2.2
		p.pull_way = w.way
		p.speed *= 0.75
		sound.emit("warn")
		_say(p.x, p.y - 60.0, "%s engine trouble! Steer %s" % (["Left", "right"] if w.way < 0.0 else ["Right", "left"]), -8, 1.8, true)
		return
	if w.type == "sam":
		var s := Shell.new()
		s.x = clampf(p.x + p.bank * 110.0 + randf_range(-30.0, 30.0), 20.0, W - 20.0)
		s.y = clampf(p.y + randf_range(-24.0, 24.0), 60.0, height - 30.0)
		s.left = 1.2
		s.full = 1.2
		s.r = 56.0
		s.by = "sam"
		shells.append(s)
		sound.emit("warn")
		return
	if w.type in ["pocket", "site"]:
		var k := Pocket.new()
		k.x = w.x
		k.pic = w.get("pic", "")
		if mission.camera == "button":   # an arrow at the top shows where it will appear
			k.y = -mission.scroll * 1.2
		if mission.cargo or mission.camera or mission.hoist:   # these people are waiting in the open
			k.seen = true
			k.shown = 1.0
		pockets.append(k)
		if w.get("gate", false):
			gate_target = k
		return
	if w.type == "friend":
		var e := Extra.new()
		e.kind = w.type
		e.pic = w.pic
		e.x = w.x
		e.y = height * w.y
		e.leave = w.get("leave", 0.0)
		e.way = w.get("way", 0.0)
		e.size = w.get("size", 1.0)
		extras.append(e)
		return
	if w.type == "fog":
		var e := Extra.new()
		e.kind = w.type
		e.x = w.get("x", 60.0 + (i * 137) % 260)
		e.y = -130.0
		e.size = 1.5
		extras.append(e)
		return
	if w.type == "runway":
		var s := Strip.new()
		s.runway = true
		s.x = corridor(s.y) if w.get("x", 0.0) == 0.0 else w.x
		strips.append(s)
		if w.get("gate", false):
			gate_target = s
		return
	if w.type == "burst":   # heavy guns far below, whose shells burst among the planes
		var s := Shell.new()
		var mark: Bomber = bombers[randi() % bombers.size()] if w.get("at_bombers", false) and not bombers.is_empty() else null
		s.x = clampf((mark.x if mark and not mark.gone else p.x) + randf_range(-60.0, 60.0), 20.0, W - 20.0)
		s.y = clampf((mark.y if mark and not mark.gone else p.y) + randf_range(-60.0, 60.0), 60.0, height - 30.0)
		var goal := called() if mission.grid else null
		if goal and i % 3 > 0:   # they know where you have to fly to help the team
			s.x = clampf(goal.x + randf_range(-46.0, 46.0), 20.0, W - 20.0)
			s.y = clampf(goal.y + BOMB_AHEAD + randf_range(-46.0, 46.0), 60.0, height - 30.0)
		s.left = 1.25 / level.pace if mission.grid else 1.5
		s.full = s.left
		shells.append(s)
		sound.emit("warn")
		return
	if w.type == "ship":
		var a := Ship.new()
		a.x = w.x
		ships.append(a)
		return
	if w.type == "strip":
		if strips.any(func(o: Strip) -> bool: return o.y < 200.0):
			return   # one is already coming in
		var s := Strip.new()
		s.x = w.x
		strips.append(s)
		return
	if w.type == "carrier":
		carrier = Carrier.new()
		carrier.x = w.x
		carrier.x0 = w.x
		return
	if w.type == "marines":   # friendly troops with no gun nest beside them
		var s := Squad.new()
		s.x = w.x
		s.y = -20.0
		squads.append(s)
		return
	var kind: Dictionary = Enemies.KIND[w.type]
	var f := Foe.new()
	f.type = w.type
	f.move = w.get("move", "")
	f.i = i
	f.max_hp = _toughen(f.type, ceili(w.get("strength", kind.hp) * tune.tough))
	f.hp = w.get("hp", f.max_hp)
	f.at_bombers = w.get("at_bombers", false)
	if w.has("y"):   # a gun beside the airfield
		f.y = w.y * height
		f.known = 1.0
		_puff(f.x, f.y, "smoke", 0, -20, 20, 0.8)
	f.friend = w.get("friend", false)
	f.seek = w.get("seek", false)
	f.guarded = w.get("guarded", false)
	if w.get("gate", false):
		gate_target = f
	f.r = kind.r
	f.ground = kind.get("ground", false)
	f.cool = 1.2 + i * 0.25
	f.x = w.get("x", 0.0)
	if f.move == "vee":
		var o := i - 2 if i < 5 else 0
		f.x += o * 50.0
		f.y -= absi(o) * 34.0 if i < 5 else (i - 4) * 62.0
	elif f.move == "dive":
		f.x = 60.0 + (i * 137) % 240
	elif f.move == "raid":
		f.x += (i - (w.get("n", 1) - 1) / 2.0) * 70.0
	elif f.move == "flankL" or f.move == "flankR":
		f.x = 32.0 if f.move == "flankL" else W - 32.0
		f.y = height + 34.0
		f.ang = 0.0
	elif f.move == "tail":
		f.x += (i - (w.get("n", 1) - 1) / 2.0) * 70.0
		f.y = height + 34.0
		f.ang = 0.0
	elif f.move == "hunt":
		var side: String = w.get("from", "top")
		f.x = {"left": -34.0, "right": W + 34.0}.get(side, f.x + i * 34.0)
		f.y = {"left": height * 0.2, "right": height * 0.2, "below": height + 34.0}.get(side, -34.0) + (i * 40.0 if side in ["left", "right"] else 0.0)
		f.look = {"left": -2.5, "right": -0.64, "below": 2.2 if f.x < 180.0 else 0.94}.get(side, -PI / 2.0) + i * 0.35
	if f.type in ["bridge", "truck"]:
		f.y = -60.0
		f.x = road(f.y)
	if f.type == "bridge":
		var e := Extra.new()
		e.kind = "river"
		e.x = f.x
		e.y = f.y
		e.foe = f
		extras.append(e)
	if f.type == "radar":
		f.look = w.get("start", 0.0)
		f.dx = w.get("turn", 1.0)
	if f.type == "post":   # in the middle of a square
		f.y = _row_above()
		f.called = w.get("call", false)
		f.fix = w.get("fix", false)
		f.full = w.get("secs", 0.0)
		f.left = f.full
	if f.type in ["tank", "scud", "t72", "spg", "technical"]:
		f.full = w.secs
		f.left = w.secs
	if f.type == "mig":
		f.y = height + 40.0 + i * 60.0
		f.ang = 0.0
	if f.type == "balloon":
		f.y = -70.0
	if f.type == "destroyer":
		f.y = -90.0
	if f.type == "ace" and w.get("n", 1) > 1:
		f.paired = true
		f.age = i * PI / 0.9
	f.x0 = f.x
	if f.type in ["nest", "tank"] and w.get("squad", true):
		var s := Squad.new()
		var side: float = w.get("side", -34.0 if f.x > 180.0 else 34.0)
		s.x = f.x + side
		s.y = f.y + w.below if w.has("below") else 62.0
		if f.type == "tank":   # it drives straight at them
			s.x = f.x
			s.y = f.y + 84.0
		s.foe = f
		f.squad = s
		squads.append(s)
	foes.append(f)


## Hit points for this difficulty. A scout takes only 3 hits, so 15% more can't be a whole number. The
## part left over is saved for the next enemy of its type: most scouts take 3 hits and every second or
## third takes 4, which adds up to 15%.
func _toughen(type: String, hp: int) -> int:
	if type in ["t72", "spg", "technical"]:   # more of them, firing faster, is enough
		return hp
	var exact: float = hp * level.tough + owed.get(type, 0.0)
	var whole := floori(exact + 0.0001)
	owed[type] = exact - whole
	return whole


func _move(f: Foe, dt: float) -> void:
	var ox := f.x
	var oy := f.y
	f.age += dt * (level.pace if mission.unarmed else 1.0)
	f.cool -= dt * mission.pace * level.pace * (1.0 + 0.6 * p.low if f.ground else 1.0)
	f.flash = maxf(0.0, f.flash - dt)
	if f.guarded:
		f.y += ground_speed * dt
		_guard(f, dt)
		return
	if f.ground:
		f.y += ground_speed * dt
		if f.type == "truck":
			f.y += 16.0 * dt
			f.x = road(f.y)
		elif f.type == "tank":
			_advance(f, dt)
		elif f.type == "samsite":
			_bait(f, dt)
		elif f.type == "scud":
			_ready_scud(f, dt)
		elif f.type in ["t72", "spg", "technical"]:
			_threaten(f, dt)
		elif f.type == "radar":
			var lure := _lure(f)
			if lure:   # it follows a drone that comes close, and forgets you
				f.look = rotate_toward(f.look, atan2(lure.y - f.y, lure.x - f.x), 6.0 * dt)
			else:
				f.look = wrapf(f.look + f.dx * level.pace * dt, -PI, PI)
	elif f.type == "mig":
		_chase(f, dt)
		return
	elif f.type == "storm":   # it comes at you faster the faster you fly
		f.y += (80.0 + 200.0 * p.speed) * level.pace * dt
		f.x = f.x0 + sin(f.age * 0.9) * 14.0
	elif f.type == "transport":   # another plane in line for Berlin, a little slower than you
		f.y += 48.0 * level.pace * dt
		f.x = f.x0 + corridor(f.y) - 180.0
	elif f.type == "ace":
		_ace(f, dt)
		return
	elif f.type == "twoseater":
		f.y += (60.0 if f.y < height * 0.24 else 13.0) * dt
		f.x = f.x0 + sin(f.age * 0.8) * 42.0
	elif f.move == "swoop":
		f.y += 118.0 * dt * (level.pace if mission.unarmed else 1.0)
		f.x = f.x0 + sin(f.age * 1.9) * 120.0
	elif f.move == "vee":
		f.y += 92.0 * dt
	elif f.move == "crossR" or f.move == "crossL":
		var d := 1.0 if f.move == "crossR" else -1.0
		f.x = (-34.0 if d > 0.0 else W + 34.0) + d * 118.0 * f.age
		f.y = 70.0 + sin(f.age * 1.5) * 95.0 + f.age * 24.0
	elif f.move == "dive":
		_dive(f, dt)
	elif f.move == "bomb":
		_bomb_run(f, dt)
	elif f.move == "raid" or f.move == "tail":
		_raid(f, dt)
		return
	elif f.move == "hunt":
		_hunt(f, dt)
		return
	elif f.type == "diver":
		_plunge(f, dt)
		return
	elif f.move == "flankL" or f.move == "flankR":
		f.y -= (95.0 if f.y > height * 0.5 else 60.0) * dt
		f.x = f.x0 + sin(f.age * 1.6) * 14.0
	if not f.ground:
		var turn := atan2((f.x - ox) / dt, -(f.y - oy) / dt)
		if f.type == "twoseater":
			turn = PI
		elif f.look != 0.0 and f.wait > 0.02:
			turn = f.look
		f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 9.0)
	if f.type == "twoseater" and f.hp < f.max_hp * 0.5 and randf() < 0.2:
		_puff(f.x, f.y, "smoke", 0, -40, 5, 0.5)
	var reach := height * (0.92 if f.move.begins_with("flank") else 0.62)
	if f.cool <= 0.0 and f.y > 16.0 and f.y < reach and not (mission.unarmed and not f.ground):
		_attack(f)


## A tank closes in on the troops below it and breaks through when its time runs out.
func _advance(f: Foe, dt: float) -> void:
	if f.squad == null or f.y < 0.0 or dead_for > 0.0 or won_for > 0.0:
		return
	f.left -= dt
	if randf() < 0.25:
		_puff(f.squad.x + 30.0, f.squad.y - 4.0, "marker", 10, -26, 8, 1.3)
	if f.left > 0.0:
		return
	_boom(f.squad.x, f.squad.y, 1.2)
	f.squad.gone = true
	f.squad = null
	broken += 1
	_say(f.x, f.y + 70.0, "Line broken, %d of %d" % [broken, LOST_LIMIT], -12, 1.7, true)
	if broken >= LOST_LIMIT:
		_fail("The line broke in %d places. Go first to the troops whose ring is closest to running out." % LOST_LIMIT)


# ---- The ground team's calls

## The name of the grid square at a place on the screen. Rows are fixed to the ground and count upward.
func square(x: float, y: float) -> String:
	return "%s%d" % ["ABCD"[clampi(floori(x / CELL), 0, 3)], floori((scroll - y) / CELL) + 12]


## The middle of the next row of squares above the screen
func _row_above() -> float:
	return -CELL * 0.5 - fposmod(CELL - fposmod(scroll, CELL), CELL)


## The place the team wants hit now: the oldest call that is still open
func called() -> Foe:
	for f in foes:
		if f.called and not f.gone and f.y > clear_top:   # clear of the box that names it
			return f
	return null


## The first press reads the square under the circle back to the team. Only once they confirm it does the
## next press drop a bomb, and a correction cancels what was confirmed.
func _call_back() -> void:
	if p.bomb_wait > 0.0:
		return
	var goal := called()
	var c := bomb_mark()
	if goal == null:
		_say(p.x, p.y - 50.0, "No target yet. Wait for the team", -10, 1.0, true)
		return
	var there := _near(goal.x, goal.y, c.x, c.y, BOMB_REACH)
	if goal.known >= 1.0:
		if goal.fix:
			_say(c.x, c.y - 52.0, "Hold", -10, 0.8, true)
		elif there:
			_drop_bomb()
		else:
			_say(c.x, c.y - 52.0, "Off the target. Hold", -10, 1.0, true)
	elif there:
		goal.known = 1.0
		goal.wait = maxf(goal.wait, FIX_TIME - 0.8)   # a correction comes before you can drop
		sound.emit("order")
		_say(c.x, c.y - 52.0, "%s confirmed" % square(goal.x, goal.y), -10, 1.2, true)
	else:
		wasted += 1
		sound.emit("warn")
		_say(clampf(c.x, 90.0, W - 90.0), c.y - 52.0, "Negative, that's %s" % square(c.x, c.y), -10, 1.4, true)


func _step_call(dt: float) -> void:
	var goal := called()
	if goal == null or dead_for > 0.0 or won_for > 0.0:
		return
	goal.left -= dt * level.pace
	goal.wait += dt
	if goal.fix and goal.wait > FIX_TIME and bombs.is_empty():
		goal.fix = false
		for f in foes:
			if f.type == "post" and f != goal and not f.gone and not f.called and absf(f.y - goal.y) < CELL * 1.6:
				f.called = true
				f.full = goal.full
				f.left = goal.left + FIX_TIME
				goal.called = false
				sound.emit("warn")
				_say(W / 2, height * 0.3, "Correction! It's %s, not %s" % [square(f.x, f.y), square(goal.x, goal.y)], 0, 2.4, true)
				return
	if bombs.is_empty() and (goal.left <= 0.0 or goal.y > height - 70.0):
		goal.called = false
		broken += 1
		sound.emit("hurt")
		_say(W / 2, height * 0.3, "The team had to fall back, %d of %d" % [broken, LOST_LIMIT], 0, 1.9, true)
		if broken >= LOST_LIMIT:
			_fail("The team was driven back %d times. Read the square, line up the letter first, then the number." % LOST_LIMIT)


# ---- Marking threats for other planes, and drones

func _step_marks(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	var c := bomb_mark()
	for f in foes:
		if not f.ground or f.gone or f.type == "command" or f.known >= 1.0:
			continue
		if not _near(f.x, f.y, c.x, c.y, MARK_REACH):
			f.known = maxf(0.0, f.known - dt * 0.4)
			continue
		f.known = minf(1.0, f.known + dt / MARK_TIME)
		var mate := _bomber_near(f.x)
		if f.known >= 1.0 and mate:
			_say(f.x, f.y - 34.0, "Marked", -10, 0.9, true)
			_strike(mate.x, mate.y - 24.0, f)


func _strike(x: float, y: float, mark: Foe) -> void:
	var m := Seeker.new()
	m.x = x
	m.y = y
	m.ours = true
	m.mark = mark
	m.speed = 440.0
	m.turn = 5.0
	m.left = 3.0
	m.ang = atan2(mark.x - x, y - mark.y)
	seekers.append(m)
	sound.emit("drop")


func _send_drone() -> void:
	var goal: Foe = null
	for f in foes:
		if f.ground and not f.gone and f.y > 10.0 and f.y < p.y + 60.0 and fleet.all(func(d: Drone) -> bool: return d.mark != f):
			if goal == null or Vector2(f.x - p.x, f.y - p.y).length() < Vector2(goal.x - p.x, goal.y - p.y).length():
				goal = f
	if goal == null:
		_say(p.x, p.y - 44.0, "Nothing to send it at", -10, 0.9, true)
		return
	var best: Drone = null
	for d in fleet:
		if d.mark == null and d.wait <= 0.0 and (best == null or absf(d.x - goal.x) < absf(best.x - goal.x)):
			best = d
	if best == null:
		_say(p.x, p.y - 44.0, "Both drones are busy", -10, 0.9, true)
		return
	best.mark = goal
	sound.emit("order")


func _step_drones(dt: float) -> void:
	for d in fleet:
		if d.mark and d.mark.gone:
			d.mark = null
			d.wait = DRONE_WAIT
		var home := Vector2(p.x + d.side * 46.0, p.y + 22.0)
		var to := Vector2(d.mark.x, d.mark.y + 84.0) if d.mark else home
		var here := Vector2(d.x, d.y)
		var go := (to - here).limit_length((300.0 if d.mark else 230.0) * dt)
		if d.mark == null and won_for > 0.0:
			go = to - here
		d.x += go.x
		d.y += go.y
		if here.distance_to(home) < 60.0 or d.mark:
			d.wait -= dt
		d.ang = rotate_toward(d.ang, atan2(go.x, -go.y) if go.length() > 1.5 * 60.0 * dt else 0.0, 6.0 * dt)
		if d.mark and here.distance_to(to) < 12.0 and d.wait <= 0.0:
			_strike(d.x, d.y - 12.0, d.mark)
			d.wait = DRONE_WAIT


## A drone that is close enough to draw a radar's beam
func _lure(f: Foe) -> Drone:
	for d in fleet:
		if d.mark and _near(d.x, d.y, f.x, f.y, RADAR_RANGE * 1.1):
			return d
	return null


## A mobile launcher raises its missile and fires when its time runs out.
func _ready_scud(f: Foe, dt: float) -> void:
	if f.y < 0.0 or dead_for > 0.0 or won_for > 0.0:
		return
	f.left -= dt * level.pace
	if f.left > 0.0:
		return
	f.gone = true
	broken += 1
	sound.emit("bigboom")
	for i in 10:
		_puff(f.x, f.y - i * 9.0, "fire", (randf() - 0.5) * 30.0, -160.0, 11, 0.9)
		_puff(f.x, f.y, "smoke", (randf() - 0.5) * 90.0, (randf() - 0.5) * 60.0, 13, 1.4)
	_say(f.x, f.y - 30.0, "Scud launched, %d of %d" % [broken, LOST_LIMIT], -12, 1.8, true)
	if broken >= LOST_LIMIT:
		_fail("%d Scuds got away. Sweep from side to side, and go for launchers with the least time left on their ring." % LOST_LIMIT)


## Enemy armor takes aim at your tanks, fires when its ring runs out, and starts again.
func _threaten(f: Foe, dt: float) -> void:
	if f.y < 0.0 or f.y > height - 230.0 or dead_for > 0.0 or won_for > 0.0:
		return
	f.left -= dt * level.pace
	if f.left > 0.0:
		return
	f.left = f.full
	var mark := _bomber_near(f.x)
	if mark:
		var s := _sam_at(mark.x, mark.y)
		s.by = "armor"
		_puff(f.x, f.y + 34.0, "fire", 0, 60, 9, 0.3)


## A MiG slides in behind you and fires while it is lined up. The speed brake sends it past you, where it
## is a target for a few seconds before it climbs away. wait is 0 on your tail, then counts up from the pass.
func _chase(f: Foe, dt: float) -> void:
	var ox := f.x
	if f.wait > 0.0:
		f.wait += dt
		var to := height * 0.24 + f.i * 30.0
		if f.wait < 6.0:
			f.y += clampf(to - f.y, -330.0, 60.0) * minf(1.0, dt * 2.6)
			f.x += (f.x0 + sin(f.wait * 1.3) * 56.0 - f.x) * minf(1.0, dt * 3.0)
		else:
			f.y -= 230.0 * dt
	elif f.age < 13.0:
		var to := minf(p.y + 165.0 + f.i * 46.0, height - 30.0)
		f.y += clampf(to - f.y, -120.0, 120.0) * minf(1.0, dt * 2.0)
		var side := (f.i - 0.5) * 60.0 if f.paired else 0.0
		f.x += clampf(p.x + side - f.x, -1.0, 1.0) * minf(absf(p.x + side - f.x) * 3.0, 78.0) * dt
		if f.cool <= 0.0 and f.age > 2.2 and absf(f.x - p.x) < 40.0 and dead_for == 0.0:
			_bullet(f, atan2(p.y - f.y, p.x - f.x), 165.0)
			f.cool = 0.75
	else:   # it gives up and turns for home
		f.y += 150.0 * dt
	f.x = clampf(f.x, 20.0, W - 20.0)
	var lean := clampf((f.x - ox) / dt / 220.0, -0.4, 0.4)
	f.ang += angle_difference(f.ang, lean if f.age < 13.0 or f.wait > 0.0 else PI) * minf(1.0, dt * 6.0)
	if f.wait > 6.0 and f.y < -40.0 or f.wait == 0.0 and f.age > 13.0 and f.y > height + 40.0:
		f.gone = true


## Whether a MiG is close enough behind for the speed brake to shake it off
func tailed() -> bool:
	return foes.any(func(f: Foe) -> bool: return f.type == "mig" and f.wait == 0.0 and f.y > p.y and f.y < height - 4.0 and f.y - p.y < BRAKE_REACH)


## Fly in, pause while lining up on the player, then drop straight at them.
func _dive(f: Foe, dt: float) -> void:
	if f.wait == 0.0:
		if f.y < 110.0:
			f.y += 105.0 * dt
			return
		var a := atan2(p.y - f.y, p.x - f.x)
		f.wait = 0.6
		f.dx = cos(a) * 235.0
		f.dy = maxf(120.0, sin(a) * 235.0)
		f.look = atan2(f.dx, -f.dy)
	elif f.wait > 0.02:
		f.wait -= dt
		f.x += sin(f.age * 40.0) * 0.7
	else:
		f.x += f.dx * dt
		f.y += f.dy * dt


## Dive at the nearest ship, let the bomb go, then fly on down and away.
func _bomb_run(f: Foe, dt: float) -> void:
	if f.wait > 0.0:   # the bomb has gone
		f.x += f.dx * dt
		f.y += f.dy * dt
		return
	var mark: Ship = null
	for a in ships:
		if a.hp > 0 and a.y > f.y + 20.0 and (mark == null or a.y > mark.y):
			mark = a
	if mark == null:
		f.y += 95.0 * dt
		return
	var way := (Vector2(mark.x, mark.y) - Vector2(f.x, f.y))
	if way.length() < 58.0 or way.y < 30.0:
		var s := Shell.new()
		s.x = mark.x
		s.y = mark.y
		s.left = 0.9
		s.full = 0.9
		s.r = 34.0
		s.by = "bomb"
		s.on_ground = true
		shells.append(s)
		sound.emit("warn")
		f.wait = 1.0
		f.dx = -70.0
		f.dy = 130.0
		return
	way = way.normalized() * 88.0
	f.x += way.x * dt
	f.y += way.y * dt


## Slide in above the bombers, or behind them for "tail", shoot at them for a while, then break away.
func _raid(f: Foe, dt: float) -> void:
	var tail := f.move == "tail"
	var hold := height - 46.0 - f.i % 2 * 24.0 if tail else height * 0.3 + f.i * 26.0
	var ox := f.x
	if f.age < 11.0:
		f.y += clampf(hold - f.y, -110.0 if tail else -40.0, 110.0) * minf(1.0, dt * 2.2)
		f.x = clampf(f.x0 + sin(f.age * 0.9 + f.i) * 46.0, 24.0, W - 24.0)
	else:
		f.y += (120.0 if tail else -120.0) * dt
	var lean := clampf((f.x - ox) / dt / 200.0, -0.4, 0.4)
	var turn := 0.0
	if tail:
		turn = lean if f.age < 11.0 else PI
	elif f.age < 11.0:
		turn = PI + lean
	f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 5.0)
	if f.cool <= 0.0 and f.age > 2.0 and f.age < 11.0:
		var mark := _bomber_near(f.x)
		if mark:
			_bullet(f, atan2(mark.y - f.y, mark.x - f.x), 150.0)
			fire[-1].at_bombers = true
		f.cool = 2.3 if mission.identify else 1.3   # you need time to look first
	if f.age > 11.0 and (f.y < -30.0 or f.y > height + 30.0):
		f.gone = true


## Close in on the roaming formation, circle at its edge while shooting, then leave.
func _hunt(f: Foe, dt: float) -> void:
	var ox := f.x
	var oy := f.y
	var near := Vector2(f.x, f.y).distance_to(center) < GUARD_RANGE
	if near:
		f.wait += dt
	if f.wait < 9.0:
		var to := center + Vector2.from_angle(f.look + sin(f.age * 0.6) * 0.3) * (GUARD_RANGE - 22.0)
		var go := (to - Vector2(f.x, f.y)).limit_length(1.0) * (62.0 if not near else 90.0) * dt
		f.x += go.x
		f.y += go.y
	else:
		f.y -= 130.0 * dt
	var turn := atan2(center.x - f.x, f.y - center.y) if f.wait < 9.0 else atan2(f.x - ox, oy - f.y)
	f.ang += angle_difference(f.ang, turn) * minf(1.0, dt * 6.0)
	if near and f.cool <= 0.0 and f.wait < 9.0:
		var mark := _bomber_near(f.x)
		if mark:
			_bullet(f, atan2(mark.y - f.y, mark.x - f.x), 150.0)
			fire[-1].at_bombers = true
		f.cool = 1.5


## Line up on a ship at the top of the screen, then dive into it faster and faster.
func _plunge(f: Foe, dt: float) -> void:
	f.y = maxf(f.y, minf(24.0, f.y + 90.0 * dt)) if f.wait < 1.5 else f.y
	f.wait += dt
	var mark := dive_mark(f)
	var to := Vector2(mark.x, mark.y) if mark else Vector2(f.x, height + 200.0)
	var way := (to - Vector2(f.x, f.y)).normalized()
	f.ang += angle_difference(f.ang, atan2(way.x, -way.y)) * minf(1.0, dt * 6.0)
	if f.wait < 1.5:
		return
	var speed := minf(230.0, 80.0 + (f.wait - 1.5) * 90.0)
	f.x += way.x * speed * dt
	f.y += way.y * speed * dt
	if mark and absf(mark.x - f.x) < 26.0 and absf(mark.y - f.y) < 60.0:
		f.gone = true
		_boom(f.x, f.y, 2.0)
		_hit_ship(mark)
		if mark.hp > 0:
			_hit_ship(mark)


## The ship a diving plane is after: the one farthest up the screen that is still safe
func dive_mark(f: Foe) -> Ship:
	var best: Ship = null
	for a in ships:
		if a.hp > 0 and a.y > 30.0 and a.y > f.y - 20.0 and a.y < height - 10.0 and (best == null or a.y < best.y):
			best = a
	return best


func _bomber_near(x: float) -> Bomber:
	var best: Bomber = null
	for b in bombers:
		if not b.gone and (best == null or absf(b.x - x) < absf(best.x - x)):
			best = b
	return best


## A guarded balloon's guns stay quiet until you come close, then grow fiercer the longer you stay.
func _guard(f: Foe, dt: float) -> void:
	f.near = dead_for == 0.0 and f.y > -40.0 and _near(f.x, f.y, p.x, p.y, BALLOON_RANGE)
	f.heat = clampf(f.heat + (dt / 6.0 if f.near else -dt / 2.5), 0.0, 1.0)
	if f.near and f.cool <= 0.0:
		f.volleys += 1
		var side := -46.0 if f.volleys % 2 else 46.0
		var a := atan2(p.y - f.y - 34.0, p.x - f.x - side) + (randf() - 0.5) * 0.5 * f.heat
		_bullet(f, a, 105.0 + 45.0 * f.heat)
		fire[-1].x = f.x + side + cos(a) * 12.0
		fire[-1].y = f.y + 34.0 + sin(a) * 12.0
		f.cool = lerpf(1.4, 0.3, f.heat)


func _attack(f: Foe) -> void:
	if f.friend or mission.orbit and f.type == "bunker":
		return
	if f.seek:
		_launch_at_you(f)
		f.cool = 6.0
		return
	match f.type:
		"nest":
			_aim(f, 0.0, 112.0)
			f.cool = 1.9
		"technical":   # busy with the planes behind you
			_aim(f, 0.0, 112.0)
			f.cool = 5.0
		"scout":
			if f.move != "dive":
				_aim(f, 0.0, 135.0)
				f.cool = 2.6
		"twoseater":
			for spread: float in [-0.24, 0.0, 0.24]:
				_aim(f, spread, 122.0)
			f.cool = 1.9
		"destroyer":
			f.volleys += 1
			if f.volleys % 3 == 0:
				var s := Shell.new()
				s.x = p.x
				s.y = maxf(height * 0.3, p.y)
				s.by = "destroyer"
				shells.append(s)
				sound.emit("warn")
			else:
				_aim(f, 0.0, 120.0)
			f.cool = 1.3
		"tank":
			_aim(f, 0.0, 112.0)
			f.cool = 3.2
		"bunker":
			for spread: float in [-0.13, 0.13]:
				_aim(f, spread, 116.0)
			f.cool = 2.0
		"flak":
			var s := Shell.new()
			var mark := _bomber_near(f.x) if f.at_bombers else null
			s.x = mark.x if mark else p.x
			s.y = mark.y if mark else maxf(height * 0.3, p.y)
			shells.append(s)
			sound.emit("warn")
			f.cool = 3.2 if f.at_bombers else 2.1


## The ace changes tactics as it takes damage: aimed bursts, then fans, then a sweeping stream.
func _ace(f: Foe, dt: float) -> void:
	var life := float(f.hp) / f.max_hp
	f.ang = PI + cos(f.age * 0.9) * -0.22
	f.y += (height * (0.29 if f.paired and f.i else 0.2) - f.y) * minf(1.0, dt * 1.6)
	f.x = 180.0 + sin(f.age * 0.9) * (128.0 if life < 0.5 else 105.0)
	if f.age - (f.i * PI / 0.9 if f.paired else 0.0) < 2.0:
		f.hp = f.max_hp
		return
	if f.cool > 0.0:
		return
	f.volleys += 1
	if life > 0.66:
		for spread: float in [-0.22, 0.0, 0.22]:
			_aim(f, spread, 135.0)
		f.cool = 0.75 if f.volleys % 4 else 1.7
	elif life > 0.33:
		for i in range(-3, 4):
			_bullet(f, PI / 2.0 + i * 0.27 + (f.volleys % 2) * 0.13, 118.0)
		f.cool = 0.8 if f.volleys % 4 else 1.7
	else:
		var a := sin(f.volleys * 0.33) * 1.05
		for spread: float in [0.0, 0.5, -0.5]:
			_bullet(f, PI / 2.0 + a + spread, 128.0)
		f.cool = 0.19 if f.volleys % 16 else 1.6
	if f.paired:
		f.cool *= 1.15


func _aim(f: Foe, spread: float, speed: float) -> void:
	_bullet(f, atan2(p.y - f.y, p.x - f.x) + spread, speed)


## After each loss enemy bullets slow by 10%, up to 20%, so a stuck player can get through.
func _bullet(f: Foe, a: float, speed: float) -> void:
	var v: float = speed * tune.shots * mission.bullet_speed * (1.0 - 0.1 * mini(2, tries))
	var b := Shot.new()
	b.x = f.x + cos(a) * f.r * 0.8
	b.y = f.y + sin(a) * f.r * 0.8
	b.vx = cos(a) * v
	b.vy = sin(a) * v
	b.by = f.type
	fire.append(b)


# ---- Damage

func _kill(f: Foe) -> void:
	var points: int = Enemies.KIND[f.type].points
	f.gone = true
	if f.friend:
		friendly += 1
		_boom(f.x, f.y, 1.2)
		_say(f.x, f.y - 20.0, "That was a friend!", -12, 1.8, true)
		if friendly >= FRIENDS_LOST:
			_fail("You shot down %d friendly planes. Keep a contact ahead of you until you know whose it is." % FRIENDS_LOST)
		return
	score += points
	_boom(f.x, f.y, 3.0 if f.type == "ace" else 2.1 if f.type == "balloon" else f.r / 18.0)
	_say(f.x, f.y, "+%d" % points if points else "Not a launcher", -30, 0.8)
	if mission.orbit:
		guns_out += 1
	if f.type == "scud":
		stopped += 1
	if f.guarded:
		balloons += 1
	if f.type in ["bunker", "bridge", "command"] or f.type == "post" and f.called:
		targets += 1
	if f.type == "samsite":
		sites += 1
	if f.type == "mig":
		downed += 1
	if f.ground and f.type not in ["balloon", "destroyer", "bridge"]:
		var w := Squad.new()
		w.wreck = true
		w.x = f.x
		w.y = f.y
		squads.append(w)
	if f.squad:
		f.squad.free = true
		if f.type == "tank":
			held += 1
		else:
			freed += 1
		sound.emit("good")
		_say(f.squad.x, f.squad.y - 16.0, "The line holds" if f.type == "tank" else "Squad freed", -16, 1.3, true)
	if (f.type in ["twoseater", "balloon", "destroyer", "bunker"] or f.type == "mig" and downed % 3 == 0) and (level.drops >= 1.0 or randf() < level.drops):
		var d := Drop.new()
		d.x = f.x
		d.y = f.y
		d.kind = "repair" if p.hp < HEALTH or p.gun >= MAX_GUN or mission.careful else "crate"
		drops.append(d)
	if f.type == "ace" and foes.all(func(o: Foe) -> bool: return o.gone or o.type != "ace"):
		for b in fire:
			b.gone = true
		won_for = 0.01
		freeze = 0.0 if calm else 0.12


func _hurt(by: String) -> void:
	if p.safe > 0.0 or won_for > 0.0 or dead_for > 0.0:
		return
	p.hp -= 1
	p.safe = 1.6
	hits += 1
	hurt_by[by] = hurt_by.get(by, 0) + 1
	sound.emit("hurt")
	player_hurt.emit()
	if not calm:
		shake = 7.0
		freeze = 0.06
	_puff(p.x, p.y, "ring", 0, 0, 40, 0.3)
	if p.hp <= 0:
		dead_for = 0.01
		_boom(p.x, p.y, 1.9)


func _worst() -> String:
	var worst := "nest"
	for by: String in hurt_by:
		if hurt_by[by] > hurt_by.get(worst, 0):
			worst = by
	return Enemies.BLAME[worst]


func _near(ax: float, ay: float, bx: float, by: float, r: float) -> bool:
	return (ax - bx) * (ax - bx) + (ay - by) * (ay - by) < r * r


## The color of the light right now
func light() -> Color:
	if not mission.daybreak:
		return mission.light
	return mission.light.lerp(mission.light_end, clampf(time / mission.waves[-1].t, 0.0, 1.0))


# ---- Effects

func _puff(x: float, y: float, kind: String, vx: float, vy: float, r: float, life: float) -> Fx:
	var e := Fx.new()
	e.x = x
	e.y = y
	e.kind = kind
	e.vx = vx
	e.vy = vy
	e.r = r
	e.life = life
	fx.append(e)
	return e


func _say(x: float, y: float, text: String, vy: float, life: float, big := false) -> void:
	var e := _puff(x, y, "text", 0, vy, 0, life)
	e.text = text
	e.big = big


func _boom(x: float, y: float, size: float) -> void:
	sound.emit("bigboom" if size > 1.4 else "boom")
	_puff(x, y, "ring", 0, 0, 34.0 * size, 0.35)
	if not calm:
		shake = maxf(shake, 3.0 * size)
	for i in ceili(9.0 * size):
		var a := randf() * TAU
		var v := randf() * 70.0 * size
		_puff(x, y, "smoke" if i % 3 else "fire", cos(a) * v, sin(a) * v, (5.0 + randf() * 9.0) * size, 0.4 + randf() * 0.6)
	for i in 6:
		var a := randf() * TAU
		_puff(x, y, "spark", cos(a) * 190.0, sin(a) * 190.0, 6, 0.3)
