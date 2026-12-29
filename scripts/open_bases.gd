extends OpenSim
## An open map with a base to defend and a base to attack. You win when theirs falls and lose if yours does.
##
## The enemy base has guns and a core. The core's shield holds until the guns are gone. Machines leave it for
## your base all the time. The satellite strike always goes to the base you are farther from.

const STATION_HP := 64
const FIRST_PASS := 14.0   ## seconds until the satellite is overhead the first time
const PASS := 30.0         ## and after each strike
const STRIKE := 220         ## damage to the enemy base
const SWEEP := 400.0       ## or how far around your own base it destroys machines
const RELOAD := 3.8

var station := STATION_HP
var station_flash := 0.0
var alarm := 0.0           ## seconds left of the warning that your base is being hit
var orbit := 0.0           ## seconds until the satellite can fire
var strikes: Array[Dictionary] = []   ## the beams on the screen: at, age, home
var raid := 0
var raid_wait := 0.0


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	station = maxi(keep.get("station", STATION_HP), STATION_HP / 2)
	station_flash = 0.0
	alarm = 0.0
	orbit = FIRST_PASS
	strikes = []
	raid = supplied
	raid_wait = 7.0
	var down: Array = keep.get("down", [])
	for i in mission.waves.size():
		var w := mission.waves[i]
		var f := _machine(w.type, Vector2(w.x, w.y), i)
		f.wait = 1.0 + i * 0.6
		f.gone = i in down
	foes = foes.filter(func(f: Foe) -> bool: return not f.gone)


func _save() -> void:
	super()
	saved.station = station
	saved.down = range(mission.waves.size()).filter(func(i: int) -> bool: return not foes.any(func(f: Foe) -> bool: return f.ground and f.i == i and not f.gone))


func progress() -> Array[int]:
	return [supplied, mission.waves.size()]


func home() -> Vector2:
	return mission.home


func core() -> Foe:
	for f in foes:
		if f.type == "core":
			return f
	return null


func shielded() -> bool:
	return foes.any(func(f: Foe) -> bool: return f.type == "turret" and not f.gone)


## How much of the enemy base is left, 0 to 1
func theirs() -> float:
	var left := 0
	for f in foes:
		if f.ground and not f.gone:
			left += maxi(0, f.hp)
	return float(left) / _whole()


func _whole() -> float:
	return maxf(1.0, mission.waves.reduce(func(n: float, w: Dictionary) -> float: return n + Enemies.KIND[w.type].hp * level.tough, 0.0))


## Whether you are closer to your own base than to theirs
func at_home() -> bool:
	var c := core()
	return c == null or Vector2(p.x, p.y).distance_to(home()) < Vector2(p.x, p.y).distance_to(Vector2(c.x, c.y))


func ready_to_strike() -> bool:
	return orbit <= 0.0 and dead_for == 0.0 and won_for == 0.0


func button() -> Dictionary:
	return {"text": "HIT\nTHEIRS" if at_home() else "HELP\nOURS", "ready": ready_to_strike(), "left": orbit, "full": PASS}


func use_button() -> void:
	if not ready_to_strike():
		return
	orbit = PASS
	passes += 1
	sound.emit("warn")
	if at_home():
		var f := core()
		for g in foes:   # the weakest gun first, and the core once the guns are gone
			if g.type == "turret" and not g.gone and (f.type == "core" or g.hp < f.hp):
				f = g
		strikes.append({"at": Vector2(f.x, f.y), "age": 0.0, "home": false})
		_boom(f.x, f.y, 2.0)
		_harm(f, STRIKE)
		_say(p.x, p.y - 70.0, "Strike hit their base", -14, 1.6, true)
		return
	strikes.append({"at": home(), "age": 0.0, "home": true})
	var hit := 0
	for f in foes:
		if not f.ground and _near(f.x, f.y, home().x, home().y, SWEEP):
			f.gone = true
			hit += 1
			score += Enemies.KIND[f.type].points
			_boom(f.x, f.y, 1.0)
	fire = fire.filter(func(b: Shot) -> bool: return not b.at_bombers)
	_say(p.x, p.y - 70.0, "Strike cleared %d at your base" % hit if hit else "Nobody was attacking your base", -14, 1.6, true)


func _goals(dt: float) -> void:
	station_flash = maxf(0.0, station_flash - dt)
	alarm = maxf(0.0, alarm - dt)
	for s in strikes:
		s.age += dt
	strikes = strikes.filter(func(s: Dictionary) -> bool: return s.age < 1.4)
	if dead_for > 0.0 or won_for > 0.0:
		return
	var was := orbit
	orbit = maxf(0.0, orbit - dt)
	if was > 0.0 and orbit == 0.0:
		sound.emit("good")
		_tell("strike", "The satellite is overhead. Its strike goes to the base you're farther from.")


## Groups leave the enemy base for yours, larger as the fight goes on.
func _send(dt: float) -> void:
	var c := core()
	if dead_for > 0.0 or won_for > 0.0 or c == null:
		return
	raid_wait -= dt
	if raid_wait > 0.0:
		return
	var groups: Array = mission.guards[mini(raid, mission.guards.size() - 1)]
	raid += 1
	raid_wait = mission.roam_gap
	for g: Dictionary in groups:
		for i in _count(g):
			if flyers() < MOST:
				var f := _machine(g.type, Vector2(c.x + (i - g.n / 2.0) * 60.0, c.y - 40.0 - 30.0 * (i % 2)), i)
				f.look = PI * 0.5


func _count(g: Dictionary) -> int:
	if g.type == "hive":
		return g.n
	owed.group = owed.get("group", 0.5) + g.n * level.more
	var more := floori(owed.group)
	owed.group -= more
	return g.n + more


func _prey(f: Foe) -> Vector2:
	return Vector2(p.x, p.y) if f.type == "lancer" else home()


func _act(f: Foe, dt: float) -> void:
	var you := Vector2(p.x, p.y) - Vector2(f.x, f.y)
	f.look = rotate_toward(f.look, you.angle() + PI / 2.0, 2.4 * dt)
	if won_for > 0.0 or dead_for > 0.0 or you.length() > 340.0:
		f.wait = maxf(f.wait, 1.0)
		return
	f.wait -= dt * level.pace
	f.known = clampf(1.0 - f.wait / 0.6, 0.0, 1.0)
	if f.wait > 0.0:
		return
	if f.type == "turret":
		f.volleys = (f.volleys + 1) % 3
		_bullet(f, f.look - PI / 2.0, 112.0)
		f.wait = 0.26 if f.volleys > 0 else RELOAD
	elif shielded():
		f.wait = 1.0
	else:
		f.volleys += 1
		for i in 10:
			_bullet(f, i * TAU / 10.0 + f.volleys * 0.31, 98.0)
		f.wait = 2.1


func _harm(f: Foe, n: int) -> void:
	if f.type == "core" and shielded():
		f.near = true
		_tell("shield", "The core is shielded. Destroy the guns around it first.")
		return
	super(f, n)


func _reach(b: Shot) -> void:
	if not _near(b.x, b.y, home().x, home().y, 46.0):
		return
	b.gone = true
	station -= 1
	station_flash = 0.08
	if alarm == 0.0:
		sound.emit("warn")
	alarm = 2.5
	if station <= 0:
		_boom(home().x, home().y, 3.0)
		_fail("Your base was worn down. Turn back when its arrow flashes red, or send it the satellite strike.")


func _kill(f: Foe) -> void:
	super(f)
	if not f.ground:
		return
	supplied += 1
	drops.clear()
	if f.type == "core":
		_win()
		return
	p.gun = mini(MAX_GUN, p.gun + 1)
	if level.repair:
		p.hp = HEALTH
	_say(f.x, f.y - 50.0, "Gun destroyed" if shielded() else "The core's shield is down!", -14, 1.8, true)
	sound.emit("good")
	_save()
