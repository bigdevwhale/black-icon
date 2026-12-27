extends RefCounted

# Things found between pilgrimages. Everything here is an addition: nothing from the base game is locked.
# "stat" is counted across all runs; see totals().
const LIST := [
	{"id": "leech_jar", "kind": "card", "stat": "battles", "need": 3},
	{"id": "midnight_bath", "kind": "event", "stat": "battles", "need": 8},
	{"id": "bear_paw", "kind": "card", "stat": "elites", "need": 1},
	{"id": "hermit_lamp", "kind": "oklad", "stat": "bosses", "need": 1},
	{"id": "blood_knot", "kind": "card", "stat": "stitched", "need": 3},
	{"id": "frozen_tear", "kind": "card", "stat": "battles", "need": 15},
	{"id": "ice_lace", "kind": "event", "stat": "stitched", "need": 8},
	{"id": "bell_tongue", "kind": "card", "stat": "bosses", "need": 3},
	{"id": "raven_market", "kind": "event", "stat": "battles", "need": 25},
	{"id": "raven_coin", "kind": "oklad", "stat": "elites", "need": 4},
	{"id": "forty_candles", "kind": "card", "stat": "bosses", "need": 6},
	{"id": "star_tower", "kind": "event", "stat": "wins", "need": 1},
	{"id": "wolf_frame", "kind": "oklad", "stat": "wins", "need": 2},
	{"id": "hollow_needle", "kind": "oklad", "stat": "stitched", "need": 12},
	{"id": "stopped_pendulum", "kind": "oklad", "stat": "bosses", "need": 9},
	{"id": "blood_candle", "kind": "oklad", "stat": "battles", "need": 40}
]
const TASKS := {
	"battles": "Выиграть боёв",
	"elites": "Победить элитных стражей",
	"bosses": "Победить боссов",
	"stitched": "Сшить пар карт",
	"wins": "Пройти поход"
}
const KINDS := {"card": "Карта", "event": "Встреча", "oklad": "Талисман"}
# Run counters that are added to the profile as the run goes on
const RUN_STATS := {"elites": "elites", "bosses": "bosses", "stitched": "sewn"}

static func totals(meta: Dictionary) -> Dictionary:
	var feats: Dictionary = meta.get("feats", {})
	var out := {"wins": int(meta.get("wins", 0)), "battles": 0}
	for id in meta.get("mastery", {}): # counted since long before discoveries existed
		out.battles += int(meta.mastery[id].points)
	for key in RUN_STATS:
		out[key] = int(feats.get(key, 0))
	return out

static func unlocked(meta: Dictionary) -> Array:
	var sums := totals(meta)
	return LIST.filter(func(d): return int(sums[d.stat]) >= int(d.need)).map(func(d): return d.id)

# Adds what the run has done since the last call; returns newly found entries.
static func collect(meta: Dictionary, s: Dictionary) -> Array:
	if not meta.has("feats"):
		meta.feats = {}
	var counted: Dictionary = s.get("counted", {})
	for key in RUN_STATS:
		var now := int(s.stats.get(RUN_STATS[key], 0))
		meta.feats[key] = int(meta.feats.get(key, 0)) + maxi(0, now - int(counted.get(key, 0)))
		counted[key] = now
	s.counted = counted
	var have: Array = s.get("unlocks", [])
	var all := unlocked(meta)
	var fresh := LIST.filter(func(d): return d.id in all and not d.id in have)
	s.unlocks = all
	var found: Array = s.get("found", [])
	for d in fresh:
		found.append(d.id)
	s.found = found
	return fresh

static func title(d: Dictionary, data) -> String:
	match String(d.kind):
		"card": return data.CARDS[d.id].face.name
		"event":
			for e in data.EVENTS:
				if e.id == d.id:
					return e.title
		"oklad":
			for o in data.OKLADS:
				if o.id == d.id:
					return o.name
	return ""

static func entry(id: String) -> Dictionary:
	for d in LIST:
		if d.id == id:
			return d
	return {}
