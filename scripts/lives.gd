class_name Lives extends RefCounted
## The player's lives. A failed mission costs one, and they come back one at a time, also while the game is closed.

const MOST := 5
const REFILL := 15 * 60          ## seconds until one life comes back
const FREE := ["Easy"]           ## difficulties that never use lives

var count := MOST
var since := 0.0                 ## when the life now on its way started refilling
var clock := func() -> float: return Time.get_unix_time_from_system()   ## tests replace this


static func used_on(level: Dictionary) -> bool:
	return level.name not in FREE


## Add the lives that have come back since the last look.
func refill() -> void:
	var now: float = clock.call()
	since = minf(since, now)     # the phone's clock was turned back
	if count < MOST:
		var back := mini(MOST - count, floori((now - since) / REFILL))
		count += back
		since += back * REFILL
	if count == MOST:
		since = now


func lose() -> void:
	refill()
	count = maxi(0, count - 1)


func add() -> void:
	refill()
	count = mini(MOST, count + 1)


## Seconds until the next life
func wait() -> int:
	return ceili(REFILL - (clock.call() - since))


## One line for the player, such as "3 lives. Next in 12:05"
func text() -> String:
	if count == MOST:
		return "%d lives" % count
	return "%s. Next in %d:%02d" % ["No lives" if count == 0 else "1 life" if count == 1 else "%d lives" % count, wait() / 60, wait() % 60]
