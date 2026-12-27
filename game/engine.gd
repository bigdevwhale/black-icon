extends RefCounted

# Deterministic Combat, Stitching, Candle Zones & Roguelike Progression Engine («Чёрная Икона»)

const DataScript = preload("res://game/data.gd")
const SAVE_PATH := "user://black_icon_run.json"
const META_PATH := "user://black_icon_meta.json"

# Balance knobs
const FOE_HP_MULT := 1.24
const FOE_ATK_BONUS := 1
const SINEATER_PHOBIA_DMG := 1
const MAX_CHIMERA_COST := 3
const Lore = preload("res://game/lore.gd")

const STITCH_SCALE_CAP := 3 # needles count at most this many Chimeras
const STITCHED_LORE := "Две карты сшиты алой нитью. Обе срабатывают за одну цену."
const FIGHTS_PER_ACT := 2 # fights required before the act boss
const MAP_STEPS := 5
const FIRST_FIGHT := ["birch_wolf", "poludnitsa"] # a guided run and the very first run always open with these two
const OMEN_AFTER := 2 # fights won in act 1 before the Reverse is shown to a run that has not met it
const OMEN_MADNESS := 55
const HEART_WARD := 5 # Ward per unspent Will from the wax heart
# What each vow from 0 to 5 adds: foes' health, their blows, and the rest a pilgrim gets
const VOW_HP := [0.0, 0.07, 0.12, 0.18, 0.25, 0.34]
const VOW_ATK := [0, 0, 1, 1, 2, 2]
const VOW_ATK_GROW := [0, 0, 0, 0, 0, 1] # and this much more with each act
const VOW_WIN_HEAL := [4, 4, 4, 4, 0, 0]
const VOW_ACT_HEAL := [0.3, 0.3, 0.3, 0.3, 0.3, 0.15]
# ...and the rules a vow adds, from this vow up
const VOW_MELT := 2 # every third turn the candle loses 1 Light
const VOW_WEB := 3 # the deck starts with a Phobia
const VOW_GUARD := 4 # elites and bosses open with this much Ward
const GUARD_WARD := 10
const LAST_ACT := 3 # the pilgrimage may end here; act 4 lies behind the broken icon
# Silver: first price and how much dearer each next time is
const REROLL_PRICE := 15
const RESTOCK_PRICE := 20
const POTION_PRICE := 30
const POTION_HEAL := 0.25
const PURGE_STEP := 12
# The raven coin: +1 damage for this much silver in the purse, up to a limit
const COIN_STEP := 40
const COIN_MAX := 4
const ACT_HP_STEP := 0.50
const ACT_ATK_STEP := 3
const AIDE_HP := 0.85
const AIDE_ATK := 2
const DARK_ATK := 4
const IZ_ATK := 3 # the price of the Reverse: every blow is this much harder there
const FIT_HURT := 10 # HP a black fit takes
const DARK_BLIGHT := 1 # extra Blight the Whisperer's spells leave on a foe in the dark
const FIT_LEFT := 30 # Morok after a black fit: back on the Face for a while
const IZ_PULL := 8 # and it pulls you deeper: Morok grows by this much at the end of every turn spent there
# Act 1 stops being gentle once the first fight is won
const ACT1_ATK := 4
const ACT1_HP := 0.30
# The very first pilgrimage is spared most of that
const NOVICE_ATK := 2
const NOVICE_HP := 0.12
const NOVICE_ELITE_HP := 1.15
const NOVICE_ELITE_ATK := 3
# ...and its ordinary fights are rougher still for a player who has already won a pilgrimage
const VETERAN_ATK := 3
const VETERAN_HP := 0.15
# The masters of the late acts stand alone, so they must outweigh the companies on the way to them
const LATE_BOSS_HP := {3: 0.15, 4: 0.30}
const LATE_BOSS_ATK := {3: 1, 4: 3}
const DEEP_HP := 0.90 # ordinary foes behind the icon: three steps, no time to recover
const DEEP_ATK := 1
const SEAM_PICK := -2 # "sew instead of taking a card" after an elite
const OWN_CARD := 0.5 # how often an offer is sure to hold a card of the pilgrim's own trade
const SEAM_PRICE := 40
const BLOOD_WILL := 4 # HP per missing Will with the blood candle
const KEPT_WARD := 15 # most Ward the iron tongue carries over
const CASE_MADNESS := 8
const CASE_WILL := 1 # the two-faced case: both sides at once are worth more than any Morok, so they cost Will
# Foes grow with every act, so cards found later come tempered: this much more damage and Ward
const TEMPER := [0, 1, 3, 5, 6]
const ELITE_TEMPER := 2 # and this much more from an elite
const ELITE_SILVER := 38
const ELITE1_HP := 1.25 # an elite of the first act is a risk to weigh, not a gift
const ELITE1_ATK := 4
const PACK_GUARD := 0.7 # the Shepherd's share of a blow while his pack lives
const HELM_ATK := 2 # the Helmsman: per card left in hand...
const HELM_MAX := 6
const MOTHER_ATK := 4
const PAINTER_ATK := 3
const SNUFFER_DMG := 6 # the Candlebearer's second tool: damage per Light put out
const TOOL_WARD := 6 # Ward from the Iconographer's brush and the Stitcher's spindle

var uid_seq := 1
var rng := RandomNumberGenerator.new()
var tape = null # set to [] before end_turn to have the foes' turn written down blow by blow

func _init() -> void:
	rng.randomize()

func next_uid(prefix := "c") -> String:
	uid_seq += 1
	return "%s_%d_%d" % [prefix, uid_seq, rng.randi_range(100, 999)]

func make_card(card_id: String, seal := "", perm_bonus := 0) -> Dictionary:
	var tpl: Dictionary = DataScript.CARDS[card_id]
	return {
		"uid": next_uid("card"),
		"id": tpl.id,
		"cost": int(tpl.cost),
		"suit": String(tpl.suit),
		"art": tpl.art.duplicate(),
		"rarity": String(tpl.rarity),
		"target": String(tpl.target),
		"isPhobia": bool(tpl.get("isPhobia", false)),
		"isMimic": bool(tpl.get("isMimic", false)),
		"isToken": bool(tpl.get("isToken", false)),
		"onDraw": tpl.get("onDraw", {}).duplicate(true),
		"onTurnEnd": tpl.get("onTurnEnd", {}).duplicate(true),
		"face": tpl.face.duplicate(true),
		"reverse": tpl.reverse.duplicate(true),
		"lore": String(tpl.get("lore", "")),
		"seal": seal,
		"permBonus": perm_bonus,
		"tempBonus": 0,
		"stitched": false,
		"stitchCount": 0,
		"parts": [tpl.art.duplicate()],
		"knot": {},
		"webbed": false,
		"disguise": {}
	}

func find_knot(suit_a: String, suit_b: String) -> Dictionary:
	for k in DataScript.KNOT_SYNERGIES:
		if (k.a == suit_a and k.b == suit_b) or (k.a == suit_b and k.b == suit_a):
			return k.duplicate(true)
	return DataScript.DEFAULT_KNOT.duplicate(true)

func merge_fx(fx_a: Dictionary, fx_b: Dictionary, knot_fx: Dictionary) -> Dictionary:
	var res := {}
	var num_keys := [
		"dmg", "allDmg", "ward", "heal", "selfDmg", "light", "madness",
		"draw", "will", "blight", "allBlight", "burn", "allBurn", "daze",
		"lightBonus", "darkBonus", "scaleStitches", "scalePhobias",
		"nextTurnWill", "gildHand", "drawOnIznanka", "perSealed", "perPlayed", "gainPhobia"
	]
	for src in [fx_a, fx_b, knot_fx]:
		for k in num_keys:
			if src.has(k):
				res[k] = int(res.get(k, 0)) + int(src[k])
		if src.has("bonusPower"):
			var bp := int(src.bonusPower)
			if res.has("dmg"):
				res["dmg"] = int(res["dmg"]) + bp
			elif res.has("allDmg"):
				res["allDmg"] = int(res["allDmg"]) + bp
			else:
				res["ward"] = int(res.get("ward", 0)) + bp
		for flag in ["threadTarget", "threadAll", "burnHandCard", "consumePhobia", "doubleBlightDark", "doubleBlightAll", "clearWebs", "exhaust", "detonate", "spreadBlight", "wardStrike", "sewHand"]:
			if src.get(flag, false):
				res[flag] = true
		if src.has("addToken"):
			res["addToken"] = src["addToken"]
	return res

func short_stem(title: String) -> String:
	var parts := title.split(" ")
	return parts[0] if parts.size() > 0 else title

# The seam costs +1 Will over the dearer half; a free (0-cost) half joins without surcharge.
# The Stitcher sews plain cards for nothing extra, but pays like everyone to sew a Chimera again.
func chimera_cost(card_a: Dictionary, card_b: Dictionary, free_seam := false) -> int:
	var hi := maxi(int(card_a.cost), int(card_b.cost))
	var again: bool = card_a.get("stitched", false) or card_b.get("stitched", false)
	if (again or not free_seam) and mini(int(card_a.cost), int(card_b.cost)) > 0:
		hi += 1
	return mini(MAX_CHIMERA_COST, hi)

func stitch_cards(card_a: Dictionary, card_b: Dictionary, bonus_seal := "", free_seam := false, preview := false) -> Dictionary:
	var knot := find_knot(card_a.suit, card_b.suit)
	var cost := chimera_cost(card_a, card_b, free_seam)
	var target := "enemy" if (card_a.target == "enemy" or card_b.target == "enemy") else "self"
	var top_art: Array = card_a.parts[0] if card_a.parts.size() > 0 else card_a.art
	var bot_art: Array = card_b.parts[card_b.parts.size() - 1] if card_b.parts.size() > 0 else card_b.art
	var seal := bonus_seal
	if seal == "":
		seal = card_a.seal if card_a.seal != "" else card_b.seal

	return {
		"uid": "preview" if preview else next_uid("chimera"),
		"id": "chimera_" + String(card_a.id) + "_" + String(card_b.id),
		"cost": cost,
		"suit": card_a.suit,
		"art": top_art.duplicate(),
		"rarity": "chimera",
		"target": target,
		"isPhobia": false,
		"isMimic": false,
		"isToken": false,
		"onDraw": {},
		"onTurnEnd": {},
		"face": {
			"name": short_stem(card_a.face.name) + " · " + short_stem(card_b.face.name),
			"fx": merge_fx(card_a.face.fx, card_b.face.fx, knot.fx)
		},
		"reverse": {
			"name": short_stem(card_a.reverse.name) + " · " + short_stem(card_b.reverse.name),
			"fx": merge_fx(card_a.reverse.fx, card_b.reverse.fx, knot.fx)
		},
		"lore": STITCHED_LORE,
		"seal": seal,
		"permBonus": int(card_a.get("permBonus", 0)) + int(card_b.get("permBonus", 0)),
		"tempBonus": 0,
		"stitched": true,
		"stitchCount": int(card_a.get("stitchCount", 0)) + int(card_b.get("stitchCount", 0)) + 1,
		"parts": [top_art.duplicate(), bot_art.duplicate()],
		"knot": knot,
		"webbed": false,
		"disguise": {}
	}

func has_oklad(s: Dictionary, oklad_id: String) -> bool:
	for o in s.get("oklads", []):
		if o.id == oklad_id:
			return true
	return false

func is_iznanka(s: Dictionary) -> bool:
	return int(s.get("madness", 0)) >= 50

func get_zone_lighting(candle: int, slot: int) -> String:
	if slot == 0:
		return "lit" if candle >= 2 else ("dusk" if candle == 1 else "dark")
	if slot == 1:
		return "lit" if candle >= 4 else ("dusk" if candle >= 2 else "dark")
	return "lit" if candle >= 5 else ("dusk" if candle == 4 else "dark")

func count_phobias(s: Dictionary) -> int:
	var n := 0
	if s.has("battle") and not s.battle.is_empty():
		for pile in [s.battle.hand, s.battle.drawPile, s.battle.discardPile]:
			for c in pile:
				if c.isPhobia:
					n += 1
		return n
	for c in s.get("deck", []):
		if c.isPhobia:
			n += 1
	return n

func count_stitched(s: Dictionary) -> int:
	var n := 0
	if s.has("battle") and not s.battle.is_empty():
		for pile in [s.battle.hand, s.battle.drawPile, s.battle.discardPile]:
			for c in pile:
				if c.stitched:
					n += 1
		return n
	for c in s.get("deck", []):
		if c.stitched:
			n += 1
	return n

func has_omen(s: Dictionary, id: String) -> bool:
	return String(s.get("omen", "")) == id

# HP asked for the Will a card lacks; 0 if there is enough, -1 if the card cannot be played
func blood_price(s: Dictionary, card: Dictionary) -> int:
	var lack := card_cost(s, card) - int(s.battle.will)
	if lack <= 0:
		return 0
	return lack * BLOOD_WILL if has_oklad(s, "blood_candle") and int(s.hp) > lack * BLOOD_WILL else -1

# Damage that depends on the moment: seals in hand and cards already played this turn
func live_bonus(s: Dictionary, card: Dictionary, fx: Dictionary) -> int:
	var b: Dictionary = s.get("battle", {})
	if b.is_empty():
		return 0
	var sealed: int = b.hand.filter(func(c): return c.seal != "" and c.uid != card.uid).size()
	return sealed * int(fx.get("perSealed", 0)) + int(b.playedThisTurn) * int(fx.get("perPlayed", 0))

func card_cost(s: Dictionary, card: Dictionary) -> int:
	var c := _plain_cost(s, card)
	if not card.get("isPhobia", false) and has_oklad(s, "two_faced_case") and not s.get("battle", {}).is_empty() and int(s.battle.playedThisTurn) == 0:
		c = maxi(c, mini(MAX_CHIMERA_COST, c + CASE_WILL))
	return c

func _plain_cost(s: Dictionary, card: Dictionary) -> int:
	if card.stitched and has_oklad(s, "hollow_needle"):
		return 0 # it burns once played, so it cannot be replayed endlessly
	var c := int(card.cost)
	if card.seal == "blood":
		c -= 1
	if card.stitched and has_oklad(s, "paraskeva_needle"):
		c -= 1
	# Discounts never make a paid Chimera free: a free one could be replayed endlessly. One sewn twice keeps 2 Will.
	var least := mini(2 if int(card.get("stitchCount", 0)) > 1 else 1, int(card.cost)) if card.stitched else 0
	return maxi(least, c)

# Damage a needle gains from Chimeras in the deck ("extra" counts the card being resolved)
func stitch_scaling(s: Dictionary, fx: Dictionary, extra := 0) -> int:
	return mini(STITCH_SCALE_CAP, count_stitched(s) + extra) * int(fx.get("scaleStitches", 0))

func is_wounded(foe: Dictionary) -> bool:
	return not foe.is_empty() and int(foe.hp) * 2 <= int(foe.maxHp)

func scaled_power(s: Dictionary, card: Dictionary, base_val: int, kind: String, zone_light := "", wounded := false) -> int:
	if base_val <= 0:
		return 0
	var v := base_val + int(card.get("permBonus", 0)) + int(card.get("tempBonus", 0))
	if not s.is_empty():
		if s.get("classId", "") == "iconographer" and card.seal != "":
			v += 3
		if card.stitched and has_oklad(s, "paraskeva_needle"):
			v += 4
		if card.stitched and has_omen(s, "red_moon"):
			v += 3
		if kind == "dmg":
			if has_oklad(s, "rot_flame"):
				v = maxi(1, v - 2)
			if has_oklad(s, "raven_coin"):
				v += mini(COIN_MAX, int(s.silver) / COIN_STEP)
			if s.get("classId", "") == "sineater":
				v += count_phobias(s) * SINEATER_PHOBIA_DMG
			if zone_light == "lit" and has_oklad(s, "old_believer_crown"):
				v += 4
			if wounded and has_oklad(s, "wolf_frame"):
				v += 4
	if card.seal == "gold":
		v = int(round(v * 1.5))
	if kind == "dmg" and zone_light == "dark" and has_oklad(s, "seven_eyes"):
		v = maxi(v + 4, int(round(v * 1.45)))
	return maxi(0, v)

# Damage printed on the card, before modifiers that depend on the target.
func card_damage(s: Dictionary, card: Dictionary, fx: Dictionary) -> int:
	var damage := scaled_power(s, card, int(fx.dmg), "dmg")
	if fx.has("scaleStitches"):
		damage += stitch_scaling(s, fx)
	if fx.has("scalePhobias"):
		damage += count_phobias(s) * int(fx.scalePhobias)
	return damage + live_bonus(s, card, fx)

func card_face_chips(s: Dictionary, card: Dictionary, side_iz: bool) -> Array:
	var view: Dictionary = card.disguise if (not card.get("disguise", {}).is_empty() and not side_iz) else card
	var side: Dictionary = view.reverse if side_iz else view.face
	var fx: Dictionary = side.fx
	var chips := []

	if fx.has("dmg"):
		var d := card_damage(s, view, fx)
		chips.append({"icon": "sword", "text": str(d), "col": Color("f39a8e")})
	elif fx.has("allDmg"):
		var d := scaled_power(s, view, int(fx.allDmg), "dmg")
		chips.append({"icon": "sword", "text": "%d всем" % d, "short": str(d), "all": true, "col": Color("f39a8e")})

	if fx.has("ward"):
		var w := scaled_power(s, view, int(fx.ward), "ward")
		chips.append({"icon": "ward", "text": str(w), "col": Color("9ccfe0")})
	if fx.has("blight") or fx.has("allBlight"):
		var bl := int(fx.get("blight", fx.get("allBlight", 0)))
		chips.append({"icon": "blight", "text": str(bl), "all": fx.has("allBlight"), "col": Color("9ad48f")})
	if fx.has("burn") or fx.has("allBurn"):
		var bn := int(fx.get("burn", fx.get("allBurn", 0)))
		chips.append({"icon": "burn", "text": str(bn), "all": fx.has("allBurn"), "col": Color("f5b267")})
	# Words stand on a plate only when the card has no number: otherwise their icon goes to the foot
	if chips.is_empty() and (fx.get("threadTarget", false) or fx.get("threadAll", false)):
		chips.append({"icon": "thread", "text": "Нить", "short": "", "col": Color("f58b84")})
	if chips.is_empty() and fx.has("daze"):
		chips.append({"icon": "daze", "text": "−40%", "short": "", "col": Color("d5b3f2")})
	if chips.size() < 2 and fx.has("heal"):
		chips.append({"icon": "heart", "text": "+%d" % int(fx.heal), "col": Color("f29a94")})
	if chips.size() < 2 and fx.has("will"):
		chips.append({"icon": "will", "text": "+%d энергии" % int(fx.will), "short": "+%d" % int(fx.will), "col": Color("ffe29a")})
	if chips.size() < 2 and fx.has("draw"):
		chips.append({"icon": "deck", "text": "+%d" % int(fx.draw), "col": Color("e8ca88")})
	if chips.is_empty():
		chips.append({"icon": "eye", "text": "Сжечь" if fx.get("exhaust", false) else "Эффект", "col": Color("bdaea0")})
	return chips.slice(0, 2)

# Effects that found no room on the two chips or the cost plates: their icons go to the foot of the card
func card_more_icons(s: Dictionary, card: Dictionary, side_iz: bool) -> Array:
	var shown := (card_face_chips(s, card, side_iz) + card_drawbacks(card, side_iz)).map(func(c): return c.icon)
	var out := []
	for row in effect_rows(s, card, side_iz):
		var icon := inline_icon(row)
		if icon != "" and not icon in shown and not icon in out:
			out.append(icon)
	return out.slice(0, 4)

# Derive icons from effect IDs, never from the language or spelling of a label.
func inline_icon(row: Array) -> String:
	return "" if row[0] in ["oklad", "eye"] or row[3] in ["exhaust", "mirror_shard"] else String(row[0])

# Costs a card inflicts on its owner, shown as warning plates on the card art
func card_drawbacks(card: Dictionary, side_iz: bool) -> Array:
	var fx: Dictionary = (card.reverse if side_iz else card.face).fx
	var out := []
	if int(fx.get("madness", 0)) > 0:
		out.append({"icon": "mirror", "text": "+%d" % int(fx.madness)})
	var blood := int(fx.get("selfDmg", 0)) + (2 if card.get("seal", "") == "blood" else 0)
	if blood > 0:
		out.append({"icon": "heart", "text": "-%d" % blood})
	if int(fx.get("light", 0)) < 0:
		out.append({"icon": "candle", "text": "%d" % int(fx.light)})
	return out

# One source for the board, the large card and its help links.
# [icon, action, short hover hint, topic]. The action may change without breaking the link.
func _effect(topic: String, action: String, hint := "", icon := "") -> Array:
	return [Lore.TERMS[topic].icon if icon == "" else icon, action, hint, topic]

func _draw_text(count: int) -> String:
	if count == 1:
		return "+1 карта"
	return ("+%d карты" if count in [2, 3, 4] else "+%d карт") % count

func effect_rows(s: Dictionary, card: Dictionary, side_iz: bool, brief := false) -> Array:
	var side: Dictionary = card.reverse if side_iz else card.face
	var fx: Dictionary = side.fx
	var rows := []
	if fx.has("dmg"):
		rows.append(_effect("damage", "%d урона" % card_damage(s, card, fx)))
	if fx.has("allDmg"):
		rows.append(_effect("damage", "%d урона всем" % scaled_power(s, card, int(fx.allDmg), "dmg")))
	# These bonuses are already in the number above. Only spell out the formula on closer inspection.
	if not brief:
		if fx.has("scaleStitches"):
			rows.append(_effect("chimera", "Учтено по %d за сшитую карту (до %d карт)" % [int(fx.scaleStitches), STITCH_SCALE_CAP], "", "sword"))
		if fx.has("scalePhobias"):
			rows.append(_effect("phobia", "Учтено по %d за Фобию" % int(fx.scalePhobias), "", "sword"))
		if fx.has("perSealed"):
			rows.append(_effect("seal", "Учтено по %d за другую карту с печатью в руке" % int(fx.perSealed), "", "sword"))
		if fx.has("perPlayed"):
			rows.append(_effect("turn", "Учтено по %d за карту, сыгранную в этот ход" % int(fx.perPlayed), "", "sword"))
	if fx.has("lightBonus"):
		rows.append(_effect("zones", "+%d урона на свету" % int(fx.lightBonus), "", "sword"))
	if fx.has("darkBonus"):
		rows.append(_effect("zones", "+%d урона в темноте" % int(fx.darkBonus), "", "sword"))
	if fx.has("ward"):
		rows.append(_effect("ward", "+%d щита" % scaled_power(s, card, int(fx.ward), "ward"), "до следующего хода"))
	if fx.get("wardStrike", false):
		rows.append(_effect("ward", "Урон равен вашему щиту", "", "sword"))
	if fx.has("blight"):
		rows.append(_effect("blight", "%d яда" % int(fx.blight), "сквозь щит в конце хода"))
	if fx.has("allBlight"):
		rows.append(_effect("blight", "%d яда всем" % int(fx.allBlight), "сквозь щит в конце хода"))
	if fx.get("doubleBlightDark", false):
		rows.append(_effect("blight", "В темноте яд ×2"))
	if fx.get("doubleBlightAll", false):
		rows.append(_effect("blight", "Яд цели ×2"))
	if fx.get("spreadBlight", false):
		rows.append(_effect("blight", "Половина яда цели — остальным"))
	if fx.has("burn"):
		rows.append(_effect("burn", "%d огня" % int(fx.burn), "в конце хода, щит защищает"))
	if fx.has("allBurn"):
		rows.append(_effect("burn", "%d огня всем" % int(fx.allBurn), "в конце хода, щит защищает"))
	if fx.get("detonate", false):
		rows.append(_effect("burn", "Огонь бьёт сразу ×2, остаётся половина"))
	if fx.has("daze"):
		var turns := int(fx.daze)
		var duration := "Удар врага −40%% на %d хода" if turns < 5 else "Удар врага −40%% на %d ходов"
		rows.append(_effect("daze", "Удар врага −40%" if turns == 1 else duration % turns))
	if fx.get("threadAll", false):
		rows.append(_effect("thread", "Связать всех врагов", "остальным достанется 50% удара"))
	elif fx.get("threadTarget", false):
		rows.append(_effect("thread", "Связать цель нитью", "нужны двое связанных врагов"))
	if fx.has("heal"):
		rows.append(_effect("hp", "Лечит %d ОЗ" % int(fx.heal)))
	if fx.has("selfDmg"):
		rows.append(_effect("hp", "Вы теряете %d ОЗ" % int(fx.selfDmg)))
	if fx.has("will"):
		rows.append(_effect("will", "+%d энергии" % int(fx.will)))
	if fx.has("nextTurnWill"):
		rows.append(_effect("will", "+%d энергии в следующий ход" % int(fx.nextTurnWill)))
	var pulls := int(fx.get("draw", 0)) + (int(fx.get("drawOnIznanka", 0)) if side_iz else 0)
	if pulls > 0:
		rows.append(_effect("draw", _draw_text(pulls)))
	var light := int(fx.get("light", 0))
	if light != 0:
		rows.append(_effect("candle", ("%+d Свет" if absi(light) == 1 else "%+d Света") % light))
	if int(fx.get("madness", 0)) != 0:
		rows.append(_effect("madness", "%+d Морока" % int(fx.madness), "при 50 карты перевернутся"))
	if fx.has("gildHand"):
		rows.append(_effect("seal", "Позолотить лучшую карту" if int(fx.gildHand) == 1 else "Позолотить лучшие карты ×%d" % int(fx.gildHand), "урон и щит ×1,5"))
	if fx.get("sewHand", false):
		rows.append(_effect("chimera", "Сшить две карты слева на этот бой", "", "thread"))
	if fx.get("burnHandCard", false):
		rows.append(_effect("exhaust", "Сжечь карту из руки", "сначала Фобию, иначе левую"))
	if fx.get("consumePhobia", false):
		rows.append(_effect("phobia", "Сжечь Фобию и получить 1 энергию", "", "eye"))
	if fx.get("gainPhobia", 0):
		rows.append(_effect("phobia", "«Трупный озноб» в сброс ×%d" % int(fx.gainPhobia), "", "eye"))
	if fx.get("clearWebs", false):
		rows.append(_effect("web", "Освободить все карты"))
	if fx.get("addToken", "") == "mirror_shard":
		rows.append(_effect("mirror_shard", "+Осколок зеркала"))
	if fx.get("addToken", "") == "sacred_ash":
		rows.append(_effect("sacred_ash", "+Священный пепел"))
	if fx.get("exhaust", false):
		rows.append(_effect("exhaust", "Сгорает", "до конца боя"))
	return rows

func describe_full_rules(s: Dictionary, card: Dictionary, side_iz: bool) -> String:
	return " · ".join(effect_rows(s, card, side_iz).map(func(row): return row[1]))

func card_terms(card: Dictionary, sides := [false, true]) -> Array:
	var out := ["phobia"] if card.isPhobia else []
	for iz in sides:
		for row in effect_rows({}, card, iz):
			if not row[3] in out:
				out.append(row[3])
	return out

# A pilgrim as equipped: kit 1 is the second tool and starting deck
static func kit_class(class_id: String, kit := 0) -> Dictionary:
	var cls: Dictionary = DataScript.CLASSES[0]
	for c in DataScript.CLASSES:
		if c.id == class_id:
			cls = c
			break
	return cls.merged(DataScript.KITS[cls.id], true) if kit == 1 else cls

func create_run(class_id: String, vow := 0, fallen_echo := {}, with_intro := false, tutorial_on := false, kit := 0) -> Dictionary:
	var cls := kit_class(class_id, kit)
	var deck := []
	for cid in cls.deck:
		deck.append(make_card(cid))
	if cls.stitch.size() == 2:
		deck.append(stitch_cards(make_card(cls.stitch[0]), make_card(cls.stitch[1]))) # the first seam is paid in full, or it decides every early fight
	var mhp := maxi(40, int(cls.hp) - (5 if vow >= 3 else 0))
	var s := {
		"classId": cls.id,
		"className": cls.name,
		"kit": kit,
		"vow": vow,
		"act": 1,
		"step": 0,
		"map": [],
		"trail": [],
		"lane": -1,
		"unlocks": [],
		"hp": mhp,
		"maxHp": mhp,
		"silver": 30 if vow >= 2 else 45,
		"baseLight": int(cls.light),
		"madness": clampi(int(cls.madness) + vow * 4, 0, 85),
		"deck": deck,
		"oklads": [],
		"pathBelt": [],
		"landChoices": [],
		"selectedLand": 0,
		"screen": "class_intro" if with_intro else "fate",
		"introStage": 0,
		"tutorial": tutorial_on,
		"tutStep": "fate_intro" if tutorial_on else "",
		"tutSeen": {},
		"battle": {},
		"reward": {},
		"shop": {},
		"currentEvent": {},
		"fallenEcho": fallen_echo,
		"stitchBonusSeal": "",
		"pendingCombo": "",
		"stats": {
			"battlesWon": 0,
			"cardsStitched": 1 if cls.stitch.size() == 2 else 0,
			"bellsRung": 0
		}
	}
	if vow >= VOW_WEB:
		s.deck.append(make_card("phobia_web"))
	plan_bosses(s, [])
	roll_fate_choices(s)
	return s

# Draws one master for every act, sparing the player those of the last pilgrimage
func plan_bosses(s: Dictionary, last: Array) -> void:
	s.bosses = []
	for act in DataScript.BOSSES:
		var pool: Array = DataScript.BOSSES[act].filter(func(id): return not id in last)
		if pool.is_empty():
			pool = DataScript.BOSSES[act]
		s.bosses.append(pool[rng.randi_range(0, pool.size() - 1)])

func boss_of(s: Dictionary, act: int) -> String:
	var plan: Array = s.get("bosses", []) # a run saved before there was a choice has none
	return String(plan[act - 1]) if plan.size() >= act else String(DataScript.BOSSES[act][0])

func set_omen(s: Dictionary, id: String) -> void:
	s.omen = id
	match id:
		"relic_tide":
			s.maxHp = int(s.maxHp) - 8
			s.hp = mini(int(s.hp), int(s.maxHp))
			var avail := loot_oklads(s).filter(func(o): return not o.has("curse"))
			add_oklad(s, avail[rng.randi_range(0, avail.size() - 1)].id)
		"mirror_frost":
			s.madness = maxi(50, int(s.madness))

func apply_intro_choice(s: Dictionary, fx: Dictionary) -> void:
	if fx.has("silver"):
		s.silver = int(s.silver) + int(fx.silver)
	if fx.has("max_hp"):
		var dh := int(fx.max_hp)
		s.maxHp = int(s.maxHp) + dh
		s.hp = mini(int(s.maxHp), int(s.hp) + dh)
	if fx.has("hp"):
		s.hp = clampi(int(s.hp) + int(fx.hp), 1, int(s.maxHp))
	if fx.has("madness"):
		s.madness = clampi(int(s.madness) + int(fx.madness), 0, 95)
	if fx.has("add_card"):
		var nc := make_card(String(fx.add_card), "", int(fx.get("bonus", 0)))
		s.deck.append(nc)
	if fx.has("buff_chimera"):
		for c in s.deck:
			if bool(c.get("stitched", false)):
				c.permBonus = int(c.get("permBonus", 0)) + int(fx.buff_chimera)
				break
	if fx.has("buff_card"):
		var target_id := String(fx.buff_card)
		for c in s.deck:
			if String(c.id) == target_id:
				c.permBonus = int(c.get("permBonus", 0)) + int(fx.get("bonus", 2))
				break
	if fx.has("seal_card") and fx.has("seal"):
		var target_id := String(fx.seal_card)
		var applied := false
		for c in s.deck:
			if String(c.id) == target_id and String(c.seal) == "":
				c.seal = String(fx.seal)
				applied = true
				break
		if not applied:
			seal_random_card(s, String(fx.seal))
	s.screen = "fate"

func shuffle_array(arr: Array) -> Array:
	var out := arr.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out

func roll_fate_choices(s: Dictionary) -> void:
	s.selectedLand = 0
	if s.get("map", []).is_empty():
		s.map = build_act_map(int(s.act))
		s.trail = []
		s.lane = -1
	if int(s.step) >= map_steps(s):
		s.landChoices = [boss_land(s)]
		return

	scout_map(s)
	var lanes: Array = [0, 1, 2].filter(func(l): return not s.map[int(s.step)][l].is_empty())
	if int(s.lane) >= 0:
		lanes = s.map[int(s.step) - 1][int(s.lane)].next
	s.landChoices = []
	for lane in lanes:
		var land := land_tpl(s.map[int(s.step)][int(lane)].id)
		land.lane = int(lane)
		land.desc = land_description(s, land)
		s.landChoices.append(land)

func land_description(s: Dictionary, land: Dictionary) -> String:
	var desc := String(land.desc)
	return desc.replace(", серебро и +4 ОЗ", " и серебро") if int(VOW_WIN_HEAL[int(s.vow)]) == 0 else desc

# The first ordinary fight of a guided or very first run is always the same calm pair
func is_lesson(s: Dictionary) -> bool:
	return (s.get("tutorial", false) or s.get("firstRun", false)) and int(s.act) == 1 and int(s.stats.battlesWon) == 0

# Settles who waits in every fight of the act, so the map can show them. No route meets the same company twice.
func scout_map(s: Dictionary) -> void:
	var rows: Array = s.map
	for row in rows:
		for node in row:
			if node.has("foes"):
				return
	var normal: Array = DataScript.NORMAL_SETS[int(s.act)]
	if is_lesson(s):
		normal = normal.filter(func(x): return x != FIRST_FIGHT)
	var elite := shuffle_array(DataScript.ELITE_SETS[int(s.act)].duplicate())
	for attempt in 80:
		var clean := true
		var elites := 0
		var behind := [[], [], []] # sets already met on some road to each lane
		for step in rows.size():
			var ahead := [[], [], []]
			var beside := []
			for lane in 3:
				var node: Dictionary = rows[step][lane]
				if node.is_empty():
					continue
				var known: Array = behind[lane].duplicate()
				var kind := String(land_tpl(node.id).kind)
				if kind == "elite":
					node.foes = elite[elites % elite.size()].duplicate()
					elites += 1
				elif kind == "battle":
					var free := normal.filter(func(x): return not x in known)
					clean = clean and not free.is_empty()
					if free.is_empty():
						free = normal
					var apart := free.filter(func(x): return not x in beside) # neighbours differ while they can
					var from: Array = free if apart.is_empty() else apart
					node.foes = from[rng.randi_range(0, from.size() - 1)].duplicate()
					beside.append(node.foes)
					known.append(node.foes)
				for to in node.next:
					ahead[int(to)].append_array(known)
			behind = ahead
		if clean:
			return

# Who waits at a stop of the map; [] if nobody does or it is not settled yet
func land_foes(s: Dictionary, step: int, lane: int) -> Array:
	var rows: Array = s.get("map", [])
	if step < 0 or step >= rows.size() or lane < 0:
		return []
	var node: Dictionary = rows[step][lane]
	if String(node.get("id", "")) != "woods_ambush" or not is_lesson(s) or step < int(s.step):
		return node.get("foes", [])
	if step == int(s.step):
		return FIRST_FIGHT
	# Further on it depends on the road: this may still turn out to be the first fight
	var calm: Array = [0, 1, 2] if int(s.lane) < 0 else rows[int(s.step) - 1][int(s.lane)].next.map(func(l): return int(l))
	for at in range(int(s.step), step):
		var on := []
		for l in calm:
			if not String(land_tpl(rows[at][l].id).kind) in ["battle", "elite"]:
				for to in rows[at][l].next:
					on.append(int(to))
		calm = on
	return [] if lane in calm else node.get("foes", [])

func foe_names(ids: Array) -> String:
	var out := []
	for id in ids:
		var title := String(DataScript.ENEMIES[id].name)
		var text := title if ids.count(id) == 1 else "%s ×%d" % [title, ids.count(id)]
		if not text in out:
			out.append(text)
	return ", ".join(out)

func boss_land(s: Dictionary) -> Dictionary:
	var act := int(s.act)
	var id := boss_of(s, act)
	var info: Dictionary = DataScript.BOSS_LANDS[id]
	return {"id": "act%d_boss" % act, "kind": "boss", "tag": "dark", "art_boss": id, "name": String(info.get("name", info.short)), "short": info.short, "desc": info.desc, "bossId": id}

func land_tpl(id: String) -> Dictionary:
	for l in DataScript.LANDS:
		if l.id == id:
			return l.duplicate(true)
	return {}

# Every act has a road of its own shape. A row always has three lanes; {} is a lane with nothing in it.
#   1  the forest: five steps, trails fork and join, one boundary stone somewhere on the way
#   2  the drowned town: two banks that never meet before the ferry; the upper is calm, the lower rich and cruel
#   3  the cathedral: three halls, a fire to rest by, then the gate - its guard or a confession
#   4  behind the icon: three steps
# Every route holds at least FIGHTS_PER_ACT fights, and trails never cross.
func build_act_map(act := 1) -> Array:
	match act:
		2: return _banks_map()
		3: return _halls_map()
		4: return _reversed_map()
	for attempt in 1500: # about one in 130 fits
		var rows := _fork_rows(MAP_STEPS, ["red_stitchery", "icon_cell", "ice_hole_elite", "antiquarian", "burned_skete", "dark_font_event"], 2)
		if _map_fits(rows, ["red_stitchery", "antiquarian", "burned_skete", "dark_font_event"]) and _place_stone(rows):
			return rows
	var plain := _plain_rows(MAP_STEPS)
	plain[1][0].id = "boundary_stone"
	return plain

func _fork_rows(steps: int, lands: Array, fights: int) -> Array:
	var ids_by_step := []
	var pool := lands.duplicate()
	for i in fights:
		pool.append("woods_ambush")
	for step in steps:
		var ids := []
		if step == 0:
			ids.append("woods_ambush")
		for id in shuffle_array(pool):
			if ids.size() < 3 and not (step == 0 and id in ["woods_ambush", "ice_hole_elite"]):
				ids.append(id)
		ids_by_step.append(ids)
	return _joined_rows(ids_by_step)

# Rows of three lands, each joined straight ahead and sometimes to a neighbour
func _joined_rows(ids_by_step: Array) -> Array:
	var rows := []
	var steps := ids_by_step.size()
	for step in steps:
		var row := []
		for lane in 3:
			row.append({"id": ids_by_step[step][lane], "next": [lane] if step < steps - 1 else []})
		if step < steps - 1:
			for lane in 2: # one of the two diagonals between neighbours, or none
				var roll := rng.randf()
				if roll < 0.4:
					row[lane].next.append(lane + 1)
				elif roll < 0.8:
					row[lane + 1].next.push_front(lane)
		rows.append(row)
	return rows

# The way out when luck refuses to lay a proper road: fights and calm by turns
func _plain_rows(steps: int) -> Array:
	var rows := []
	for step in steps:
		var ids: Array = ["woods_ambush", "woods_ambush", "woods_ambush"] if step % 2 == 0 else ["red_stitchery", "antiquarian", "burned_skete"]
		rows.append(range(3).map(func(lane): return {"id": ids[lane], "next": [lane] if step < steps - 1 else []}))
	return rows

func _map_fits(rows: Array, needed: Array) -> bool:
	var seen := {}
	var fights := [0, 0, 0]
	for step in range(rows.size() - 1, -1, -1):
		var here := []
		for node in rows[step]:
			seen[node.id] = int(seen.get(node.id, 0)) + 1
			var least := 9
			for lane in node.next:
				least = mini(least, fights[lane])
				if rows[step + 1][lane].id == node.id and node.id != "woods_ambush":
					return false
			here.append((least if step < rows.size() - 1 else 0) + (1 if node.id in ["woods_ambush", "ice_hole_elite"] else 0))
		fights = here
	return fights.min() >= FIGHTS_PER_ACT and int(seen.get("ice_hole_elite", 0)) <= 3 and needed.all(func(id): return seen.has(id))

# The stone takes the place of a calm land that the act has twice
func _place_stone(rows: Array) -> bool:
	var calm := {}
	for step in range(1, rows.size()):
		for node in rows[step]:
			if not node.id in ["woods_ambush", "ice_hole_elite"]:
				calm[node.id] = calm.get(node.id, []) + [node]
	var spare := []
	for id in calm:
		if calm[id].size() > 1:
			spare.append_array(calm[id])
	if spare.is_empty():
		return false
	spare[rng.randi_range(0, spare.size() - 1)].id = "boundary_stone"
	return true

func _banks_map() -> Array:
	var first := shuffle_array(["woods_ambush", "dark_font_event", ["icon_cell", "red_stitchery"][rng.randi_range(0, 1)]])
	var rows := [[{"id": first[0], "next": [0]}, {"id": first[1], "next": [0, 2]}, {"id": first[2], "next": [2]}]]
	var upper := shuffle_array(["woods_ambush", "woods_ambush", "burned_skete", "red_stitchery"])
	var lower := shuffle_array(["ice_hole_elite", "woods_ambush", "sunken_bell", "antiquarian"])
	while upper[0] == "red_stitchery": # the first row may hold one already
		upper = shuffle_array(upper)
	for i in 4:
		rows.append([{"id": upper[i], "next": [0] if i < 3 else [1]}, {}, {"id": lower[i], "next": [2] if i < 3 else [1]}])
	rows.append([{}, {"id": "river_ferry", "next": []}, {}])
	return rows

func _halls_map() -> Array:
	var rows := []
	for attempt in 200: # one calm place in each hall and on each lane, the rest are fights, a guard among them
		var calm := shuffle_array(["red_stitchery", "antiquarian", ["icon_cell", "dark_font_event"][rng.randi_range(0, 1)]])
		var at := shuffle_array([0, 1, 2])
		var guard := rng.randi_range(1, 2)
		var ids := []
		for step in 3:
			var hall := ["woods_ambush", "woods_ambush", "woods_ambush"]
			if step == guard:
				hall[(at[step] + rng.randi_range(1, 2)) % 3] = "ice_hole_elite"
			hall[at[step]] = calm[step]
			ids.append(hall)
		rows = _joined_rows(ids)
		if _map_fits(rows, []):
			break
		for step in 2: # no luck yet: straight trails always fit
			for lane in 3:
				rows[step][lane].next = [lane]
	for node in rows[2]:
		node.next = [1]
	rows.append([{}, {"id": "burned_skete", "next": [0, 2]}, {}])
	rows.append([{"id": "royal_gate", "next": []}, {}, {"id": "ice_confession", "next": []}])
	return rows

func _reversed_map() -> Array:
	var rows := []
	for pair in [["woods_ambush", "woods_ambush"], shuffle_array(["unpainted_room", "red_stitchery"]), shuffle_array(["ice_hole_elite", "woods_ambush"])]:
		var both := rng.randi_range(0, 1) # which of the two may change sides
		var last := rows.size() == 2
		rows.append([{"id": pair[0], "next": [] if last else ([0, 2] if both == 0 else [0])}, {}, {"id": pair[1], "next": [] if last else ([0, 2] if both == 1 else [2])}])
	return rows

# Steps before the master of the act
func map_steps(s: Dictionary) -> int:
	var rows: Array = s.get("map", [])
	return MAP_STEPS if rows.is_empty() else rows.size()

func choose_land(s: Dictionary, idx: int) -> void:
	if s.landChoices.is_empty():
		return
	var land: Dictionary = s.landChoices[clampi(idx, 0, s.landChoices.size() - 1)]
	var prev: Dictionary = s.pathBelt.back() if s.pathBelt.size() > 0 else {}
	var syn: bool = (not prev.is_empty()) and String(land.get("comboTag", "")) != "" and String(prev.get("tag", "")) == String(land.get("comboTag", ""))

	var company := land_foes(s, int(s.step), int(land.lane)) if land.has("lane") else []
	s.pathBelt.append({"id": land.id, "name": land.name, "tag": land.tag, "synergy": syn})
	s.step = int(s.step) + 1
	if land.has("lane"):
		s.lane = int(land.lane)
		s.trail.append(int(land.lane))
	s.pendingCombo = land.id if syn else ""
	s.trailGift = "" # what the crimson trail has just given, in words

	if syn:
		match String(land.id):
			"woods_ambush":
				s.silver = int(s.silver) + 15
				var gilded := seal_random_card(s, "gold")
				s.trailGift = "+15 серебра" + (", Позолота на «%s»" % gilded if gilded != "" else "")
			"red_stitchery":
				s.trailGift = "новая сшитая карта получит «Кровавую росу»"
			"ice_hole_elite":
				s.trailGift = "за победу печать на карту"
			"icon_cell":
				s.hp = mini(int(s.maxHp), int(s.hp) + 10)
				s.silver = int(s.silver) + 10
				s.trailGift = "+10 ОЗ и +10 серебра"
			"antiquarian":
				s.silver = int(s.silver) + 18
				s.trailGift = "+18 серебра и скидка 25%"
			"burned_skete":
				var washed := remove_one_phobia(s)
				s.maxHp = int(s.maxHp) + 6
				s.hp = mini(int(s.maxHp), int(s.hp) + 6)
				s.trailGift = "+6 макс. ОЗ" + (", Фобия смыта" if washed else "")
			"dark_font_event":
				s.silver = int(s.silver) + 20
				s.trailGift = "+20 серебра"

	match String(land.kind):
		"battle":
			start_battle(s, "normal", "", company)
		"elite":
			start_battle(s, "elite", "", company)
		"boss":
			start_battle(s, "boss", String(land.get("bossId", "boss_midnight_spinner")))
		"stitch":
			s.screen = "stitch"
			s.stitchBonusSeal = "blood" if syn else ""
		"seal":
			s.screen = "seal"
		"shop":
			open_shop(s, syn)
		"rest":
			s.screen = "rest"
		"event":
			open_event(s, String(land.get("event", "")))
	# The guided first fight stands where the map had settled another company: the map remembers who was really there
	if land.has("lane") and String(land.kind) in ["battle", "elite"]:
		s.map[int(s.step) - 1][int(land.lane)].foes = s.battle.zones.filter(func(z): return not z.is_empty()).map(func(z): return z.id)

# Returns the name of the sealed card ("" if none)
func seal_random_card(s: Dictionary, seal_id: String) -> String:
	var pool := []
	for c in s.deck:
		if not c.isPhobia and c.seal == "":
			pool.append(c)
	if pool.is_empty():
		for c in s.deck:
			if not c.isPhobia:
				pool.append(c)
	if pool.size() > 0:
		var picked: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
		picked.seal = seal_id
		return String(picked.face.name)
	return ""

func remove_one_phobia(s: Dictionary) -> bool:
	for i in s.deck.size():
		if s.deck[i].isPhobia:
			s.deck.remove_at(i)
			return true
	return false

func add_oklad(s: Dictionary, oklad_id: String) -> bool:
	if s.oklads.size() >= 5 or has_oklad(s, oklad_id):
		return false
	for tpl in DataScript.OKLADS:
		if tpl.id == oklad_id:
			s.oklads.append(tpl.duplicate(true))
			if tpl.has("curse"):
				s.deck.append(make_card(tpl.curse))
			return true
	return false

# A set the run has not met yet, while there is one
func fresh_set(sets: Array, met: Array) -> Array:
	var left := sets.filter(func(x): return not "+".join(x) in met)
	var pool := sets if left.is_empty() else left
	return pool[rng.randi_range(0, pool.size() - 1)]

func vow_attack(vow: int, act: int) -> int:
	return int(VOW_ATK[vow]) + (act - 1) * int(VOW_ATK_GROW[vow])

func build_foes(act: int, kind: String, boss_id: String, vow: int, met := [], fixed := [], grim := false, veteran := false, novice := false) -> Array:
	var scale := FOE_HP_MULT * (1.0 + (act - 1) * ACT_HP_STEP) * (1.0 + float(VOW_HP[vow])) * (1.0 + ((NOVICE_HP if novice else ACT1_HP) if grim else 0.0))
	var act_atk := FOE_ATK_BONUS + (act - 1) * ACT_ATK_STEP + ((NOVICE_ATK if novice else ACT1_ATK) if grim else 0)
	var more_hp := 0.0
	var more_atk := 0
	if veteran and kind == "normal":
		more_hp = VETERAN_HP
		more_atk = VETERAN_ATK
	if kind == "boss":
		more_hp = float(LATE_BOSS_HP.get(act, 0.0))
		more_atk = int(LATE_BOSS_ATK.get(act, 0))
	# A vow already makes them rougher: the greater of the two counts, not the sum
	scale *= maxf(1.0, (1.0 + more_hp) / (1.0 + float(VOW_HP[vow])))
	act_atk += maxi(0, more_atk - vow_attack(vow, act))
	if kind == "normal" and act == 4:
		scale *= DEEP_HP
		act_atk -= DEEP_ATK
	if kind == "elite" and act == 1:
		scale *= NOVICE_ELITE_HP if novice else ELITE1_HP
		act_atk += NOVICE_ELITE_ATK if novice else ELITE1_ATK
	var atk_bonus := act_atk + vow_attack(vow, act)
	var ids := []
	if kind == "boss":
		ids = [boss_id if boss_id != "" else "boss_midnight_spinner"]
		if DataScript.BOSS_LANDS[ids[0]].has("aide"):
			ids.append(DataScript.BOSS_LANDS[ids[0]].aide)
	elif kind == "elite":
		var pool: Array = DataScript.ELITE_SETS[act]
		ids = fresh_set(pool, met)
	else:
		ids = fresh_set(DataScript.NORMAL_SETS[act], met)

	if not fixed.is_empty():
		ids = fixed
	var slots := [{}, {}, {}]
	for i in mini(3, ids.size()):
		var tpl: Dictionary = DataScript.ENEMIES[ids[i]]
		var aide: bool = kind == "boss" and act == 2 and i > 0 # the second master's mate is worn thin
		var mhp := int(round(float(tpl.hp) * scale * (AIDE_HP if aide else 1.0)))
		slots[i] = {
			"uid": next_uid("foe"),
			"id": tpl.id,
			"name": tpl.name,
			"cell": tpl.cell,
			"sheet": int(tpl.get("sheet", 1)),
			"isBoss": bool(tpl.get("boss", false)),
			"isElite": bool(tpl.get("elite", false)),
			"hp": mhp,
			"maxHp": mhp,
			"ward": 0,
			"blight": 0,
			"burn": 0,
			"daze": 0,
			"threaded": false,
			"enrageDmg": atk_bonus - (AIDE_ATK if aide else 0),
			"actAtk": act_atk,
			"phase2": false,
			"moveIdx": ids.slice(0, i).count(ids[i]), # twins do not act in step
			"moves": tpl.moves.duplicate(true),
			"revealed": false
		}
	return slots

func start_battle(s: Dictionary, kind: String, boss_id := "", company := []) -> void:
	s.screen = "battle"
	var draw_pile := []
	for c in s.deck:
		var cp: Dictionary = c.duplicate(true)
		cp.tempBonus = 0
		cp.webbed = false
		cp.disguise = {}
		draw_pile.append(cp)
	draw_pile = shuffle_array(draw_pile)

	var candle := int(s.baseLight) + (1 if has_oklad(s, "old_believer_crown") else 0)
	var fixed: Array = FIRST_FIGHT if kind == "normal" and is_lesson(s) else company
	var grim := int(s.act) == 1 and int(s.stats.battlesWon) > 0
	var foes := build_foes(int(s.act), kind, boss_id, int(s.vow), s.get("metSets", []), fixed, grim, grim and bool(s.get("deepOpen", false)), bool(s.get("firstRun", false)))
	for z in foes:
		if not z.is_empty():
			if has_omen(s, "red_moon") or has_omen(s, "marked_road"):
				z.maxHp = int(round(int(z.maxHp) * (1.05 if has_omen(s, "red_moon") else 1.04)))
				z.hp = z.maxHp
			if has_omen(s, "thaw"):
				z.enrageDmg = int(z.enrageDmg) + 1
			if int(s.vow) >= VOW_GUARD and kind != "normal":
				z.ward = GUARD_WARD
	if has_omen(s, "long_night"):
		candle -= 1
	if not s.has("metSets"):
		s.metSets = []
	s.metSets.append("+".join(foes.filter(func(z): return not z.is_empty()).map(func(z): return z.id)))
	s.battle = {
		"kind": kind,
		"turn": 0,
		"will": 3,
		"maxWill": 3,
		"nextWill": 1 if int(s.get("gift", 0)) == 3 and int(s.stats.battlesWon) == 0 else 0,
		"ward": 0,
		"candle": clampi(candle, 0, 5),
		"candleUsed": false,
		"peekUsed": false,
		"relicUsed": false,
		"bellWager": false,
		"playedThisTurn": 0,
		"izDoubled": false,
		"zones": foes,
		"drawPile": draw_pile,
		"hand": [],
		"discardPile": [],
		"exhaustPile": [],
		"log": "Пламя свечи дрожит на сквозняке."
	}
	# The Reverse is the heart of the game: nobody leaves the first act without meeting it.
	if int(s.act) == 1 and int(s.stats.battlesWon) >= OMEN_AFTER and not s.get("izSeen", false) and not is_iznanka(s):
		s.madness = OMEN_MADNESS
		s.battle.omen = true
	begin_turn(s)
	if s.battle.has("omen"):
		s.battle.log = "Тень Чёрной Иконы легла на тропу: Морок %d, карты на Изнанке." % int(s.madness)

func adjust_candle(s: Dictionary, delta: int) -> void:
	if s.battle.is_empty():
		return
	var lo := 1 if has_oklad(s, "beeswax_heart") else 0
	s.battle.candle = clampi(int(s.battle.candle) + delta, lo, 5)

func adjust_madness(s: Dictionary, delta: int) -> void:
	var was_iz := is_iznanka(s)
	s.madness = clampi(int(s.madness) + delta, 0, 100)
	if int(s.madness) >= 100:
		s.madness = FIT_LEFT
		if not s.battle.is_empty():
			adjust_candle(s, -2)
			s.battle.discardPile.append(make_card("phobia_nycto"))
		if s.classId == "sineater":
			s.hp = mini(int(s.maxHp), int(s.hp) + 4)
			if not s.battle.is_empty():
				s.battle.log = "Чёрный припадок! Грехоед пьёт морок (+4 ОЗ)."
		else:
			s.hp = maxi(1, int(s.hp) - FIT_HURT)
			if not s.battle.is_empty():
				s.battle.log = "Чёрный припадок! Свеча меркнет (-10 ОЗ)."
	elif not s.battle.is_empty() and was_iz != is_iznanka(s):
		s.battle.log = "Карты перевернулись на ИЗНАНКУ!" if is_iznanka(s) else "Рассудок прояснился — карты на ЛИКЕ."

func draw_cards(s: Dictionary, count: int) -> void:
	var b: Dictionary = s.battle
	for _i in count:
		if b.hand.size() >= 8:
			break
		if b.drawPile.is_empty():
			if b.discardPile.is_empty():
				break
			b.drawPile = shuffle_array(b.discardPile)
			b.discardPile = []
		var card: Dictionary = b.drawPile.pop_back()
		card.webbed = false
		card.disguise = {}
		b.hand.append(card)
		if card.isPhobia:
			if has_oklad(s, "mourner_belt"):
				b.ward = int(b.ward) + 5
				draw_cards(s, 1)
			var od: Dictionary = card.get("onDraw", {})
			if od.has("light"):
				adjust_candle(s, int(od.light))
			if od.has("madness"):
				adjust_madness(s, int(od.madness))
			if od.get("webNeighbor", false) and b.hand.size() >= 2:
				var nb: Dictionary = b.hand[b.hand.size() - 2]
				if not nb.isPhobia:
					nb.webbed = true
			if od.get("disguise", false):
				var normal := []
				for dc in s.deck:
					if not dc.isPhobia:
						normal.append(dc)
				if normal.size() > 0:
					card.disguise = normal[rng.randi_range(0, normal.size() - 1)].duplicate(true)
			if od.has("msg"):
				b.log = String(od.msg)

func begin_turn(s: Dictionary) -> void:
	var b: Dictionary = s.battle
	b.turn = int(b.turn) + 1
	b.ward = mini(KEPT_WARD, int(b.ward)) if has_oklad(s, "iron_tongue") else 0
	b.suits = []
	b.sameSuit = 0
	if int(s.vow) >= VOW_MELT and int(b.turn) % 3 == 0:
		adjust_candle(s, -1)
	b.will = int(b.maxWill) + int(b.nextWill)
	b.nextWill = 0
	b.candleUsed = false
	b.peekUsed = false
	b.playedThisTurn = 0
	b.izDoubled = false
	if is_iznanka(s):
		s.izSeen = true

	for idx in 3:
		var foe: Dictionary = b.zones[idx]
		if foe.is_empty():
			continue
		foe.revealed = false
		if has_oklad(s, "swamp_censer"):
			foe.blight = int(foe.blight) + 3
		if s.classId == "candlebearer" and int(b.candle) >= 4 and get_zone_lighting(int(b.candle), idx) == "lit":
			foe.burn = int(foe.burn) + 2

	draw_cards(s, 3 if has_oklad(s, "stopped_pendulum") and int(b.turn) > 1 else 5)
	for foe in b.zones:
		if not foe.is_empty() and foe.id == "boss_midnight_spinner" and int(b.candle) < 4 and int(b.turn) >= 2 and b.hand.size() > 0:
			var rc: Dictionary = b.hand.back()
			if not rc.isPhobia:
				rc.webbed = true
				b.log = "Пряха Полуночи затянула правую карту алой куделью!"

func living_slots(b: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for i in 3:
		if not b.zones[i].is_empty() and int(b.zones[i].hp) > 0:
			out.append(i)
	return out

func damage_foe(s: Dictionary, slot: int, raw: int, src_card := {}, splash := false) -> void:
	var b: Dictionary = s.battle
	var foe: Dictionary = b.zones[slot]
	if foe.is_empty() or int(foe.hp) <= 0 or raw <= 0:
		return
	if foe.id == "boss_wolf_shepherd" and living_slots(b).size() > 1:
		raw = ceili(raw * PACK_GUARD)
	elif foe.id == "glass_abbot" and raw < 10 and not splash:
		raw = ceili(raw * 0.5)
	var rem := raw
	if int(foe.ward) > 0:
		var ab := mini(int(foe.ward), rem)
		foe.ward = int(foe.ward) - ab
		if foe.id == "oklad_worm" and int(foe.ward) == 0:
			foe.daze = maxi(1, int(foe.daze))
		rem -= ab
	var over := maxi(0, rem - int(foe.hp))
	if rem > 0:
		foe.hp = maxi(0, int(foe.hp) - rem)
		if not b.get("closing", false): # wounds at the end of a turn break the boss after its answer
			break_boss(s, foe)

	var was_threaded := bool(foe.get("threaded", false))
	if int(foe.hp) == 0:
		if foe.id in ["self_burner", "sun_thief"]:
			adjust_candle(s, 2)
		b.zones[slot] = {}
		if over > 0 and has_oklad(s, "toothed_frame"):
			var next := living_slots(b)
			if not next.is_empty():
				damage_foe(s, next[0], over, src_card, true)
		if not src_card.is_empty() and src_card.get("seal", "") == "blood":
			src_card.permBonus = int(src_card.get("permBonus", 0)) + 2
			for dc in s.deck:
				if dc.uid == src_card.uid:
					dc.permBonus = int(dc.get("permBonus", 0)) + 2

	if not splash and was_threaded and raw >= 2:
		var shared := maxi(1, int(floor(raw * 0.5)))
		for idx in 3:
			if idx != slot and not b.zones[idx].is_empty() and bool(b.zones[idx].threaded):
				damage_foe(s, idx, shared, src_card, true)

# Every boss changes once, at half health.
func break_boss(s: Dictionary, foe: Dictionary) -> void:
	if not foe.get("isBoss", false) or foe.phase2 or int(foe.hp) <= 0 or int(foe.hp) > int(foe.maxHp) / 2:
		return
	foe.phase2 = true
	match String(foe.id):
		"boss_midnight_spinner":
			foe.ward = int(foe.ward) + 10
			foe.enrageDmg = int(foe.enrageDmg) + 2
			s.battle.discardPile.append(make_card("phobia_web"))
			s.battle.log = "Пряха разорвала кокон! Вторая фаза!"
		"boss_drowned_bellringer":
			foe.ward = int(foe.ward) + 12
			foe.moveIdx = 2
			adjust_candle(s, -1)
			s.battle.log = "Звонарь сорвал колокол! Вторая фаза!"
		"boss_black_icon_tsar":
			foe.ward = int(foe.ward) + 14
			foe.enrageDmg = int(foe.enrageDmg) + 3
			adjust_candle(s, -2)
			s.battle.log = "Шестикрыл расколол чёрный киот! Вторая фаза!"
		"boss_wolf_shepherd":
			foe.enrageDmg = int(foe.enrageDmg) + 2
			call_foe(s, "birch_wolf")
			s.battle.log = "Пастух сорвал личину и свистнул стаю! Вторая фаза!"
		"boss_black_helmsman":
			foe.ward = int(foe.ward) + 12
			foe.moveIdx = 2
			s.battle.log = "Кормщик заложил руль! Вторая фаза!"
		"boss_white_mother":
			foe.ward = int(foe.ward) + 14
			foe.enrageDmg = int(foe.enrageDmg) + 3
			adjust_candle(s, -1)
			s.battle.log = "Фарфор треснул! Вторая фаза!"
		"boss_first_painter":
			foe.ward = int(foe.ward) + 16
			foe.enrageDmg = int(foe.enrageDmg) + 3
			s.battle.discardPile.append(make_card("phobia_mimic"))
			s.battle.log = "Он взялся за ваш лик! Вторая фаза!"

# A foe called into an empty place at reduced strength; it acts from the next turn on
func call_foe(s: Dictionary, id: String) -> bool:
	for i in 3:
		if s.battle.zones[i].is_empty():
			var foe: Dictionary = build_foes(int(s.act), "normal", "", int(s.vow), [], [id])[0]
			foe.maxHp = int(round(int(foe.maxHp) * 0.5))
			foe.hp = foe.maxHp
			foe.fresh = s.battle.get("closing", false)
			s.battle.zones[i] = foe
			return true
	return false

func apply_blight(s: Dictionary, slot: int, amt: int) -> void:
	var b: Dictionary = s.battle
	if b.zones[slot].is_empty():
		return
	var tot := amt
	if s.classId == "whisperer" and get_zone_lighting(int(b.candle), slot) == "dark":
		tot += DARK_BLIGHT
	b.zones[slot].blight = int(b.zones[slot].blight) + tot

func on_exhaust(s: Dictionary) -> void:
	if not has_oklad(s, "skete_ember") or s.battle.is_empty():
		return
	var alive := living_slots(s.battle)
	if alive.size() > 0:
		damage_foe(s, alive[rng.randi_range(0, alive.size() - 1)], 8)
	s.hp = mini(int(s.maxHp), int(s.hp) + 2)

func play_card(s: Dictionary, hand_idx: int, target_slot: int) -> Dictionary:
	var b: Dictionary = s.battle
	if b.is_empty() or hand_idx < 0 or hand_idx >= b.hand.size():
		return {"ok": false, "msg": "Карта недоступна"}
	var card: Dictionary = b.hand[hand_idx]
	if bool(card.get("webbed", false)):
		return {"ok": false, "msg": "Карта связана. Сыграйте соседнюю, чтобы её освободить."}
	var cost := card_cost(s, card)
	var blood := blood_price(s, card)
	if blood < 0:
		return {"ok": false, "msg": "Не хватает энергии"}

	var alive := living_slots(b)
	var slot := target_slot
	if card.target == "enemy" and (slot < 0 or slot > 2 or b.zones[slot].is_empty()):
		if alive.is_empty():
			return {"ok": false, "msg": "Нет цели"}
		slot = alive[0]

	b.will = maxi(0, int(b.will) - cost)
	s.hp = int(s.hp) - blood
	b.hand.remove_at(hand_idx)
	if hand_idx < b.hand.size():
		b.hand[hand_idx].webbed = false
	if hand_idx - 1 >= 0 and hand_idx - 1 < b.hand.size():
		b.hand[hand_idx - 1].webbed = false

	if card.isMimic and not card.disguise.is_empty():
		card.disguise = {}
		b.log = "Обман Зеркала — в руке скрывался Двойник!"

	var side_iz := is_iznanka(s)
	var side: Dictionary = card.reverse if side_iz else card.face
	var fx: Dictionary = side.fx
	if has_oklad(s, "two_faced_case") and int(b.playedThisTurn) == 0 and not card.isPhobia:
		fx = merge_fx(card.face.fx, card.reverse.fx, {"madness": CASE_MADNESS})
	if not card.isPhobia:
		if card.suit in b.get("suits", []):
			b.sameSuit = int(b.get("sameSuit", 0)) + 1
		else:
			b.suits = b.get("suits", []) + [card.suit]

	var reps := 1
	if card.seal == "glass":
		reps *= 2
	if side_iz and not bool(b.izDoubled) and has_oklad(s, "black_ice_mirror") and not card.isPhobia:
		reps *= 2
		b.izDoubled = true

	if card.seal == "blood":
		s.hp = maxi(1, int(s.hp) - 2)

	for _r in reps:
		var cur_alive := living_slots(b)
		if card.target == "enemy" and (slot < 0 or b.zones[slot].is_empty()):
			if cur_alive.size() > 0:
				slot = cur_alive[0]
		var zlight := get_zone_lighting(int(b.candle), maxi(0, slot))

		if fx.get("burnHandCard", false) and b.hand.size() > 0:
			var bidx := -1
			for i in b.hand.size():
				if b.hand[i].isPhobia:
					bidx = i
					break
			if bidx < 0:
				bidx = 0
			b.exhaustPile.append(b.hand.pop_at(bidx))
			on_exhaust(s)

		if fx.get("consumePhobia", false):
			for i in b.hand.size():
				if b.hand[i].isPhobia:
					b.exhaustPile.append(b.hand.pop_at(i))
					b.will = int(b.will) + 1
					on_exhaust(s)
					break

		if fx.get("clearWebs", false):
			for hc in b.hand:
				hc.webbed = false

		if fx.get("threadTarget", false) and slot >= 0 and not b.zones[slot].is_empty():
			b.zones[slot].threaded = true
		if fx.get("threadAll", false):
			for z in b.zones:
				if not z.is_empty():
					z.threaded = true

		if fx.has("dmg") and slot >= 0 and not b.zones[slot].is_empty():
			var d := scaled_power(s, card, int(fx.dmg), "dmg", zlight, is_wounded(b.zones[maxi(0, slot)]))
			if fx.has("scaleStitches"):
				# The resolving card has already left the hand.
				d += stitch_scaling(s, fx, int(bool(card.stitched)))
			if fx.has("scalePhobias"):
				d += count_phobias(s) * int(fx.scalePhobias)
			if fx.has("lightBonus") and zlight == "lit":
				d += int(fx.lightBonus)
			if fx.has("darkBonus") and zlight == "dark":
				d += int(fx.darkBonus)
			d += live_bonus(s, card, fx)
			damage_foe(s, slot, d, card, false)

		if fx.has("allDmg"):
			for idx in living_slots(b):
				var zl := get_zone_lighting(int(b.candle), idx)
				damage_foe(s, idx, scaled_power(s, card, int(fx.allDmg), "dmg", zl, is_wounded(b.zones[idx])), card, true)

		if fx.has("ward"):
			b.ward = int(b.ward) + scaled_power(s, card, int(fx.ward), "ward")
		if fx.get("wardStrike", false) and slot >= 0 and not b.zones[slot].is_empty():
			damage_foe(s, slot, int(b.ward), card, false)
		if card.stitched and s.classId == "stitcher":
			b.ward = int(b.ward) + 2

		if fx.has("blight") and slot >= 0 and not b.zones[slot].is_empty():
			apply_blight(s, slot, int(fx.blight))
		if fx.has("allBlight"):
			for idx in living_slots(b):
				apply_blight(s, idx, int(fx.allBlight))
		if fx.get("doubleBlightDark", false) and slot >= 0 and not b.zones[slot].is_empty():
			if get_zone_lighting(int(b.candle), slot) == "dark":
				b.zones[slot].blight = int(b.zones[slot].blight) * 2
		if fx.get("doubleBlightAll", false) and slot >= 0 and not b.zones[slot].is_empty():
			b.zones[slot].blight = int(b.zones[slot].blight) * 2
		if fx.get("spreadBlight", false) and slot >= 0 and not b.zones[slot].is_empty():
			var spores := int(b.zones[slot].blight) / 2
			for idx in living_slots(b):
				if idx != slot:
					b.zones[idx].blight = int(b.zones[idx].blight) + spores

		if fx.has("burn") and slot >= 0 and not b.zones[slot].is_empty():
			b.zones[slot].burn = int(b.zones[slot].burn) + int(fx.burn)
		if fx.has("allBurn"):
			for idx in living_slots(b):
				b.zones[idx].burn = int(b.zones[idx].burn) + int(fx.allBurn)
		if fx.get("detonate", false) and slot >= 0 and not b.zones[slot].is_empty() and int(b.zones[slot].burn) > 0:
			var heat := int(b.zones[slot].burn)
			b.zones[slot].burn = heat / 2
			damage_foe(s, slot, heat * 2, card, true)

		if fx.has("daze") and slot >= 0 and not b.zones[slot].is_empty():
			b.zones[slot].daze = int(b.zones[slot].daze) + int(fx.daze)
			if has_oklad(s, "sunken_bell_rim"):
				damage_foe(s, slot, 8, card, false)

		if fx.has("heal"):
			s.hp = mini(int(s.maxHp), int(s.hp) + int(fx.heal))
		if fx.has("selfDmg"):
			s.hp = maxi(1, int(s.hp) - int(fx.selfDmg))
		if fx.has("will"):
			b.will = int(b.will) + int(fx.will)
		if fx.has("nextTurnWill"):
			b.nextWill = int(b.nextWill) + int(fx.nextTurnWill)
		if fx.has("light"):
			adjust_candle(s, int(fx.light))
		if fx.has("madness"):
			adjust_madness(s, int(fx.madness))
		if fx.has("draw"):
			draw_cards(s, int(fx.draw))
		if fx.has("drawOnIznanka") and side_iz:
			draw_cards(s, int(fx.drawOnIznanka))
		for _g in int(fx.get("gildHand", 0)):
			gild_best(s)
		if fx.get("sewHand", false):
			sew_hand(s)
		for _p in int(fx.get("gainPhobia", 0)):
			b.discardPile.append(make_card("phobia_chill"))
		if fx.has("addToken") and b.hand.size() < 8:
			b.hand.append(make_card(String(fx.addToken)))

	if card.seal == "gold":
		adjust_candle(s, 1)
	if card.seal == "wax":
		b.ward = int(b.ward) + 3
	if card.seal == "moss":
		for idx in living_slots(b):
			apply_blight(s, idx, 3)
		if b.hand.size() > 0 and not b.hand[0].isPhobia:
			b.hand[0].tempBonus = int(b.hand[0].tempBonus) + 3

	b.playedThisTurn = int(b.playedThisTurn) + 1
	if int(b.playedThisTurn) % 3 == 0:
		if s.classId == "bellringer":
			for idx in living_slots(b):
				damage_foe(s, idx, 4, {}, true)
		if has_oklad(s, "birch_seraph"):
			b.will = int(b.will) + 1
			draw_cards(s, 1)

	if card.seal == "glass" and rng.randf() < 0.25:
		b.exhaustPile.append(card)
		if b.hand.size() < 8:
			b.hand.append(make_card("mirror_shard"))
		on_exhaust(s)
	elif fx.get("exhaust", false) or card.isToken or (card.stitched and has_oklad(s, "hollow_needle")):
		b.exhaustPile.append(card)
		on_exhaust(s)
	else:
		b.discardPile.append(card)

	check_battle_end(s)
	return {"ok": true, "slot": slot}

# Sews the two leftmost cards of the hand together for this battle; the deck itself stays as it was
func sew_hand(s: Dictionary, free_seam := true) -> bool:
	var hand: Array = s.battle.hand
	var pair := hand.filter(func(c): return not c.isPhobia and not c.isToken and int(c.stitchCount) < 2).slice(0, 2)
	if pair.size() < 2:
		return false
	var at := hand.find(pair[0])
	hand.erase(pair[1])
	hand[at] = stitch_cards(pair[0], pair[1], "", free_seam and s.classId == "stitcher")
	return true

func can_snuff(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	var floor_light := 1 if has_oklad(s, "beeswax_heart") else 0
	return not b.is_empty() and not b.candleUsed and int(b.candle) >= floor_light + 2 and int(b.turn) > int(b.get("snuffUntil", 0))

func snuff_candle(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	if not can_snuff(s):
		return false
	b.candleUsed = true
	b.snuffUntil = int(b.turn) + 1
	b.nextWill = int(b.nextWill) - 1
	adjust_candle(s, -2)
	b.will = int(b.will) + 1
	adjust_madness(s, 15)
	b.log = "Фитиль притушен. +1 энергии сейчас, −1 в следующий ход."
	return true

func kindle_blood(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	if b.is_empty() or bool(b.candleUsed) or int(s.hp) <= 3:
		return false
	b.candleUsed = true
	s.hp = int(s.hp) - 3
	adjust_candle(s, 2)
	adjust_madness(s, -14)
	b.log = "Кровь на фитиле: +2 Света, морок отступил."
	return true

func peek_enemy(s: Dictionary, slot: int) -> bool:
	var b: Dictionary = s.battle
	if b.is_empty() or bool(b.peekUsed) or b.zones[slot].is_empty():
		return false
	b.peekUsed = true
	b.zones[slot].revealed = true
	for hc in b.hand:
		if hc.isMimic and not hc.disguise.is_empty():
			hc.disguise = {}
	b.log = "Свеча осветила киот: намерение раскрыто."
	return true

func ring_bell(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	if b.is_empty() or bool(b.bellWager):
		return false
	b.bellWager = true
	s.stats.bellsRung = int(s.stats.bellsRung) + 1
	adjust_candle(s, -1)
	for z in b.zones:
		if not z.is_empty() and int(z.hp) > 0:
			var boost := maxi(4, int(round(float(z.maxHp) * 0.22)))
			z.maxHp = int(z.maxHp) + boost
			z.hp = int(z.hp) + boost
			z.enrageDmg = int(z.enrageDmg) + 2
	b.log = "Враги стали сильнее. За победу — двойное серебро и печать."
	return true

# Gilds the unsealed card in hand that hits or guards the most on the side it shows now, of those there is
# Will left for if any; returns its name
func gild_best(s: Dictionary) -> String:
	var pick := {}
	var top := -1
	for hc in s.battle.hand:
		if hc.isPhobia or hc.seal != "":
			continue
		var fx: Dictionary = (hc.reverse if is_iznanka(s) else hc.face).fx
		var power := int(fx.get("dmg", 0)) + int(fx.get("ward", 0)) + 2 * int(fx.get("allDmg", 0))
		if not hc.webbed and card_cost(s, hc) <= int(s.battle.will):
			power += 1000
		if power > top:
			top = power
			pick = hc
	if pick.is_empty():
		return ""
	pick.seal = "gold"
	return String((pick.reverse if is_iznanka(s) else pick.face).name)

func use_relic(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	if b.is_empty() or bool(b.relicUsed):
		return false
	b.relicUsed = true
	if int(s.get("kit", 0)) == 1:
		_use_second_tool(s)
		check_battle_end(s)
		return true
	match String(s.classId):
		"iconographer":
			b.will = int(b.will) + 1
			var gilded := gild_best(s)
			b.ward = int(b.ward) + TOOL_WARD
			b.log = "Кисть с киноварью: %s+1 энергии и +%d щита!" % ["«%s» в позолоте, " % gilded if gilded != "" else "", TOOL_WARD]
		"stitcher":
			for z in b.zones:
				if not z.is_empty():
					z.threaded = true
			b.ward = int(b.ward) + TOOL_WARD
			draw_cards(s, 1)
			b.log = "Враги связаны. +%d щита и +1 карта." % TOOL_WARD
		"candlebearer":
			adjust_candle(s, 2)
			b.ward = int(b.ward) + 6
			for z in b.zones:
				if not z.is_empty():
					z.burn = int(z.burn) + 5
			b.log = "Кадило дало 2 Света и 6 щита. На всех врагах по 5 огня."
		"sineater":
			var ate := false
			for i in b.hand.size():
				if b.hand[i].isPhobia:
					b.exhaustPile.append(b.hand.pop_at(i))
					on_exhaust(s)
					ate = true
					break
			if not ate:
				adjust_madness(s, 20)
			s.hp = mini(int(s.maxHp), int(s.hp) + 4)
			b.will = int(b.will) + 1
			b.log = "Чаша чёрной воды испита: +4 ОЗ и +1 энергии!"
		"whisperer":
			for idx in living_slots(b):
				apply_blight(s, idx, 5)
			adjust_candle(s, -1)
			b.will = int(b.will) + 1
			b.log = "Багульник дал 5 яда всем. −1 Свет и +1 энергии."
		"bellringer":
			for idx in living_slots(b):
				if b.zones[idx].is_empty(): # the rim's blow ran down the thread and felled it already
					continue
				b.zones[idx].daze = int(b.zones[idx].daze) + 1
				if has_oklad(s, "sunken_bell_rim"):
					damage_foe(s, idx, 8)
			draw_cards(s, 1)
			b.log = "Удары врагов слабее на 40% в этот ход. +1 карта."
	check_battle_end(s)
	return true

func _use_second_tool(s: Dictionary) -> void:
	var b: Dictionary = s.battle
	match String(s.classId):
		"iconographer":
			adjust_madness(s, (35 if is_iznanka(s) else 60) - int(s.madness))
			b.ward = int(b.ward) + 8
			b.will = int(b.will) + 1
			draw_cards(s, 1)
			b.log = "Скребок снял слой: рука легла %s, +8 щита и +1 энергии!" % ("Изнанкой" if is_iznanka(s) else "Ликом")
		"stitcher":
			var sewn := sew_hand(s, false) # every fight opens with it, so the seam is paid in full
			draw_cards(s, 1)
			b.log = "Портновские ножницы: %s+1 карта!" % ("две карты сшиты, " if sewn else "")
		"candlebearer":
			var was := int(b.candle)
			adjust_candle(s, mini(0, 2 - was))
			var spent := maxi(0, was - int(b.candle))
			for idx in living_slots(b):
				damage_foe(s, idx, spent * SNUFFER_DMG, {}, true)
			b.will = int(b.will) + 1
			draw_cards(s, 1)
			b.log = "Гасильник нанёс %d урона всем. +1 энергии и +1 карта." % (spent * SNUFFER_DMG)
		"sineater":
			var sins := 5 + 3 * count_phobias(s)
			for idx in living_slots(b):
				damage_foe(s, idx, sins, {}, true)
			adjust_madness(s, -20)
			b.ward = int(b.ward) + 6
			b.log = "Поминальный рушник отдал грехи: %d урона всем!" % sins
		"whisperer":
			for idx in living_slots(b):
				var foe: Dictionary = b.zones[idx]
				if foe.is_empty() or int(foe.blight) <= 0:
					continue
				blight_wound(s, idx)
			s.hp = mini(int(s.maxHp), int(s.hp) + 6)
			b.will = int(b.will) + 1
			draw_cards(s, 1)
			b.log = "Яд подействовал сразу. +6 ОЗ, +1 энергии и +1 карта."
		"bellringer":
			b.ward = int(b.ward) + 10
			var blow := int(b.ward) / 2
			for idx in living_slots(b):
				damage_foe(s, idx, blow, {}, true)
			b.log = "Цепь набата: +10 щита и %d урона всем!" % blow

# Blight bites a foe past its ward outside the end of the turn
func blight_wound(s: Dictionary, slot: int) -> void:
	var foe: Dictionary = s.battle.zones[slot]
	foe.hp = maxi(0, int(foe.hp) - int(foe.blight))
	if int(foe.hp) == 0:
		if foe.id in ["self_burner", "sun_thief"]:
			adjust_candle(s, 2)
		s.battle.zones[slot] = {}
	else:
		break_boss(s, foe)

# Traits are public even if the current attack is concealed.
# Whether the foe drops its usual turn for its special answer to what the player has done
func is_reacting(s: Dictionary, slot: int) -> bool:
	var foe: Dictionary = s.battle.zones[slot]
	if foe.has("answer"): # settled when the turn was ended, so the blow is the one that was shown
		return foe.answer
	var re: Dictionary = DataScript.ENEMIES[foe.id].get("react", {})
	if re.is_empty() or foe.get("reacted", false):
		return false
	var need := int(re.need)
	match String(re["if"]):
		"alone": return living_slots(s.battle).size() <= need
		"light_low": return int(s.battle.candle) <= need
		"light_high": return int(s.battle.candle) >= need
		"ward": return int(s.battle.ward) >= need
		"madness": return int(s.madness) >= need
		"wounded": return is_wounded(foe)
	return false

# How much harder a foe hits from the dark. The Whisperer is at home there.
func dark_attack(s: Dictionary) -> int:
	return 0 if s.classId == "whisperer" else DARK_ATK

func foe_move(s: Dictionary, slot: int) -> Dictionary:
	var foe: Dictionary = s.battle.zones[slot]
	return DataScript.ENEMIES[foe.id].react.move if is_reacting(s, slot) else foe.moves[int(foe.moveIdx) % foe.moves.size()]

func trait_text(foe: Dictionary) -> String:
	var own := _own_trait(foe)
	var re := String(DataScript.ENEMIES.get(foe.id, {}).get("react", {}).get("text", ""))
	return own + (" " if own != "" and re != "" else "") + re

func _own_trait(foe: Dictionary) -> String:
	match String(foe.id):
		"birch_wolf": return "Раненый волк бьёт на 3 сильнее, когда у него остаётся половина ОЗ или меньше."
		"self_burner": return "Гибель пепельника сразу возвращает 2 Света."
		"oklad_worm": return "Разбейте весь щит точильщика, чтобы ослабить его удар на 40%."
		"white_silent": return "Молчальник не терпит шума: четвёртая и каждая следующая карта за ход усиливают его удар на 3."
		"lamp_moth": return "Моль летит на огонь. При 4–5 Света её удары сильнее на 5."
		"ice_chorister": return "На Изнанке песнь слышнее: при Мороке от 50 удары Певчего сильнее на 3."
		"mirror_bride": return "Невеста отражает Изнанку. При Мороке от 50 её удары сильнее на 4."
		"boss_midnight_spinner":
			var web := "Со второго хода Пряха связывает правую карту. Сохраните 4 Света к началу хода, чтобы сжечь кудель."
			return web if foe.phase2 else web + " При половине ОЗ получит 10 щита, ударит на 2 сильнее и подбросит Фобию."
		"boss_drowned_bellringer":
			var toll := "Каждый третий ход гремит набат. Встретьте его с 8 щита: удар слабее на 6 и без Морока."
			return toll if foe.phase2 else toll + " При половине ОЗ погасит 1 Свет, получит 12 щита и сразу начнёт набат."
		"sun_thief": return "Гибель вора сразу возвращает 2 Света."
		"straw_effigy": return "Солома горит: огонь жжёт чучело вдвойне."
		"glass_abbot": return "Прямые удары слабее 10 ранят Игумена вполовину. Огонь и яд действуют как обычно."
		"anchor_sailor": return "Бьёт через ход, зато страшно: пока поднимает якорь, копите щит."
		"mirror_pilgrim": return "Он идёт вам навстречу с другой стороны: пока вы на Лике, его удары сильнее на 4."
		"choir_cluster": return "Клирос поёт громче вместе: +3 к удару за каждого живого соседа."
		"star_eater": return "Звездоед голоден во тьме: при 2 Света и меньше его удары сильнее на 4."
		"boss_wolf_shepherd":
			var pack := "Пока жив хоть один волк, удары и огонь по Пастуху слабее на 30%. Каждый третий приём зовёт волка."
			return pack if foe.phase2 else pack + " При половине ОЗ позовёт волка сразу и станет бить на 2 сильнее."
		"boss_black_helmsman":
			var tilt := "Крен: удар Кормщика сильнее на 2 за каждую карту, оставшуюся в вашей руке (до +6)."
			return tilt if foe.phase2 else tilt + " При половине ОЗ получит 12 щита и сразу поднимет Девятый вал."
		"boss_white_mother":
			var faces := "Лики сменяются каждый ход. Белый бьёт на 4 сильнее тех, кто на Изнанке, Чёрный — тех, кто на Лике."
			return faces if foe.phase2 else faces + " При половине ОЗ: 14 щита, −1 Свет и +3 к удару."
		"boss_first_painter":
			var tally := "Каждая карта масти, уже сыгранной в этот ход, усиливает его удар на 3."
			return tally if foe.phase2 else tally + " При половине ОЗ: 16 щита, +3 к удару и Двойник в вашу колоду."
		"boss_black_icon_tsar": return "Во второй фазе четвёртая и каждая следующая карта за ход усиливают ответ на 4." if foe.phase2 else "При половине ОЗ Шестикрыл погасит 2 Света, получит 14 щита и усилит удары на 3."
	return ""

func iz_toll(s: Dictionary) -> int:
	return IZ_ATK - (1 if has_omen(s, "mirror_frost") else 0)

func enemy_intent(s: Dictionary, slot: int) -> Dictionary:
	var b: Dictionary = s.battle
	var foe: Dictionary = b.zones[slot]
	if foe.is_empty():
		return {}
	var zlight := get_zone_lighting(int(b.candle), slot)
	var shrouded := zlight == "dark" and not bool(foe.revealed) and not has_oklad(s, "seven_eyes")
	var mv := foe_move(s, slot)
	var atk := int(mv.get("val", 0))
	var mad := int(mv.get("mad", 0))
	var label := String(mv.label)
	var why := [] # what changed the base blow, in words
	if atk > 0:
		atk += int(foe.get("enrageDmg", 0))
		var act_part := int(foe.get("actAtk", FOE_ATK_BONUS + (int(s.act) - 1) * ACT_ATK_STEP))
		var vow_part := vow_attack(int(s.vow), int(s.act))
		var rest := int(foe.get("enrageDmg", 0)) - act_part - vow_part
		why.append("+%d сила акта" % act_part)
		if vow_part > 0:
			why.append("+%d за сложность" % vow_part)
		if rest > 0:
			why.append("+%d ярость" % rest) # the wager or a boss's second phase
		elif rest < 0:
			why.append("−%d измотан" % -rest)
		if zlight == "dark":
			var gloom := dark_attack(s)
			atk += gloom
			if gloom > 0:
				why.append("+%d тьма" % gloom)
		elif zlight == "lit" and int(b.candle) >= 4:
			atk = maxi(1, atk - 2)
			why.append("−2 яркий свет")
		if is_iznanka(s):
			var toll := iz_toll(s)
			atk += toll
			why.append("+%d Изнанка" % toll)
		var plain := atk
		match String(foe.id):
			"birch_wolf":
				if int(foe.hp) * 2 <= int(foe.maxHp):
					atk += 3
					label = label if is_reacting(s, slot) else "Яростный укус"
			"white_silent":
				atk += 3 * maxi(0, int(b.playedThisTurn) - 3)
			"lamp_moth":
				if int(b.candle) >= 4:
					atk += 5
			"ice_chorister":
				if is_iznanka(s):
					atk += 3
			"mirror_bride":
				if is_iznanka(s):
					atk += 4
					label = "Отражение"
			"mirror_pilgrim":
				if not is_iznanka(s):
					atk += 4
			"choir_cluster":
				atk += 3 * (living_slots(b).size() - 1)
			"star_eater":
				if int(b.candle) <= 2:
					atk += 4
			"boss_black_helmsman":
				atk += mini(HELM_MAX, HELM_ATK * int(b.get("held", b.hand.size())))
			"boss_white_mother":
				if is_iznanka(s) == (int(foe.moveIdx) % 2 == 0):
					atk += MOTHER_ATK
			"boss_first_painter":
				atk += PAINTER_ATK * int(b.get("sameSuit", 0))
			"boss_drowned_bellringer":
				if mv.type == "bell_cataclysm" and int(b.ward) >= 8:
					atk = maxi(1, atk - 6)
					mad = 0
					label = "Тихий звон"
			"boss_black_icon_tsar":
				if foe.phase2:
					atk += 4 * maxi(0, int(b.playedThisTurn) - 3)
		if atk != plain:
			why.append(("+%d особенность" if atk > plain else "−%d особенность") % absi(atk - plain))
		if int(foe.daze) > 0:
			atk = maxi(1, int(floor(atk * 0.6)))
			why.append("−40% ослабление")
	return {
		"shrouded": shrouded,
		"label": "??? · Во мгле" if shrouded else label,
		"name": label, # what it really is, for the replay of the blow
		"dmg": atk,
		"ward": int(mv.get("ward", 0)),
		"base": int(mv.get("val", 0)),
		"why": why,
		"mad": mad,
		"light": int(mv.get("light", 0)),
		"phobia": mv.has("phobia") or String(mv.get("type", "")) == "atk_web"
	}

# Simulate on a private engine so a hover never consumes real random draws or UIDs.
# Stop before the next deal: effects on drawing a future hand are private.
func forecast(s: Dictionary, hand_idx := -1, slot := 0) -> Dictionary:
	var trial = get_script().new()
	trial.rng.state = rng.state
	trial.uid_seq = uid_seq
	var copy := s.duplicate(true)
	var zones: Array = copy.battle.zones
	var report := {"ok": true, "incoming": 0, "heart": 0, "hidden": false, "foes": {}, "hp": int(s.hp)}
	if hand_idx >= 0:
		var card: Dictionary = copy.battle.hand[hand_idx]
		if not card.disguise.is_empty():
			return {"ok": false, "msg": "Нажмите на глаз в углу карты, чтобы узнать результат."}
		var result: Dictionary = trial.play_card(copy, hand_idx, slot)
		if not result.ok:
			return result
	for i in living_slots(s.battle):
		var z: Dictionary = zones[i]
		report.foes[i] = {"hp": int(z.get("hp", 0)), "ward": int(z.get("ward", 0))}
	if not copy.battle.is_empty():
		trial.end_turn(copy, report)
	if report.hidden:
		report.incoming = -1
	report.hp = int(copy.hp) if not report.hidden else -1
	return report

# One entry of the replay: who acted, what it did, and how everything stands after it
func _note_blow(s: Dictionary, slot: int, extra := {}) -> void:
	if tape == null:
		return
	var b: Dictionary = s.battle
	var beat := {"slot": slot, "hp": int(s.hp), "madness": int(s.madness), "ward": int(b.ward), "candle": int(b.candle), "zones": b.zones.duplicate(true)}
	beat.merge(extra)
	tape.append(beat)

func end_turn(s: Dictionary, report := {}) -> void:
	var b: Dictionary = s.battle
	if b.is_empty():
		return
	var pulled := is_iznanka(s) # only a turn played on the Reverse pulls, not one a foe ended there
	var answers := {} # settled first: a neighbour's blow must not change what was announced
	for i in living_slots(b):
		answers[i] = is_reacting(s, i)
	for i in answers:
		b.zones[i].answer = answers[i]
	if has_oklad(s, "beeswax_heart") and int(b.will) > 0:
		b.ward = int(b.ward) + int(b.will) * HEART_WARD
		if not report.is_empty():
			report.heart = int(b.will) * HEART_WARD

	b.held = b.hand.size() # the Helmsman counts what was left before it is discarded
	var kept := []
	for hc in b.hand:
		hc.webbed = false
		var te: Dictionary = hc.get("onTurnEnd", {})
		if te.has("selfDmg"):
			s.hp = maxi(0, int(s.hp) - int(te.selfDmg))
		if te.has("madness"):
			adjust_madness(s, int(te.madness))
		if hc.seal == "wax" or has_oklad(s, "stopped_pendulum"):
			kept.append(hc)
		else:
			b.discardPile.append(hc)
	b.hand = kept
	_note_blow(s, -1)

	if int(s.hp) <= 0:
		on_defeat(s)
		return

	b.closing = true
	for idx in 3:
		var foe: Dictionary = b.zones[idx]
		if foe.is_empty() or int(foe.hp) <= 0 or foe.get("fresh", false):
			continue
		if int(foe.burn) > 0:
			damage_foe(s, idx, int(foe.burn) * (2 if foe.id == "straw_effigy" else 1), {}, true)
			if not b.zones[idx].is_empty() and not has_oklad(s, "rot_flame"):
				b.zones[idx].burn = maxi(0, int(b.zones[idx].burn) - 2)
		if b.zones[idx].is_empty():
			_note_blow(s, idx, {"fell": String(foe.name)})
			continue
		foe = b.zones[idx]
		if int(foe.blight) > 0:
			foe.hp = maxi(0, int(foe.hp) - int(foe.blight))
			foe.blight = maxi(0, int(foe.blight) - 1)
			if int(foe.hp) == 0:
				if foe.id in ["self_burner", "sun_thief"]:
					adjust_candle(s, 2)
				b.zones[idx] = {}
				_note_blow(s, idx, {"fell": String(foe.name)})
				continue

		foe.ward = 0
		var it := enemy_intent(s, idx)
		if not report.is_empty():
			if it.shrouded:
				report.hidden = true
			elif not report.hidden:
				report.incoming += int(it.dmg)
		var mv := foe_move(s, idx)
		var blocked := 0
		var hurt := 0
		if int(it.dmg) > 0:
			var inc := int(it.dmg)
			if int(b.ward) > 0:
				var bl := mini(int(b.ward), inc)
				b.ward = int(b.ward) - bl
				inc -= bl
				blocked = bl
			if inc > 0:
				hurt = mini(int(s.hp), inc)
				s.hp = maxi(0, int(s.hp) - inc)
		if mv.has("ward"):
			foe.ward = int(foe.ward) + int(mv.ward)
		if mv.has("mad"):
			adjust_madness(s, int(it.mad))
		if mv.has("light"):
			adjust_candle(s, int(mv.light))
		if mv.has("phobia"):
			b.discardPile.append(make_card(String(mv.phobia)))
		if String(mv.get("type", "")) == "atk_web":
			b.discardPile.append(make_card("phobia_web"))
		if mv.has("summon"):
			call_foe(s, String(mv.summon))
		if int(foe.daze) > 0:
			foe.daze = int(foe.daze) - 1
		foe.reacted = is_reacting(s, idx)
		if not foe.reacted:
			foe.moveIdx = int(foe.moveIdx) + 1
		foe.erase("answer")
		_note_blow(s, idx, {"it": it, "who": String(foe.name), "hurt": hurt, "blocked": blocked})
		if int(s.hp) <= 0:
			on_defeat(s)
			return

	b.erase("closing")
	b.erase("held")
	for foe in b.zones.duplicate():
		if not foe.is_empty():
			foe.erase("fresh")
			break_boss(s, foe)
	if pulled and is_iznanka(s) and living_slots(b).size() > 0:
		adjust_madness(s, IZ_PULL)

	if not check_battle_end(s) and report.is_empty():
		begin_turn(s)

func is_found(s: Dictionary, tpl: Dictionary) -> bool:
	return not tpl.get("found", false) or tpl.id in s.get("unlocks", [])

func loot_cards(s: Dictionary) -> Array:
	return DataScript.CARDS.keys().filter(func(k):
		var c: Dictionary = DataScript.CARDS[k]
		return not c.get("isPhobia", false) and not c.get("isToken", false) and c.rarity != "basic" and is_found(s, c) and String(c.get("own", s.classId)) == s.classId)

# Shuffled loot whose first three always hold a card that does not cost 1 Will, so a turn is more than "any three cards"
func loot_offer(s: Dictionary) -> Array:
	var pool := shuffle_array(loot_cards(s))
	if rng.randf() < OWN_CARD:
		for i in pool.size():
			if DataScript.CARDS[pool[i]].has("own"):
				var own = pool.pop_at(i)
				pool.insert(rng.randi_range(0, mini(2, pool.size())), own)
				break
	var odd := func(k): return int(DataScript.CARDS[k].cost) != 1
	if pool.size() > 3 and not pool.slice(0, 3).any(odd):
		for i in range(3, pool.size()):
			if odd.call(pool[i]):
				var at := rng.randi_range(0, 2)
				if DataScript.CARDS[pool[at]].has("own"):
					at = (at + 1) % 3
				var other = pool[at]
				pool[at] = pool[i]
				pool[i] = other
				break
	return pool

func loot_oklads(s: Dictionary) -> Array:
	return DataScript.OKLADS.filter(func(o): return is_found(s, o) and not has_oklad(s, o.id))

# How much stronger than printed a card found now is
func temper_of(s: Dictionary, from_elite := false) -> int:
	return int(TEMPER[clampi(int(s.act), 1, TEMPER.size() - 1)]) + (ELITE_TEMPER if from_elite else 0)

# A card of the offer. One with neither damage nor Ward has nothing to temper: from act 2 on it comes with moss instead.
func found_card(s: Dictionary, id: String, temper: int) -> Dictionary:
	var fx: Dictionary = DataScript.CARDS[id].face.fx
	if ["dmg", "allDmg", "ward"].any(func(k): return fx.has(k)):
		return make_card(id, "", temper)
	return make_card(id, "moss" if temper >= int(TEMPER[2]) else "")

func reward_cards(s: Dictionary, from_boss: bool, wager: bool, from_elite := false) -> Array:
	var pool := loot_offer(s)
	var cards := []
	for i in mini(3, pool.size()):
		var nc := found_card(s, pool[i], temper_of(s, from_elite))
		if from_boss or (wager and rng.randf() < 0.5):
			var seals := ["gold", "wax", "glass", "moss"]
			nc.seal = seals[rng.randi_range(0, seals.size() - 1)]
		cards.append(nc)
	return cards

func pay(s: Dictionary, price: int) -> bool:
	if int(s.silver) < price:
		return false
	s.silver = int(s.silver) - price
	return true

func reroll_price(s: Dictionary) -> int:
	return REROLL_PRICE * (1 + int(s.reward.get("rerolls", 0)))

# Three other cards to choose from after a battle
func reroll_reward(s: Dictionary) -> bool:
	if s.reward.is_empty() or not pay(s, reroll_price(s)):
		return false
	s.reward.rerolls = int(s.reward.get("rerolls", 0)) + 1
	s.reward.cards = reward_cards(s, bool(s.reward.advanceAct), bool(s.reward.bell), bool(s.reward.get("seam", false)))
	return true

func restock_price(s: Dictionary) -> int:
	return RESTOCK_PRICE * (1 + int(s.shop.get("restocks", 0)))

func restock_shop(s: Dictionary) -> bool:
	if not pay(s, restock_price(s)):
		return false
	var old: Dictionary = s.shop
	open_shop(s, bool(old.get("disc", false)))
	for k in ["purgePrice", "potions", "seamSold"]:
		if old.has(k):
			s.shop[k] = old[k]
	s.shop.restocks = int(old.get("restocks", 0)) + 1
	return true

func potion_price(s: Dictionary) -> int:
	return POTION_PRICE * (1 + int(s.shop.get("potions", 0)))

func potion_heal(s: Dictionary) -> int:
	return mini(int(s.maxHp) - int(s.hp), int(round(float(s.maxHp) * POTION_HEAL)))

func buy_potion(s: Dictionary) -> bool:
	if potion_heal(s) <= 0 or not pay(s, potion_price(s)):
		return false
	s.hp = int(s.hp) + potion_heal(s)
	s.shop.potions = int(s.shop.get("potions", 0)) + 1
	return true

# Each next card burned in the same shop costs more
func buy_purge(s: Dictionary, idx: int) -> bool:
	var price := int(s.shop.purgePrice)
	if int(s.silver) < price or not purge_card(s, idx):
		return false
	pay(s, price)
	s.shop.purgePrice = price + PURGE_STEP
	return true

func check_battle_end(s: Dictionary) -> bool:
	var b: Dictionary = s.battle
	if b.is_empty():
		return false
	if int(s.hp) <= 0:
		on_defeat(s)
		return true
	if living_slots(b).size() > 0:
		return false

	s.stats.battlesWon = int(s.stats.battlesWon) + 1
	s.hp = mini(int(s.maxHp), int(s.hp) + int(VOW_WIN_HEAL[int(s.vow)]) + (5 if has_oklad(s, "hermit_lamp") else 0) + (3 if has_omen(s, "thaw") else 0))
	if b.kind in ["elite", "boss"]:
		var tally := "bosses" if b.kind == "boss" else "elites"
		s.stats[tally] = int(s.stats.get(tally, 0)) + 1

	if has_omen(s, "marked_road") and int(s.stats.battlesWon) % 3 == 0:
		seal_random_card(s, ["gold", "wax", "blood", "glass", "moss"][rng.randi_range(0, 4)])

	if b.kind == "boss" and int(s.act) >= LAST_ACT:
		s.battle = {}
		s.screen = "crossroad" if int(s.act) == LAST_ACT and can_go_deeper(s) else "victory"
		return true
	_grant_reward(s, b)
	return true

# Behind the broken icon lies one more act. The way is known after a first victory, or lit by the small lantern.
func can_go_deeper(s: Dictionary) -> bool:
	return s.get("deepOpen", false) or s.get("lantern", false)

func go_deeper(s: Dictionary) -> void:
	s.deep = true
	s.winCounted = true # the icon is broken already: whatever waits behind it, this pilgrimage is won
	if s.get("lantern", false):
		s.baseLight = mini(5, int(s.baseLight) + 1)
	_grant_reward(s, {"kind": "boss", "bellWager": false})

func _grant_reward(s: Dictionary, b: Dictionary) -> void:
	var mult := 2 if bool(b.bellWager) else 1
	var base_s := 50 if b.kind == "boss" else (ELITE_SILVER if b.kind == "elite" else 18)
	var gain := base_s * mult
	if has_oklad(s, "raven_coin"):
		gain = int(ceil(gain * 1.5))
	if has_oklad(s, "torn_purse"):
		gain /= 2
	if has_omen(s, "long_night"):
		gain = int(ceil(gain * 1.5))
	elif has_omen(s, "fair_year"):
		gain = int(ceil(gain * 0.8))
	s.silver = int(s.silver) + gain

	var seal_note := ""
	if bool(b.bellWager) or s.pendingCombo == "ice_hole_elite":
		var seals := ["gold", "wax", "blood", "glass", "moss"]
		var won: String = seals[rng.randi_range(0, seals.size() - 1)]
		var sealed := seal_random_card(s, won)
		if sealed != "":
			seal_note = "%s: печать на «%s»" % [DataScript.SEALS[won].name, sealed]

	var cards := reward_cards(s, b.kind == "boss", bool(b.bellWager), b.kind == "elite")

	var ok_offer := {}
	if (b.kind == "elite" or b.kind == "boss") and s.oklads.size() < 5:
		var avail := loot_oklads(s)
		if avail.size() > 0:
			ok_offer = avail[rng.randi_range(0, avail.size() - 1)].duplicate(true)

	var adv: bool = String(b.kind) == "boss"
	s.battle = {}
	s.reward = {"silver": gain, "bell": bool(b.bellWager), "cards": cards, "oklad": ok_offer, "advanceAct": adv, "sealed": seal_note, "rerolls": 0, "temper": temper_of(s, b.kind == "elite"), "seam": b.kind == "elite", "picks": 2 if has_oklad(s, "torn_purse") else 1}
	s.screen = "reward"

func claim_reward(s: Dictionary, card_idx: int, take_oklad := true, show_chapter := false) -> void:
	var rw: Dictionary = s.reward
	if rw.is_empty():
		return
	if card_idx >= 0 and card_idx < rw.cards.size():
		s.deck.append(rw.cards.pop_at(card_idx))
		rw.picks = int(rw.get("picks", 1)) - 1
		if int(rw.picks) > 0 and not rw.cards.is_empty():
			return # one more card to take
	var to_seam: bool = card_idx == SEAM_PICK and rw.get("seam", false)
	if take_oklad and not rw.oklad.is_empty():
		add_oklad(s, rw.oklad.id)
	var advanced := bool(rw.advanceAct)
	if advanced:
		s.act = int(s.act) + 1
		s.step = 0
		s.map = []
		s.hp = mini(int(s.maxHp), int(s.hp) + int(round(float(s.maxHp) * float(VOW_ACT_HEAL[int(s.vow)]))))
	s.reward = {}
	roll_fate_choices(s)
	s.screen = "chapter" if (advanced and show_chapter) else "fate"
	if to_seam:
		s.screen = "stitch"
		s.stitchBonusSeal = ""

# A seam bought in the shop leads back to the counter; leaving without sewing returns the silver
func buy_seam(s: Dictionary) -> bool:
	if s.shop.get("seamSold", false) or not pay(s, SEAM_PRICE):
		return false
	s.seamPaid = SEAM_PRICE
	s.stitchBonusSeal = ""
	s.screen = "stitch"
	return true

func stitch_in_workshop(s: Dictionary, idx_a: int, idx_b: int) -> Dictionary:
	if idx_a == idx_b or idx_a < 0 or idx_b < 0 or idx_a >= s.deck.size() or idx_b >= s.deck.size():
		return {}
	var ca: Dictionary = s.deck[idx_a]
	var cb: Dictionary = s.deck[idx_b]
	if ca.isPhobia or cb.isPhobia:
		return {}
	var ch := stitch_cards(ca, cb, String(s.get("stitchBonusSeal", "")), s.classId == "stitcher")
	var hi := maxi(idx_a, idx_b)
	var lo := mini(idx_a, idx_b)
	s.deck.remove_at(hi)
	s.deck.remove_at(lo)
	s.deck.append(ch)
	s.stitchBonusSeal = ""
	s.stats.cardsStitched = int(s.stats.cardsStitched) + 1
	s.stats.sewn = int(s.stats.get("sewn", 0)) + 1
	if s.has("seamPaid"):
		s.shop.seamSold = true
		s.seamPaid = 0
	leave_to_fate(s)
	return ch

func apply_seal_workshop(s: Dictionary, deck_idx: int, seal_id: String) -> bool:
	if deck_idx < 0 or deck_idx >= s.deck.size() or s.deck[deck_idx].isPhobia:
		return false
	s.deck[deck_idx].seal = seal_id
	leave_to_fate(s)
	return true

# Burns the chosen card. Phobias also heal 6; the last 5 ordinary cards cannot be burned.
func purge_card(s: Dictionary, idx: int) -> bool:
	if idx < 0 or idx >= s.deck.size():
		return false
	var was_phobia := bool(s.deck[idx].isPhobia)
	if not was_phobia and s.deck.size() <= 5:
		return false
	s.deck.remove_at(idx)
	if was_phobia:
		s.hp = mini(int(s.maxHp), int(s.hp) + 6)
	return true

func forge_cards(s: Dictionary, idxs: Array) -> void:
	for i in idxs:
		s.deck[i].permBonus = int(s.deck[i].get("permBonus", 0)) + 3

func open_shop(s: Dictionary, disc: bool) -> void:
	var cheap := (0.75 if disc else 1.0) * (0.7 if has_omen(s, "fair_year") else 1.0)
	var pool := loot_offer(s)
	var offers := []
	for i in mini(3, pool.size()):
		var nc := found_card(s, pool[i], temper_of(s))
		if rng.randf() < 0.45:
			var seals := ["gold", "wax", "glass", "blood", "moss"]
			nc.seal = seals[rng.randi_range(0, seals.size() - 1)]
		var bp := 42 if nc.rarity == "rare" else (28 if nc.rarity == "uncommon" else 18)
		offers.append({"card": nc, "price": int(round(bp * cheap)), "sold": false})
	var avail := loot_oklads(s)
	var ok_off := {}
	if avail.size() > 0:
		ok_off = {"oklad": avail[rng.randi_range(0, avail.size() - 1)].duplicate(true), "price": int(round(50 * cheap)), "sold": false}
	s.shop = {"cards": offers, "okladOffer": ok_off, "purgePrice": 16 if disc else 24, "disc": disc, "restocks": 0, "potions": 0}
	s.screen = "shop"

# A land of its own act tells its own stories, the next one on each pilgrimage; otherwise one is drawn
func open_event(s: Dictionary, land := "") -> void:
	if land != "":
		var own: Array = DataScript.EVENTS.filter(func(e): return e.get("land", "") == land)
		s.currentEvent = own[int(s.get("tale", 0)) % own.size()].duplicate(true)
		s.screen = "event"
		return
	var seen: Array = s.get("eventsSeen", [])
	var pool := []
	var fresh := []
	for e in DataScript.EVENTS:
		if e.has("land"):
			continue
		if e.has("lantern") and bool(e.lantern) != bool(s.get("lantern", false)):
			continue
		if is_found(s, e) and (e.id != "fallen_echo" or not s.get("fallenEcho", {}).is_empty()):
			pool.append(e)
			if not seen.has(e.id):
				fresh.append(e)
	if fresh.is_empty():
		fresh = pool
		seen = []
	var tale := fresh.filter(func(e): return e.has("lantern")) # the lantern's story comes up more often than the rest
	if not tale.is_empty() and rng.randf() < 0.3:
		fresh = tale
	s.currentEvent = fresh[rng.randi_range(0, fresh.size() - 1)].duplicate(true)
	seen.append(s.currentEvent.id)
	s.eventsSeen = seen
	s.screen = "event"

func has_phobia(s: Dictionary) -> bool:
	return s.deck.any(func(c): return c.isPhobia)

func can_choose(s: Dictionary, ch: Dictionary) -> bool:
	if int(ch.get("cost", 0)) > int(s.silver):
		return false
	return String(ch.get("need", "")) != "phobia" or has_phobia(s)

# Returns a short summary of anything random that happened
func resolve_event(s: Dictionary, choice_idx: int) -> String:
	var ev: Dictionary = s.currentEvent
	if ev.is_empty():
		return ""
	var ch: Dictionary = ev.choices[clampi(choice_idx, 0, ev.choices.size() - 1)]
	if not can_choose(s, ch):
		return ""
	s.silver = int(s.silver) - int(ch.get("cost", 0))
	var fx: Dictionary = ch.fx
	var notes: Array[String] = []
	if fx.has("chance"):
		var won := rng.randi_range(1, 100) <= int(fx.chance)
		notes.append("Удача!" if won else "Не повезло.")
		fx = fx.win if won else fx.lose
	_apply_event_fx(s, fx, notes)
	s.currentEvent = {}
	if fx.get("go_stitch", false):
		s.screen = "stitch"
		s.stitchBonusSeal = ""
	else:
		leave_to_fate(s)
	return " ".join(notes)

func _apply_event_fx(s: Dictionary, fx: Dictionary, notes: Array[String]) -> void:
	if fx.has("max_hp"):
		s.maxHp = int(s.maxHp) + int(fx.max_hp)
		s.hp = maxi(1, int(s.hp) + int(fx.max_hp))
	if fx.has("temper_all"):
		for c in s.deck:
			if not c.isPhobia:
				c.permBonus = int(c.get("permBonus", 0)) + int(fx.temper_all)
		notes.append("Все карты усилены на %d." % int(fx.temper_all))
	if fx.has("heal"):
		s.hp = clampi(int(s.hp) + int(fx.heal), 1, int(s.maxHp))
	if fx.has("hp"):
		s.hp = clampi(int(s.hp) + int(fx.hp), 1, int(s.maxHp))
		if int(fx.hp) < 0:
			notes.append("%d ОЗ." % int(fx.hp))
	if fx.has("silver"):
		s.silver = int(s.silver) + int(fx.silver)
		notes.append("+%d серебра." % int(fx.silver))
	if fx.has("madness"):
		adjust_madness(s, int(fx.madness))
	if fx.has("lantern"):
		s.lantern = fx.lantern
	if fx.has("base_light"):
		s.baseLight = clampi(int(s.baseLight) + int(fx.base_light), 0, 5)
	if fx.has("seal"):
		var sealed := seal_random_card(s, String(fx.seal))
		if sealed != "":
			notes.append("%s: «%s»." % [DataScript.SEALS[fx.seal].name, sealed])
	if fx.has("add_card"):
		var nc := make_card(String(fx.add_card), "", int(fx.get("bonus", 0)))
		s.deck.append(nc)
		notes.append("Новая карта: «%s»." % String(nc.face.name))
	if fx.has("phobia"):
		s.deck.append(make_card(String(fx.phobia)))
	if fx.get("purge_phobia", false):
		remove_one_phobia(s)
	if fx.get("oklad", false):
		var avail := loot_oklads(s)
		var got: Dictionary = avail[rng.randi_range(0, avail.size() - 1)] if avail.size() > 0 else {}
		if not got.is_empty() and add_oklad(s, got.id):
			notes.append("Талисман: «%s»." % String(got.name))
		else:
			s.silver = int(s.silver) + 30
			notes.append("Киот полон: +30 серебра.")
	if fx.get("echo", false):
		if not s.get("fallenEcho", {}).is_empty():
			var hc: Dictionary = s.fallenEcho.duplicate(true)
			hc.uid = next_uid("echo")
			hc.permBonus = int(hc.get("permBonus", 0)) + 3
			s.deck.append(hc)
		else:
			s.deck.append(make_card("crimson_stitchery", "gold", 2))

func leave_to_fate(s: Dictionary) -> void:
	if s.has("seamPaid"):
		s.silver = int(s.silver) + int(s.seamPaid)
		s.erase("seamPaid")
		s.screen = "shop"
		return
	s.screen = "fate"
	roll_fate_choices(s)

func extract_echo(s: Dictionary) -> Dictionary:
	for i in range(s.deck.size() - 1, -1, -1):
		if s.deck[i].stitched:
			return s.deck[i].duplicate(true)
	return {}

func on_defeat(s: Dictionary) -> void:
	var ec := extract_echo(s)
	if not ec.is_empty():
		s.fallenEcho = ec
	s.battle = {}
	s.screen = "defeat"

func save_json(path: String, dict: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(dict))

func load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(txt)
	return revive_vectors(parsed) if typeof(parsed) == TYPE_DICTIONARY else {}

# JSON stores Vector2i as "(x, y)" text; turn it back so saved runs can be drawn again.
func revive_vectors(v):
	match typeof(v):
		TYPE_DICTIONARY:
			for k in v:
				v[k] = revive_vectors(v[k])
		TYPE_ARRAY:
			for i in v.size():
				v[i] = revive_vectors(v[i])
		TYPE_STRING:
			if v.begins_with("(") and v.ends_with(")"):
				var p: PackedStringArray = v.substr(1, v.length() - 2).split(",")
				if p.size() == 2 and p[0].strip_edges().is_valid_int() and p[1].strip_edges().is_valid_int():
					return Vector2i(int(p[0]), int(p[1]))
	return v
