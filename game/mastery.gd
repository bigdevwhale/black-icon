extends RefCounted

# One optional starting boon per pilgrim. Old saves have no "mastery" entry.
const GIFTS := [
	{"at": 0, "title": "Без дара"},
	{"at": 2, "title": "+15 серебра"},
	{"at": 6, "title": "+4 макс. ОЗ"},
	{"at": 12, "title": "+1 Воля в первом бою"}
]

static func rank(points: int) -> int:
	var level := 0
	for i in GIFTS.size():
		if points >= GIFTS[i].at:
			level = i
	return level

static func record(meta: Dictionary, id: String) -> Dictionary:
	if not meta.has("mastery"):
		meta.mastery = {}
	if not meta.mastery.has(id):
		meta.mastery[id] = {"points": 0, "gift": 0, "wins": 0, "best": -1}
	return meta.mastery[id]

const KIT_AT := 3 # battles won with a pilgrim before the second kit opens

static func kit_open(rec: Dictionary) -> bool:
	return int(rec.points) >= KIT_AT

static func kit(rec: Dictionary) -> int:
	return int(rec.get("kit", 0)) if kit_open(rec) else 0

static func apply_gift(s: Dictionary, rec: Dictionary) -> void:
	s.gift = clampi(int(rec.gift), 0, rank(int(rec.points)))
	s.earned = 0
	match s.gift:
		1: s.silver += 15
		2:
			s.maxHp += 4
			s.hp += 4

static func collect(meta: Dictionary, s: Dictionary) -> bool:
	var rec := record(meta, s.classId)
	var before := rank(int(rec.points))
	var total := int(s.stats.battlesWon)
	var delta := maxi(0, total - int(s.get("earned", 0)))
	rec.points += delta
	s.earned = total
	if s.screen == "victory" and not s.get("victoryCounted", false):
		s.victoryCounted = true
		rec.wins += 1
		rec.best = maxi(int(rec.best), int(s.vow))
	return rank(int(rec.points)) > before

static func progress(rec: Dictionary) -> String:
	var level := rank(int(rec.points))
	if level == GIFTS.size() - 1:
		return "Все дары открыты  ·  %d побед в боях" % int(rec.points)
	var next: Dictionary = GIFTS[level + 1]
	return "Бои  %d / %d   ·   Далее  %s" % [int(rec.points), int(next.at), next.title]
