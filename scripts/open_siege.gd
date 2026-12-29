extends OpenSim
## An open map where you attack: destroy every stronghold, in any order.
##
## A stronghold glows, fires a burst and then reloads. Nothing gets through a tower, so the towers are cover
## for you, and a machine that charges into one is destroyed.

const RELOAD := 5.2        ## seconds between bursts
const WARN := 1.6          ## how long it glows before one
const BURST := 4
const REACH := 440.0
const CALL := 470.0        ## defenders come once you are this close

var sent := {}             ## how many groups each stronghold has called


func _init(m: Mission) -> void:
	super(m)


func _set_up(keep: Dictionary) -> void:
	sent = {}
	var down: Array = keep.get("down", [])
	for w in mission.waves:
		var f := _machine("fort", Vector2(w.x, w.y), foes.size() + down.size())
		f.i = mission.waves.find(w)
		f.wait = RELOAD
		sent[f.i] = 0
		f.gone = f.i in down
	foes = foes.filter(func(f: Foe) -> bool: return not f.gone)


func _save() -> void:
	super()
	saved.down = range(mission.waves.size()).filter(func(i: int) -> bool: return not foes.any(func(f: Foe) -> bool: return f.type == "fort" and f.i == i and not f.gone))


func progress() -> Array[int]:
	return [supplied, mission.waves.size()]


func _goals(_dt: float) -> void:
	pass


func _send(dt: float) -> void:
	if dead_for > 0.0 or won_for > 0.0:
		return
	var busy := false
	var groups: Array = mission.guards[mini(supplied, mission.guards.size() - 1)]
	for f in foes.duplicate():
		if f.type != "fort" or not _near(f.x, f.y, p.x, p.y, CALL):
			continue
		busy = true
		_tell("fort", "When it glows, get behind a tower. Fire while it reloads.")
		if sent[f.i] < groups.size() and 1.0 - float(f.hp) / f.max_hp >= groups[sent[f.i]].at:
			_group(groups[sent[f.i]], Vector2(f.x, f.y))
			sent[f.i] += 1
	if not busy:
		_wander(dt)


func _act(f: Foe, dt: float) -> void:
	var you := Vector2(p.x, p.y) - Vector2(f.x, f.y)
	f.look = rotate_toward(f.look, you.angle() + PI / 2.0, 2.2 * dt)
	f.known = 0.0
	if won_for > 0.0 or dead_for > 0.0 or you.length() > REACH:
		f.volleys = 0
		f.wait = maxf(f.wait, WARN + 0.5)
		return
	f.wait -= dt * level.pace
	if f.volleys == 0:
		f.known = clampf(1.0 - f.wait / WARN, 0.0, 1.0)
		if f.wait <= 0.0:
			f.volleys = BURST
	elif f.wait <= 0.0:
		f.known = 1.0
		for spread: float in [-0.2, 0.0, 0.2]:
			_bullet(f, f.look - PI / 2.0 + spread, 122.0)
		f.volleys -= 1
		f.wait = 0.4 if f.volleys > 0 else RELOAD
	else:
		f.known = 1.0


func _kill(f: Foe) -> void:
	super(f)
	if f.type != "fort":
		return
	supplied += 1
	drops.clear()
	p.gun = mini(MAX_GUN, p.gun + 1)
	if level.repair:
		p.hp = HEALTH
	fire = fire.filter(func(b: Shot) -> bool: return b.by != "fort")
	_say(f.x, f.y - 60.0, "District free, plane repaired" if level.repair else "District free", -14, 1.8, true)
	sound.emit("good")
	_save()
	if supplied == mission.waves.size():
		_win()
