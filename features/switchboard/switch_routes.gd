class_name SwitchRoutes
extends RefCounted

const INPUT := {
	"relay": "light",
	"photo": "light",
	"mic": "knock",
	"night": "knock",
	"indicator": "radio",
	"spoon": "radio"
}
const OUTPUT := {
	"relay": "knock",
	"photo": "radio",
	"mic": "radio",
	"night": "light",
	"indicator": "light",
	"spoon": "knock"
}
const SIGNALS := ["light", "knock", "radio"]
const STARTS := [
	["knock", "light", "light"], ["light", "light", "knock"], ["radio", "radio", "knock"]
]
const REWIRE_GOALS := ["light", "light", "radio"]
const GOALS := [
	["light", "radio", "radio"], ["knock", "knock", "radio"], ["knock", "knock", "light"]
]


static func empty() -> Array:
	return [[], [], []]


static func count(rows: Array) -> int:
	return rows[0].size() + rows[1].size() + rows[2].size()


static func owner(rows: Array, id: String) -> int:
	for i in 3:
		if id in rows[i]:
			return i
	return -1


static func outputs(rows: Array) -> Array:
	var result := []
	for path: Array in rows:
		result.append("" if path.is_empty() else OUTPUT[path[-1]])
	return result


static func valid(rows: Variant, starts: Array, complete := false) -> bool:
	if not rows is Array or rows.size() != 3:
		return false
	var used := {}
	for i in 3:
		var path: Variant = rows[i]
		if not path is Array or path.size() > 2 or (complete and path.is_empty()):
			return false
		var source: String = starts[i]
		for id: Variant in path:
			if typeof(id) != TYPE_STRING or INPUT.get(id) != source or used.has(id):
				return false
			used[id] = true
			source = OUTPUT[id]
	return true


static func solved(rows: Variant, starts: Array, goals: Array, quiet: bool) -> bool:
	return (
		valid(rows, starts, true)
		and outputs(rows) == goals
		and (not quiet or "relay" not in rows[2])
	)


# Enumerate all one- and two-item paths, including returns to the starting signal.
static func _paths(source: String, goal: String, prefix: Array) -> Array:
	var choices := []
	for first: String in INPUT:
		if INPUT[first] != source or (not prefix.is_empty() and first != prefix[0]):
			continue
		if OUTPUT[first] == goal and prefix.size() < 2:
			choices.append([first])
		for second: String in INPUT:
			if INPUT[second] != OUTPUT[first] or OUTPUT[second] != goal:
				continue
			if prefix.size() < 2 or prefix[1] == second:
				choices.append([first, second])
	return choices


static func shortest(starts: Array, goals: Array, quiet: bool, draft := [[], [], []]) -> Array:
	var options := []
	for i in 3:
		options.append(_paths(starts[i], goals[i], draft[i]))
	var best := []
	for one: Array in options[0]:
		for two: Array in options[1]:
			for three: Array in options[2]:
				var rows := [one, two, three]
				if (
					solved(rows, starts, goals, quiet)
					and (best.is_empty() or count(rows) < count(best))
				):
					best = rows
	return best
