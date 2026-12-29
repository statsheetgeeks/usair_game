extends SpaceSim
## Guard a space station and its repair crews against waves of aliens. The next wave comes once one is cleared.

const STATION_HP := 60
const POD_HP := 9
const POD_AT: Array[Vector2] = [Vector2(-250, -130), Vector2(250, -130), Vector2(-250, 130), Vector2(250, 130)]

class Pod:
	var x := 0.0
	var y := 0.0
	var hp := POD_HP
	var flash := 0.0

var station := STATION_HP
var station_flash := 0.0
var alarm := 0.0
var pods: Array[Pod] = []
var out := 0               ## groups of this wave that have come
var next := 0.0            ## seconds until the next group


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	station = maxi(keep.get("station", STATION_HP), STATION_HP / 2)
	alarm = 0.0
	rocks.clear()
	pods.clear()
	var lives: Array = keep.get("pods", [])
	for i in POD_AT.size():
		var k := Pod.new()
		k.x = mission.home.x + POD_AT[i].x
		k.y = mission.home.y + POD_AT[i].y
		k.hp = lives[i] if lives else POD_HP
		pods.append(k)
	out = 0
	next = 4.0
	_board(carry, "meridian")


func _save() -> void:
	super()
	saved.station = station
	saved.pods = pods.map(func(k: Pod) -> int: return k.hp)


func progress() -> Array[int]:
	return [supplied, mission.guards.size()]


func pods_left() -> int:
	return pods.filter(func(k: Pod) -> bool: return k.hp > 0).size()


func theirs() -> float:
	return 1.0 - float(supplied) / mission.guards.size()


func _goals(dt: float) -> void:
	super(dt)
	station_flash = maxf(0.0, station_flash - dt)
	alarm = maxf(0.0, alarm - dt)
	for k in pods:
		k.flash = maxf(0.0, k.flash - dt)


func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	next -= dt
	var wave: Array = mission.guards[supplied]
	if out < wave.size():
		if next <= 0.0:
			var g: Dictionary = wave[out]
			_group(g, mission.home)
			out += 1
			next = g.get("gap", 5.0)
			if g.type == "shade":
				_tell("shade", "Their shields only cover the front. Drift past, then turn and fire.")
		return
	if not foes.is_empty():
		return
	supplied += 1
	score += 1500
	p.gun = mini(MAX_GUN, p.gun + 1)
	if level.repair:
		p.hp = HEALTH
	_say(p.x, p.y - 70.0, "Wave cleared", -14, 1.8, true)
	sound.emit("good")
	out = 0
	next = 4.0
	_save()
	if supplied == mission.guards.size():
		_win()


func _lost_at() -> float:
	return 3000.0


## Odd ones come for you, and the others for the station or a repair crew.
func _prey(f: Foe) -> Vector2:
	if f.type == "lancer" or f.i % 3 == 1:
		return Vector2(p.x, p.y)
	if f.i % 3 == 2:
		for i in pods.size():
			var k := pods[(f.i + i) % pods.size()]
			if k.hp > 0:
				return Vector2(k.x, k.y)
	return mission.home


func _reach(b: Shot) -> void:
	for k in pods:
		if k.hp > 0 and _near(b.x, b.y, k.x, k.y, 24.0):
			b.gone = true
			k.hp -= 1
			k.flash = 0.1
			if k.hp <= 0:
				_boom(k.x, k.y, 1.5)
				_say(k.x, k.y - 30.0, "Repair crew lost", -12, 1.8, true)
			return
	if absf(b.x - mission.home.x) < 184.0 and absf(b.y - mission.home.y) < 62.0:
		b.gone = true
		station -= 1
		station_flash = 0.08
		if alarm == 0.0:
			sound.emit("warn")
		alarm = 2.5
		if station <= 0:
			_boom(mission.home.x, mission.home.y, 3.0)
			_fail("The station was lost. Stay close to it, and get behind the scouts that are shooting at it.")
