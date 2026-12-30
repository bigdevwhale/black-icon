extends SceneTree

const Rules := preload("res://game/engine.gd")
const Data := preload("res://game/data.gd")
const Mastery := preload("res://game/mastery.gd")
const Discoveries := preload("res://game/discoveries.gd")
var eng := Rules.new()

func _init() -> void:
	call_deferred("_test")

func eng_run_plain() -> Dictionary:
	var r := eng.create_run("stitcher")
	eng.start_battle(r, "normal")
	return r

func _test() -> void:
	eng.rng.seed = 481
	var r := eng.create_run("stitcher")
	eng.start_battle(r, "normal", "", ["poludnitsa", "swamp_ikotka", "birch_wolf"])
	# One deed of the candle a turn, chosen by the side of the hand; both only move the Morok.
	r.madness = 20
	assert(eng.can_snuff(r) and not eng.can_kindle(r) and not eng.kindle_blood(r))
	assert(eng.snuff_candle(r) and r.battle.will == 4 and r.battle.nextWill == 0 and r.madness == 40)
	assert(not eng.snuff_candle(r))
	r.madness = 60
	assert(not eng.can_kindle(r)) # already used this turn
	r.battle.candleUsed = false
	var blood := int(r.hp)
	assert(not eng.can_snuff(r) and eng.kindle_blood(r) and r.hp == blood - 3 and r.madness == 40)
	# Every foe shows its blow, wherever it stands, and the forecast is always exact.
	for slot in 3:
		assert(int(eng.enemy_intent(r, slot).dmg) + int(eng.enemy_intent(r, slot).ward) > 0)
	assert(eng.forecast(r).hp >= 0 and eng.forecast(r).incoming > 0)
	# The flame only pictures the Morok.
	assert([0, 20, 50, 99, 100].map(func(v): return eng.flame_of({"madness": v})) == [5, 4, 3, 1, 0])
	_test_old_save()

	var meta := {}
	var rec := Mastery.record(meta, "stitcher")
	r.stats.battlesWon = 6
	assert(Mastery.collect(meta, r))
	assert(not Mastery.collect(meta, r) and rec.points == 6)
	var restored: Dictionary = eng.revive_vectors(JSON.parse_string(JSON.stringify(r)))
	assert(not Mastery.collect(meta, restored) and rec.points == 6)
	assert(Mastery.record(meta, "whisperer").points == 0)
	rec.gift = 2
	var next := eng.create_run("stitcher")
	Mastery.apply_gift(next, rec)
	assert(next.hp == 70 and next.maxHp == 70)
	rec.gift = 3
	rec.points = 12
	next = eng.create_run("stitcher")
	Mastery.apply_gift(next, rec)
	eng.start_battle(next, "normal")
	assert(next.battle.will == 4)
	next.stats.battlesWon = 1
	eng.start_battle(next, "normal")
	assert(next.battle.will == 3)

	var cases := 0
	for cid in Data.CARDS:
		for side in [0, 60]:
			var test := eng.create_run("stitcher")
			eng.start_battle(test, "normal")
			test.madness = side
			test.battle.hand = [eng.make_card(cid)]
			test.battle.will = 9
			test.battle.zones[1].threaded = true
			test.battle.zones[0].threaded = true
			var state := eng.rng.state
			var uid := eng.uid_seq
			var before := test.duplicate(true)
			var forecast := eng.forecast(test, 0, 0)
			assert(eng.rng.state == state and eng.uid_seq == uid and before == test)
			assert(forecast.ok and eng.play_card(test, 0, 0).ok)
			for i in 2:
				var z: Dictionary = {} if test.battle.is_empty() else test.battle.zones[i]
				assert(forecast.foes[i].hp == int(z.get("hp", 0)))
				assert(forecast.foes[i].ward == int(z.get("ward", 0)))
			# Test the real end of this turn without any future draw effects.
			if not test.battle.is_empty():
				test.battle.drawPile = []
				test.battle.discardPile = []
				eng.end_turn(test)
			assert(test.hp == forecast.hp)
			cases += 1
	var boss_run := eng.create_run("stitcher")
	eng.start_battle(boss_run, "boss", "boss_drowned_bellringer")
	var boss: Dictionary = boss_run.battle.zones[0]
	boss.moveIdx = 2
	var loud := eng.enemy_intent(boss_run, 0)
	boss_run.battle.ward = 8
	var muted := eng.enemy_intent(boss_run, 0)
	assert(loud.dmg - muted.dmg == 6 and muted.mad == 0)
	eng.start_battle(boss_run, "boss", "boss_black_icon_tsar")
	boss = boss_run.battle.zones[0]
	eng.damage_foe(boss_run, 0, int(boss.hp * 0.6))
	var base := int(eng.enemy_intent(boss_run, 0).dmg)
	boss_run.battle.playedThisTurn = 5
	assert(boss.phase2 and eng.enemy_intent(boss_run, 0).dmg == base + 8)
	for side in [10, 60]: # the tow burns on the Face and holds on the Reverse
		eng.start_battle(boss_run, "boss", "boss_midnight_spinner")
		boss_run.madness = side
		boss_run.battle.hand.clear()
		eng.begin_turn(boss_run)
		assert(boss_run.battle.hand.back().webbed == (side == 60))

	# Discounts keep a paid Chimera at 1 Will, and needles stop scaling at the cap.
	var sewn := eng.create_run("stitcher")
	var needle: Dictionary = sewn.deck.back()
	needle.seal = "blood"
	eng.add_oklad(sewn, "paraskeva_needle")
	assert(eng.card_cost(sewn, needle) == 1)
	# Her first seam is free of surcharge, sewing a Chimera again is not, and no discount takes that one below 2.
	var once := eng.stitch_cards(eng.make_card("bone_needle_jab"), eng.make_card("board_strike"), "", true)
	var twice := eng.stitch_cards(once, eng.make_card("board_strike"), "", true)
	assert(int(once.cost) == 1 and int(twice.cost) == 2)
	assert(eng.card_cost(sewn, once) == 1 and eng.card_cost(sewn, twice) == 2)
	var capped := eng.stitch_scaling(sewn, {"scaleStitches": 4}, 2)
	for i in 6:
		sewn.deck.append(needle.duplicate(true))
	assert(capped == 12 and eng.stitch_scaling(sewn, {"scaleStitches": 4}) == 12)

	# Any route across the act map meets two fights, every land can be reached, trails never cross.
	for n in 240:
		var act_no := 1 + n % 4
		var plan := eng.build_act_map(act_no)
		assert(plan.size() == [5, 6, 5, 3][act_no - 1])
		var lands := []
		for row in plan:
			for node in row:
				if not node.is_empty():
					assert(not eng.land_tpl(node.id).is_empty())
					lands.append(node.id)
		for own in [["boundary_stone"], ["sunken_bell", "river_ferry"], ["royal_gate", "ice_confession"], ["unpainted_room"]][act_no - 1]:
			assert(lands.count(own) == 1)
		assert(lands.has("red_stitchery"))
		var routes := [0, 1, 2].filter(func(l): return not plan[0][l].is_empty()).map(func(l): return [l])
		for step in plan.size() - 1:
			var grown := []
			var reached := {}
			for hi in 3:
				for lo in range(hi + 1, 3):
					if not plan[step][hi].is_empty() and not plan[step][lo].is_empty():
						assert(plan[step][hi].next.max() <= plan[step][lo].next.min())
			for route in routes:
				for lane in plan[step][route.back()].next:
					reached[lane] = true
					grown.append(route + [lane])
			assert(reached.size() == plan[step + 1].filter(func(x): return not x.is_empty()).size())
			routes = grown
		for route in routes:
			var fights := 0
			for step in route.size():
				if eng.land_tpl(plan[step][route[step]].id).kind in ["battle", "elite"]:
					fights += 1
			assert(fights >= eng.FIGHTS_PER_ACT)
	# A run saved mid-act keeps its map and offers only connected lands; older saves get a map.
	var trip := eng.create_run("stitcher")
	eng.choose_land(trip, 1)
	trip.battle = {}
	eng.leave_to_fate(trip)
	trip = eng.revive_vectors(JSON.parse_string(JSON.stringify(trip)))
	eng.roll_fate_choices(trip)
	assert(trip.landChoices.map(func(l): return int(l.lane)) == trip.map[0][int(trip.trail[0])].next.map(func(l): return int(l)))
	for key in ["map", "trail", "lane", "unlocks"]:
		trip.erase(key)
	trip.step = 3
	eng.roll_fate_choices(trip)
	assert(trip.landChoices.size() == 3)
	eng.choose_land(trip, 0)
	trip.battle = {}
	eng.leave_to_fate(trip)
	eng.choose_land(trip, 0)
	trip.battle = {}
	eng.leave_to_fate(trip)
	assert(trip.landChoices[0].kind == "boss")

	# Each boss breaks exactly once at half health, by a blow or by poison at the end of the turn.
	for bid in Data.BOSS_LANDS:
		var duel := eng.create_run("stitcher")
		eng.start_battle(duel, "boss", bid)
		duel.battle.zones[1] = {} # nobody shields the master
		var chief: Dictionary = duel.battle.zones[0]
		var least := 0 if bid == "boss_wolf_shepherd" else 10
		var rage := int(chief.enrageDmg)
		eng.damage_foe(duel, 0, int(chief.hp * 0.55))
		assert(chief.phase2 and int(chief.ward) >= least)
		var after := int(chief.enrageDmg)
		assert(after >= rage)
		eng.damage_foe(duel, 0, 20)
		assert(int(chief.enrageDmg) == after)
		eng.start_battle(duel, "boss", bid)
		duel.hp = 200
		duel.maxHp = 200
		chief = duel.battle.zones[0]
		chief.blight = int(chief.hp * 0.6)
		eng.end_turn(duel)
		assert(chief.phase2 and int(chief.ward) >= least)
	assert(eng.trait_text({"id": "boss_midnight_spinner", "phase2": false}) != "")

	# Discoveries: nothing found is offered early, everything is offered once found, nothing is counted twice.
	var fresh_run := eng.create_run("stitcher")
	assert(eng.loot_cards(fresh_run).all(func(k): return not Data.CARDS[k].get("found", false)))
	var base_pool := eng.loot_cards(fresh_run).size()
	fresh_run.unlocks = Discoveries.LIST.map(func(d): return d.id)
	assert(eng.loot_cards(fresh_run).size() == base_pool + 6 and eng.loot_oklads(fresh_run).size() == Data.OKLADS.size())
	for d in Discoveries.LIST:
		assert(Discoveries.title(d, Data) != "")
	var profile := {}
	fresh_run.unlocks = []
	fresh_run.stats.elites = 1
	assert(Discoveries.collect(profile, fresh_run).map(func(d): return d.id) == ["bear_paw"])
	assert(Discoveries.collect(profile, fresh_run).is_empty() and int(profile.feats.elites) == 1)
	fresh_run = eng.revive_vectors(JSON.parse_string(JSON.stringify(fresh_run)))
	assert(Discoveries.collect(profile, fresh_run).is_empty() and int(profile.feats.elites) == 1)
	var wolf := eng.create_run("iconographer")
	eng.add_oklad(wolf, "wolf_frame")
	eng.start_battle(wolf, "normal")
	var strike := eng.make_card("board_strike")
	assert(eng.scaled_power(wolf, strike, 7, "dmg", true) == eng.scaled_power(wolf, strike, 7, "dmg") + 4)

	_test_replay_content(eng)
	# The Reverse: a run that has not met it by its third fight in act 1 is shown it once, others are left alone.
	var omen := eng.create_run("stitcher")
	eng.start_battle(omen, "normal")
	assert(not omen.battle.has("omen") and not eng.is_iznanka(omen))
	omen.stats.battlesWon = 2
	eng.start_battle(omen, "boss", "boss_midnight_spinner")
	assert(omen.battle.omen and eng.is_iznanka(omen) and omen.izSeen)
	omen.madness = 10
	eng.start_battle(omen, "normal")
	assert(not omen.battle.has("omen") and int(omen.madness) == 10)
	# Every offer holds a card that does not cost 1 Will.
	for n in 60:
		assert(eng.loot_offer(omen).slice(0, 3).any(func(k): return int(Data.CARDS[k].cost) != 1))
		assert(eng.loot_offer(omen).size() == eng.loot_cards(omen).size())
	# Talismans of the two sides
	for pair in [["old_believer_crown", 3, 0], ["seven_eyes", 0, 4]]:
		var sided := eng.create_run("stitcher")
		var plain_hit := eng.make_card("board_strike")
		eng.add_oklad(sided, pair[0])
		for n in 2:
			sided.madness = [10, 60][n]
			assert(eng.scaled_power(sided, plain_hit, 7, "dmg") == 7 + pair[n + 1])
	# The forecast names the Ward that the wax heart will add, and still tells the truth.
	var waxen := eng.create_run("stitcher")
	eng.add_oklad(waxen, "beeswax_heart")
	eng.start_battle(waxen, "normal")
	waxen.battle.hand = []
	var told := eng.forecast(waxen)
	assert(int(told.heart) == 15 and int(told.hp) == int(waxen.hp) - maxi(0, int(told.incoming) - 15))
	assert(int(eng.forecast(eng_run_plain()).heart) == 0)

	# Foes that answer the player: shown at once, struck as shown, never twice in a row.
	var reacting := {"birch_wolf": {}, "poludnitsa": {"ward": 10}, "drowned_deacon": {"madness": 55}, "self_burner": {"hurt": true},
		"forest_mother": {"hurt": true}, "salt_widow": {"ward": 14}}
	for id in Data.ENEMIES:
		assert(Data.ENEMIES[id].has("react") == reacting.has(id))
	for id in reacting:
		var duel := eng.create_run("stitcher")
		eng.start_battle(duel, "normal")
		var foe: Dictionary = duel.battle.zones[0]
		foe.id = id
		foe.moves = Data.ENEMIES[id].moves.duplicate(true)
		foe.moveIdx = 0
		duel.madness = 20
		if id != "birch_wolf":
			assert(not eng.is_reacting(duel, 0))
		else:
			duel.battle.zones[1] = {}
			duel.battle.zones[2] = {}
		duel.battle.ward = reacting[id].get("ward", 0)
		duel.madness = reacting[id].get("madness", 20)
		if reacting[id].has("hurt"):
			foe.hp = int(foe.maxHp / 2)
		var move: Dictionary = Data.ENEMIES[id].react.move
		assert(eng.is_reacting(duel, 0) and eng.foe_move(duel, 0) == move)
		assert(eng.enemy_intent(duel, 0).base == int(move.get("val", 0)))
		duel.battle.hand = []
		var seen_hp: Dictionary = eng.forecast(duel)
		eng.end_turn(duel)
		assert(int(duel.hp) == int(seen_hp.hp))
		assert(foe.reacted and int(foe.moveIdx) == 0 and not foe.has("answer") and not eng.is_reacting(duel, 0))
	# Both tools guard, and the brush picks the strongest unsealed card rather than the first.
	for who in ["iconographer", "stitcher"]:
		var tool := eng.create_run(who)
		eng.start_battle(tool, "normal")
		tool.battle.ward = 0
		tool.madness = 0
		tool.battle.hand = ["linen_ward", "two_finger_sign", "board_strike"].map(func(k): return eng.make_card(k))
		assert(eng.use_relic(tool) and int(tool.battle.ward) == 6 and not eng.use_relic(tool))
		assert(tool.battle.hand.slice(0, 3).map(func(c): return c.seal) == (["", "gold", ""] if who == "iconographer" else ["", "", ""]))
	# Gold is not wasted on a card there is no Will for, unless nothing else is left.
	var brush := eng.create_run("iconographer")
	eng.start_battle(brush, "normal")
	brush.madness = 0
	brush.battle.will = 1
	brush.battle.hand = ["fire_baptism", "board_strike"].map(func(k): return eng.make_card(k))
	eng.gild_best(brush)
	assert(brush.battle.hand[0].seal == "" and brush.battle.hand[1].seal == "gold")
	eng.gild_best(brush)
	assert(brush.battle.hand[0].seal == "gold" and eng.gild_best(brush) == "")
	# Silver: every service takes its price once, grows dearer, and never sells on credit.
	var rich := eng.create_run("stitcher")
	rich.silver = 200
	rich.hp = 20
	eng.open_shop(rich)
	var goods: Array = rich.shop.cards.map(func(o): return o.card.uid)
	assert(eng.restock_shop(rich) and int(rich.silver) == 180 and eng.restock_price(rich) == 40)
	assert(rich.shop.cards.map(func(o): return o.card.uid) != goods)
	var dose := eng.potion_heal(rich)
	assert(eng.buy_potion(rich) and int(rich.silver) == 150 and int(rich.hp) == 20 + dose and eng.potion_price(rich) == 60)
	var cards_had: int = rich.deck.size()
	assert(eng.buy_purge(rich, 0) and int(rich.silver) == 126 and int(rich.shop.purgePrice) == 36 and rich.deck.size() == cards_had - 1)
	assert(eng.restock_shop(rich) and int(rich.shop.purgePrice) == 36 and eng.potion_price(rich) == 60) # new goods do not reset prices
	rich.hp = rich.maxHp
	assert(not eng.buy_potion(rich) and int(rich.silver) == 86)
	rich.reward = {"silver": 0, "cards": eng.reward_cards(rich, false), "oklad": {}, "advanceAct": false}
	assert(eng.reroll_reward(rich) and int(rich.silver) == 71 and eng.reroll_price(rich) == 30 and rich.reward.cards.size() == 3)
	rich.silver = 29
	assert(not eng.reroll_reward(rich) and int(rich.silver) == 29)
	# The raven coin pays for silver that is kept, and spending it is felt at once.
	var purse := eng.create_run("stitcher")
	var blow: Dictionary = eng.make_card("board_strike")
	var bare := eng.scaled_power(purse, blow, 7, "dmg")
	purse.oklads.append({"id": "raven_coin"})
	for pair in [[39, 0], [40, 1], [125, 3], [900, 4]]:
		purse.silver = pair[0]
		assert(eng.scaled_power(purse, blow, 7, "dmg") == bare + pair[1])
	assert(eng.scaled_power(purse, blow, 7, "ward") == bare)
	# Vows never get easier, and from the fourth on a victory no longer heals.
	for v in 5:
		assert(eng.VOW_HP[v + 1] > eng.VOW_HP[v] and eng.VOW_ATK[v + 1] >= eng.VOW_ATK[v] and eng.VOW_WIN_HEAL[v + 1] <= eng.VOW_WIN_HEAL[v])
	for v in [3, 4]:
		var won := eng.create_run("stitcher", v)
		eng.start_battle(won, "normal")
		won.hp = 20
		won.battle.zones = [{}, {}, {}]
		assert(eng.check_battle_end(won) and int(won.hp) == (24 if v == 3 else 20))
	# Every poison of the Whisperer lands one stronger, and her cards say so.
	for who in ["whisperer", "stitcher"]:
		var fen := eng.create_run(who)
		eng.start_battle(fen, "normal")
		var more := 1 if who == "whisperer" else 0
		eng.apply_blight(fen, 0, 4)
		assert(int(fen.battle.zones[0].blight) == 4 + more)
		assert(eng.effect_rows(fen, eng.make_card("viper_knot"), false).any(func(row): return row[1] == "%d яда" % (9 + more)))
	for cls in Data.CLASSES:
		assert(cls.deck.size() + (1 if cls.stitch.size() == 2 else 0) == 10)
		if cls.stitch.size() == 2: # the first Chimera is paid in full
			var first: Array = eng.create_run(cls.id, 0).deck.filter(func(c): return c.stitched)
			assert(first.size() == 1 and int(first[0].cost) == 2)
	# A run meets new company while there is any.
	var road := eng.create_run("stitcher")
	for n in Data.NORMAL_SETS[1].size():
		eng.start_battle(road, "normal")
	assert(road.metSets.size() == Data.NORMAL_SETS[1].size() and road.metSets.all(func(x): return road.metSets.count(x) == 1))

	# Every ordinary encounter can be drawn, with valid art and a readable intent.
	var met := {}
	for act in Data.NORMAL_SETS:
		for n in 80:
			for foe in eng.build_foes(act, "normal", "", 0):
				if not foe.is_empty():
					met[foe.id] = true
	for id in ["bannik", "net_drowner", "white_silent", "lamp_moth", "ice_chorister", "raven_sexton"]:
		assert(met.has(id) and Data.ENEMIES[id].sheet == 3)

	# The map tells who waits: the company shown is the one met, and no route meets the same one twice.
	for act in Data.NORMAL_SETS:
		for n in 40:
			var plan_run := eng.create_run("stitcher", 0, {}, false, n % 2 == 0)
			plan_run.act = act
			plan_run.map = []
			eng.roll_fate_choices(plan_run)
			var ways := [0, 1, 2].filter(func(l): return not plan_run.map[0][l].is_empty()).map(func(l): return [l])
			for step in plan_run.map.size() - 1:
				var longer := []
				for way in ways:
					for lane in plan_run.map[step][way.back()].next:
						longer.append(way + [lane])
				ways = longer
			for way in ways:
				var company := []
				for step in way.size():
					var who: Array = plan_run.map[step][way[step]].get("foes", [])
					if not who.is_empty():
						assert(not who in company)
						company.append(who)
			if n % 4 > 1:
				plan_run = eng.revive_vectors(JSON.parse_string(JSON.stringify(plan_run)))
			while int(plan_run.step) < eng.map_steps(plan_run):
				var lane := int(plan_run.landChoices[0].lane)
				var kind := String(plan_run.landChoices[0].kind)
				var promised: Array = eng.land_foes(plan_run, int(plan_run.step), lane).duplicate()
				assert(promised.is_empty() == not (kind in ["battle", "elite"]))
				eng.choose_land(plan_run, 0)
				if kind in ["battle", "elite"]: # and once passed, the map still shows who was fought there
					assert(eng.land_foes(plan_run, int(plan_run.step) - 1, lane) == promised)
					assert(plan_run.battle.zones.filter(func(z): return not z.is_empty()).map(func(z): return z.id) == promised)
					plan_run.stats.battlesWon += 1
				plan_run.battle = {}
				eng.leave_to_fate(plan_run)
	# The bell with the rim may fell a foe through the thread before its own turn comes.
	var toll := eng.create_run("bellringer")
	eng.add_oklad(toll, "sunken_bell_rim")
	eng.start_battle(toll, "normal", "", ["poludnitsa", "birch_wolf"])
	toll.battle.zones[0].threaded = true
	toll.battle.zones[1].threaded = true
	toll.battle.zones[1].hp = 2
	assert(eng.use_relic(toll) and toll.battle.zones[1].is_empty() and int(toll.battle.zones[0].daze) == 1)
	# The Reverse has a price, and act 1 stops being gentle after the first win.
	var price := eng.create_run("stitcher")
	eng.start_battle(price, "normal", "", ["poludnitsa", "poludnitsa"])
	var calm_blow := int(eng.enemy_intent(price, 0).dmg)
	var calm_hp := int(price.battle.zones[0].maxHp)
	price.madness = 50
	assert(int(eng.enemy_intent(price, 0).dmg) == calm_blow + Rules.IZ_ATK)
	price.madness = 0
	price.stats.battlesWon = 1
	eng.start_battle(price, "normal", "", ["poludnitsa", "poludnitsa"])
	assert(int(eng.enemy_intent(price, 0).dmg) == calm_blow + Rules.ACT1_ATK and int(price.battle.zones[0].maxHp) > calm_hp)
	# A player who has won before meets rougher ordinary fights there; elites and masters stay the same.
	var grim_hp := int(price.battle.zones[0].maxHp)
	# The very first pilgrimage is gentler.
	price.firstRun = true
	eng.start_battle(price, "normal", "", ["poludnitsa", "poludnitsa"])
	assert(int(eng.enemy_intent(price, 0).dmg) == calm_blow + Rules.NOVICE_ATK and int(price.battle.zones[0].maxHp) < grim_hp)
	price.firstRun = false
	price.deepOpen = true
	eng.start_battle(price, "normal", "", ["poludnitsa", "poludnitsa"])
	assert(int(eng.enemy_intent(price, 0).dmg) == calm_blow + Rules.ACT1_ATK + Rules.VETERAN_ATK and int(price.battle.zones[0].maxHp) > grim_hp)
	for kind in ["elite", "boss"]:
		var usual: Dictionary = eng.build_foes(1, kind, "", 0, [], ["leshy"], true, false)[0]
		var rough: Dictionary = eng.build_foes(1, kind, "", 0, [], ["leshy"], true, true)[0]
		assert(usual.maxHp == rough.maxHp and usual.enrageDmg == rough.enrageDmg)
	# A vow never makes a foe weaker than the vow below it, whatever bonus it swallows.
	for act in [1, 3, 4]:
		for kind in ["normal", "boss"]:
			for vow in range(1, 6):
				var below: Dictionary = eng.build_foes(act, kind, "", vow - 1, [], ["leshy"], act == 1, act == 1)[0]
				var above: Dictionary = eng.build_foes(act, kind, "", vow, [], ["leshy"], act == 1, act == 1)[0]
				assert(int(above.maxHp) >= int(below.maxHp) and int(above.enrageDmg) >= int(below.enrageDmg))
	# Every land with a story of its own tells another one on the next pilgrimage.
	for land in Data.LANDS.filter(func(l): return l.has("event")):
		var tales := []
		for n in 2:
			price.tale = float(n) # a loaded save holds floats
			eng.open_event(price, land.event)
			assert(String(price.currentEvent.land) == land.id)
			tales.append(price.currentEvent.id)
		assert(tales[0] != tales[1])

	var ui = load("res://game/main.tscn").instantiate()
	ui.run_path = "res://build/test-run.json"
	ui.meta_path = "res://build/test-meta.json"
	root.add_child(ui)
	ui.lang = "ru" # whatever the system speaks
	ui.snd.muted = true
	ui.meta.mastery = {}
	ui.start_new_run(false)
	ui._trigger_action("pick_intro_choice", 0)
	ui._enter_chosen_land(0)
	ui.s.battle.hand = [ui.s.deck.back().duplicate(true)]
	ui.s.battle.zones[0].hp = 60
	var dmg := int(eng.card_face_chips(ui.s, ui.s.battle.hand[0], false)[0].text)
	assert(60 - eng.forecast(ui.s, 0, 0).foes[0].hp == dmg)
	var before_play: Dictionary = ui.s.duplicate(true)
	for code in [KEY_F, KEY_1, KEY_SPACE, KEY_R]:
		var key := InputEventKey.new()
		key.keycode = code
		key.pressed = true
		ui._unhandled_input(key)
	ui._trigger_action("snuff_candle", null)
	ui._try_play_hand_card(0, 0)
	assert(ui.preview_flip and before_play == ui.s)
	ui._toggle_preview()
	ui._try_play_hand_card(0, 0)
	assert(ui.s.battle.zones[0].hp == 60 - dmg)
	ui.resume_saved_run()
	assert(ui.s.battle.zones[0].hp == 60 - dmg and not ui.preview_flip)
	ui._trigger_action("open_settings", null)
	ui._set_volume("music", 0.42)
	assert(ui.overlay == "settings" and is_equal_approx(ui.eng.load_json(ui.meta_path).settings.music, 0.4))
	ui._close_overlay()
	# The foes' turn is replayed blow by blow, but it is settled and saved at once; skipping loses nothing.
	for way in ["watch", "key", "click", "action", "resume", "death"]:
		ui.start_new_run(false)
		ui.s.tutorial = false
		ui.s.firstRun = false
		ui.eng.start_battle(ui.s, "normal", "", ["poludnitsa", "birch_wolf"])
		ui._reset_combat_view()
		if way == "death":
			ui.s.hp = 9
		var hp_then := int(ui.s.hp)
		ui._do_end_turn()
		var real: Dictionary = ui.replay.final
		assert(ui.replay.beats.size() == (2 if way == "death" else 3) and ui.s != real and int(ui.s.hp) == hp_then)
		var harm := 0
		for beat in ui.replay.beats:
			harm += int(beat.get("hurt", 0))
		assert(harm > 0 and int(real.hp) == hp_then - harm)
		if way == "death":
			assert(real.screen == "defeat" and ui.s.screen == "battle" and not FileAccess.file_exists(ui.run_path))
		else:
			assert(int(ui.eng.load_json(ui.run_path).hp) == int(real.hp))
		match way:
			"watch", "death":
				var steps := 0
				var last_hp := hp_then
				while not ui.replay.is_empty():
					ui._step_replay(0.05)
					assert(int(ui.s.hp) <= last_hp)
					last_hp = int(ui.s.hp)
					steps += 1
				assert(steps > 10 and steps < 50)
			"key":
				var tap := InputEventKey.new()
				tap.keycode = KEY_SPACE
				tap.pressed = true
				ui._unhandled_input(tap)
			"click":
				var press := InputEventMouseButton.new()
				press.button_index = MOUSE_BUTTON_LEFT
				press.pressed = true
				ui._gui_input(press)
			"action":
				ui._trigger_action("goto_cover", null)
				ui.menu_mode = ""
			"resume":
				ui.resume_saved_run()
		assert(ui.replay.is_empty() and int(ui.s.hp) == int(real.hp))
		if way != "death":
			assert(int(ui.s.battle.turn) == 2)
	# Every starting gift: the previewed card must be the card the pilgrim leaves with
	for ci in ui.DataScript.CLASSES.size():
		for pick in 2:
			ui._trigger_action("pick_class", ci)
			ui.start_new_run(true)
			var fx: Dictionary = ui.StoryScript.CLASS_INTROS[ui.s.classId].choices[pick].fx
			var shown: Dictionary = ui._gift_card(fx).duplicate(true)
			ui._trigger_action("pick_intro_choice", pick)
			if shown.is_empty():
				continue
			assert(ui.s.deck.any(func(c): return c.id == shown.id and c.seal == shown.seal and int(c.permBonus) == int(shown.permBonus)))
	# Each lesson points at something and the chain moves on
	for step in ui.StoryScript.TUTORIAL_STEPS:
		assert(not ui._lesson_spots(step).is_empty())
		ui.s.tutorial = true
		ui.s.tutStep = step
		ui._advance_tutorial()
		assert(ui.s.tutStep != step)
	# A guided run opens with the same two foes for everyone; later fights and plain runs are drawn as usual
	for cls in Data.CLASSES:
		for n in 5:
			var guided := eng.create_run(cls.id, 0, {}, false, true)
			eng.start_battle(guided, "normal")
			assert(guided.battle.zones.slice(0, 2).map(func(z): return z.id) == Rules.FIRST_FIGHT and guided.battle.zones[2].is_empty())
			guided.stats.battlesWon = 1
			eng.start_battle(guided, "normal")
			assert("+".join(guided.metSets.slice(1)) != "+".join(Rules.FIRST_FIGHT))
	# The frame of the first lesson holds every foe whole, and the lessons take three fights
	for foes in [["birch_wolf"], Rules.FIRST_FIGHT, ["swamp_ikotka", "swamp_ikotka", "swamp_ikotka"]]:
		ui.start_new_run(true)
		ui.eng.start_battle(ui.s, "normal")
		ui.s.battle.zones = eng.build_foes(1, "normal", "", 0, [], foes)
		ui.slide_from.clear()
		var frame: Rect2 = ui._lesson_spots("battle_play")[1]
		var spots: Array = ui._slot_centers(ui.s.battle)
		for i in foes.size():
			assert(frame.encloses(Rect2(spots[i].x - 131, 64, 262, 249)))
	ui.start_new_run(true)
	for n in [1, 2, 3]:
		ui.s.landChoices = [eng.land_tpl("woods_ambush")]
		ui._enter_chosen_land(0)
		assert(ui._lesson_stage() == n)
	ui.s.tutorial = false
	assert(ui._lesson_stage() == 3)
	ui.toast_queue.clear()
	# A refusal is written down whichever way it is given, and can be taken back
	for way in ["toggle_tutorial_pref", "tutorial_dismiss", "toggle_run_tutorial"]:
		ui.tutorial_wanted = true
		ui.meta.done_tutorial = false
		ui.start_new_run(true)
		ui._trigger_action(way, null)
		assert(not ui.tutorial_wanted and ui.eng.load_json(ui.meta_path).done_tutorial)
	ui._trigger_action("toggle_tutorial_pref", null)
	assert(ui.tutorial_wanted and not ui.eng.load_json(ui.meta_path).done_tutorial)
	# Without lessons only the very first run opens with the calm pair, and no button is held back
	ui.tutorial_wanted = false
	ui.meta.runs = 0
	ui.start_new_run()
	assert(ui.s.firstRun and not ui.s.tutorial and ui._lesson_stage() == 3)
	ui.eng.start_battle(ui.s, "normal")
	assert(ui.s.metSets == ["+".join(Rules.FIRST_FIGHT)])
	ui.start_new_run()
	assert(not ui.s.firstRun)
	# The boss shows its lair first; the fight itself is unchanged by it
	ui.start_new_run(false)
	ui.s.step = ui.eng.MAP_STEPS
	ui.s.bosses = []
	ui.eng.roll_fate_choices(ui.s)
	ui._enter_chosen_land(0)
	assert(ui.boss_page == "boss_midnight_spinner" and ui.s.screen == "battle")
	ui._trigger_action("face_boss", null)
	ui._trigger_action("face_boss", null)
	assert(ui.boss_page == "" and int(ui.s.battle.turn) == 1)
	ui._trigger_action("set_vow", 3)
	assert(ui.chosen_vow == 3)
	var fallen: String = ui.s.classId
	ui.chosen_class_idx = 0
	ui._trigger_action("finish_to_pilgrim", null)
	assert(ui.menu_mode == "pilgrim" and ui.s.is_empty() and ui.DataScript.CLASSES[ui.chosen_class_idx].id == fallen)
	# News waits its turn; every oklad has its own sign
	ui.toast_timer = 0.0
	ui.toast_queue.clear()
	ui.queue_toast("a")
	ui.queue_toast("b")
	assert(ui.toast_text == "a" and ui.toast_queue == ["b"])
	ui.toast_queue.clear()
	var signs := {}
	for o in Data.OKLADS:
		signs[ui.OKLAD_CELLS[o.id]] = true
	assert(signs.size() == Data.OKLADS.size())
	# Every effect of every card is visible on its face: a chip, a cost plate or an icon at the foot
	for cid in Data.CARDS:
		for side in [false, true]:
			var plain := eng.make_card(cid)
			var seen: Array = (eng.card_face_chips({}, plain, side) + eng.card_drawbacks(plain, side)).map(func(c): return c.icon) + eng.card_more_icons({}, plain, side)
			for row in eng.effect_rows({}, plain, side):
				var icon := eng.inline_icon(row)
				assert(icon == "" or icon in seen)
				assert(ui.LoreScript.TERMS.has(row[3]), "Missing help for %s" % row[1])
	# A held card explains every term of its side once, and it all fits the narrowest phone, 16:9
	ui.touch = true
	var held := func(card: Dictionary, side: bool) -> void:
		var rows: Array = ui._held_rows(card, side)
		for id in eng.card_terms(card, [side]):
			assert(rows.filter(func(row): return row[2] == String(ui.LoreScript.TERMS[id].short) or (id == "seal" and row[2] == String(Data.SEALS.gold.desc))).size() == 1, "%s: %s" % [card.face.name, id])
		var laid: Dictionary = ui._lay_held(rows, 880.0, true)
		assert(laid.fits and (laid.pictured or card.stitched), "Too long when held: %s" % card.face.name)
	var mate := {}
	for cid in Data.CARDS:
		var one := eng.make_card(cid)
		for side in ([false] if one.isPhobia else [false, true]):
			held.call(one, side)
			if not mate.is_empty() and not one.isPhobia:
				held.call(eng.stitch_cards(mate, one), side)
		if not one.isPhobia:
			mate = one
	ui.touch = false
	assert(ui.sentence_blocks("Исцелить 10 ОЗ, снять 15 Морока").map(func(b): return b.icon) == ["", "heart", "", "mirror"])

	# Every foe has a page, every word on every card is explained, pages open by a click and lead back.
	var Lore = load("res://game/lore.gd")
	for id in Data.ENEMIES:
		assert(Lore.BESTIARY.has(id) and Lore.BESTIARY[id].size() == 2)
	for cid in Data.CARDS:
		for term in eng.card_terms(eng.make_card(cid)):
			assert(Lore.TERMS.has(term))
	var topics := {}
	for group in Lore.TERM_GROUPS:
		assert(not group.ids.is_empty() and group.ids.size() <= 7)
		for id in group.ids:
			assert(Lore.TERMS.has(id) and not topics.has(id))
			topics[id] = true
	assert(topics.size() == Lore.TERMS.size())
	_test_kits()
	await _test_first_sight()
	await _test_replay_ui()
	await _test_touch()
	await _test_english()
	var talk = load("res://game/main.tscn").instantiate()
	talk.run_path = "res://build/test-run.json"
	talk.meta_path = "res://build/test-meta.json"
	root.add_child(talk)
	talk.lang = "ru" # whatever the system speaks
	talk.snd.muted = true
	talk.s = eng.create_run("stitcher")
	talk.menu_mode = ""
	talk.eng.start_battle(talk.s, "normal")
	var foes: Array = talk.eng.living_slots(talk.s.battle)
	var before := JSON.stringify(talk.s)
	talk._trigger_action("click_enemy", foes[0])
	assert(talk.overlay == "foe" and talk.foe_slot == foes[0])
	talk._trigger_action("open_term", "madness")
	assert(talk.overlay == "term")
	talk._trigger_action("open_term", "blight")
	talk._close_overlay()
	assert(talk.overlay == "foe")
	talk._close_overlay()
	assert(talk.overlay == "")
	talk._open_inspect_for_hand(0)
	talk._trigger_action("open_term", "will")
	talk._close_overlay()
	assert(talk.overlay == "inspect")
	talk._close_overlay()
	assert(talk.overlay == "" and JSON.stringify(talk.s) == before) # reading costs nothing
	await _test_card_help(talk)
	assert(JSON.stringify(talk.s) == before)
	# The reasons on a foe's page add up to the blow it announces.
	for bid in ["lamp_moth", "ice_chorister", "mirror_bride", "birch_wolf"]:
		var foe: Dictionary = talk.s.battle.zones[foes[0]]
		foe.id = bid
		foe.hp = 1
		talk.s.madness = 60
		var it: Dictionary = eng.enemy_intent(talk.s, foes[0])
		var sum := int(it.base)
		for part in it.why:
			sum += int(String(part).get_slice(" ", 0).replace("−", "-"))
		assert(sum == int(it.dmg))
	assert(not talk._move_blocks(0, Data.ENEMIES.swamp_ikotka.moves[1], 12).any(func(p): return p.icon == "sword"))
	talk.queue_free()

	# Music: every screen has its own track, loops are whole bars where the hand flips, intros play once
	var heard := {}
	for scene in [["cover", ""], ["prologue", ""], ["", "fate"], ["", "battle"], ["", "shop"], ["", "victory"], ["", "defeat"]]:
		heard[ui.snd.track_for(scene[0], scene[1], false, false)] = true
	heard[ui.snd.track_for("", "battle", true, false)] = true
	heard[ui.snd.track_for("", "battle", true, true)] = true
	assert(heard.size() == ui.snd.MUSIC.size())
	for id in ui.snd.MUSIC:
		var st: AudioStreamOggVorbis = ui.snd.tracks[id]
		assert(st.loop and st.loop_offset < st.get_length() - 30.0)
	for id in ["battle_lik", "battle_iznanka"]:
		var bars: float = (ui.snd.tracks[id].get_length() - ui.snd.MUSIC[id]) / ui.snd.BAR
		assert(absf(bars - roundf(bars)) < 0.001)
		for pos in [0.0, 3.3, 77.9, 93.4]:
			var to: float = ui.snd.synced_position(pos, id)
			var off := fposmod(to - pos + 0.01, ui.snd.BAR)
			assert(to < ui.snd.tracks[id].get_length() and off < 0.02)
	ui.set_process(false)
	ui.snd.muted = false
	for id in ["battle_lik", "battle_iznanka", "battle_lik", "boss", "rest", "trail"]:
		ui.snd.set_music(id)
		await create_timer(0.3).timeout
		var now: AudioStreamPlayer = ui.snd.music_a if ui.snd.active_slot == 0 else ui.snd.music_b
		assert(now.playing and now.stream == ui.snd.tracks[id])
	ui.snd.muted = true
	print("PASS: %d card faces, forecast isolation, Morok, bosses, mastery, F, resume" % cases)
	ui.set_process(false)
	for player in ui.snd.get_children():
		if player is AudioStreamPlayer:
			player.stop()
	await create_timer(0.25).timeout
	ui.queue_free()
	await create_timer(0.35).timeout
	quit()

# The mobile sheet must keep every explanation and return to the same page.
func _test_card_help(ui) -> void:
	ui.set_process(false)
	ui.touch = true
	var safe := Rect2(48, 12, 1184, 688)
	ui._fit_play_area(safe)
	assert(ui.size.x >= 1279.99 and ui.size.y >= 719.99)
	assert(ui.position.is_equal_approx(safe.position) and (ui.size * ui.scale).is_equal_approx(safe.size))
	ui._fit_play_area(Rect2(0, 0, 1280, 720))
	var a: Dictionary = ui.eng.stitch_cards(ui.eng.make_card("candle_prayer", "blood", 1), ui.eng.make_card("six_winged_icon"))
	var b: Dictionary = ui.eng.stitch_cards(ui.eng.make_card("rot_bloom"), ui.eng.make_card("bone_needle_jab"))
	var card: Dictionary = ui.eng.stitch_cards(a, b)
	var notes: Array = ui._card_notes(card)
	assert(notes.size() > ui.NOTES_PER_PAGE)
	var needle: Dictionary = ui.eng.make_card("bone_needle_jab")
	var brief: Array = ui.eng.effect_rows(ui.s, needle, false, true)
	assert(brief.size() == 1 and brief[0][1] == "13 урона")
	assert(ui.eng.effect_rows(ui.s, needle, false)[1][3] == "chimera")
	for code in ["ru", "en"]:
		ui.lang = code
		var tip: Dictionary = ui._fit_tip(card, 470.0, 696.0)
		assert(tip.height <= 696.0 and tip.sections.size() == 3)
		for side in [false, true]:
			assert(tip.sections[int(side)].rules.size() == ui.eng.effect_rows(ui.s, card, side).size())
		assert(tip.sections[2].title == Data.SEALS[card.seal].name)
		ui.overlay = "deck"
		ui._trigger_action("inspect_card_obj", card)
		assert(ui.inspect_notes_page == 0)
		var seen := []
		while true:
			ui.queue_redraw()
			await process_frame
			await process_frame
			assert(ui.sheet_end > 0.0 and ui.sheet_end <= 655.0)
			var links: Array = ui.hitboxes.filter(func(h): return h.id == "open_term")
			assert(links.size() <= ui.NOTES_PER_PAGE)
			for link in links:
				assert(ui.page_r.encloses(link.rect))
				seen.append(link.payload)
			var next: Array = ui.hitboxes.filter(func(h): return h.id == "notes_page" and h.payload > ui.inspect_notes_page)
			if next.is_empty():
				break
			ui._trigger_action(next[0].id, next[0].payload)
		assert(seen == notes.map(func(n): return n[3]))
		var last: int = ui.inspect_notes_page
		ui._open_term(seen.back())
		for topic in ui.LoreScript.TERM_ORDER:
			ui._open_term(topic)
			ui.queue_redraw()
			await process_frame
			await process_frame
			assert(ui.sheet_end > 0.0 and ui.sheet_end <= 604.0, "%s: %s" % [code, topic])
			assert(ui.hitboxes.all(func(h): return ui.page_r.encloses(h.rect)))
		ui._close_overlay()
		assert(ui.overlay == "inspect" and ui.inspect_notes_page == last)
		ui._close_overlay()
		assert(ui.overlay == "deck")
		ui._close_overlay()
		ui._trigger_action("inspect_card_obj", needle)
		assert(ui.inspect_notes_page == 0)
		ui._close_overlay()
	ui.lang = "ru"
	ui.touch = false

# What makes one pilgrimage differ from another: masters, own cards, oklads that bend the rules, the way behind the icon
func _test_replay_content(eng) -> void:
	var arena := func(who: String, cards: Array, foes := ["oklad_worm", "oklad_worm"]) -> Dictionary:
		var r: Dictionary = eng.create_run(who)
		eng.start_battle(r, "normal", "", foes)
		r.battle.hand = cards.map(func(id): return eng.make_card(id))
		r.battle.drawPile = []
		r.battle.discardPile = []
		r.battle.will = 9
		r.madness = 10
		return r

	# Own cards: five for each pilgrim, offered to nobody else, and every one of them can be played on both sides
	for cls in Data.CLASSES:
		var mine: Array = Data.CARDS.keys().filter(func(k): return Data.CARDS[k].get("own", "") == cls.id)
		assert(mine.size() == 5)
		var pool: Array = eng.loot_cards(eng.create_run(cls.id))
		for k in Data.CARDS:
			if Data.CARDS[k].has("own"):
				assert(pool.has(k) == mine.has(k))
		for k in mine:
			for mad in [10, 60]:
				var r: Dictionary = arena.call(cls.id, [k, "board_strike", "linen_ward"])
				r.madness = mad
				assert(eng.play_card(r, 0, 0).ok)
	# Effects that only these cards have
	var r: Dictionary = arena.call("stitcher", ["rag_twin", "board_strike", "bone_needle_jab", "linen_ward"])
	var deck_was: int = r.deck.size()
	eng.play_card(r, 0, 0)
	assert(r.battle.hand.size() == 2 and r.battle.hand[0].stitched and r.deck.size() == deck_was)
	r = arena.call("candlebearer", ["last_ember"])
	r.battle.zones[0].burn = 10
	var hp: int = r.battle.zones[0].hp
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 26 and int(r.battle.zones[0].burn) == 5)
	r = arena.call("whisperer", ["rot_bloom"])
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].blight) == 7 and int(r.battle.zones[1].blight) == 3)
	r = arena.call("bellringer", ["bell_ram", "three_strikes"])
	r.battle.ward = 6
	hp = r.battle.zones[0].hp
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 16)
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 27)
	r = arena.call("iconographer", ["cinnabar_line", "board_strike", "board_strike"])
	r.battle.hand[1].seal = "wax"
	r.battle.hand[2].seal = "glass"
	hp = r.battle.zones[0].hp
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 16)

	# Oklads that bend the rules
	r = arena.call("bellringer", ["board_strike"])
	eng.add_oklad(r, "hollow_needle")
	r.battle.hand = [eng.stitch_cards(eng.make_card("iron_knell"), eng.make_card("board_strike"))]
	assert(eng.card_cost(r, r.battle.hand[0]) == 0)
	eng.play_card(r, 0, 0)
	assert(r.battle.exhaustPile.size() == 1 and r.battle.discardPile.is_empty())
	r = arena.call("bellringer", ["board_strike", "board_strike"])
	eng.add_oklad(r, "two_faced_case")
	var case_will := int(r.battle.will)
	assert(eng.card_cost(r, r.battle.hand[0]) == 2)
	hp = r.battle.zones[0].hp
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 18 and int(r.madness) == 24 and int(r.battle.will) == case_will - 2)
	assert(eng.card_cost(r, r.battle.hand[0]) == 1) # only the first card of a turn pays for both sides
	eng.play_card(r, 0, 0)
	assert(int(r.battle.zones[0].hp) == hp - 25)
	r = arena.call("bellringer", ["great_bell"])
	r.battle.will = 1
	assert(eng.blood_price(r, r.battle.hand[0]) == -1)
	eng.add_oklad(r, "blood_candle")
	hp = r.hp
	assert(eng.play_card(r, 0, 0).ok and int(r.hp) == hp - 8 and int(r.battle.will) == 0)
	r = arena.call("bellringer", ["linen_ward", "board_strike"])
	eng.add_oklad(r, "stopped_pendulum")
	eng.add_oklad(r, "iron_tongue")
	r.battle.drawPile = ["board_strike", "board_strike", "board_strike", "board_strike"].map(func(id): return eng.make_card(id))
	r.battle.ward = 90
	eng.end_turn(r)
	assert(r.battle.hand.size() == 5 and int(r.battle.ward) == 15)
	r = arena.call("bellringer", ["great_bell"])
	eng.add_oklad(r, "toothed_frame")
	r.battle.zones[0].hp = 5
	hp = r.battle.zones[1].hp
	eng.damage_foe(r, 0, 25)
	assert(r.battle.zones[0].is_empty() and int(r.battle.zones[1].hp) == hp - 20)
	r = arena.call("bellringer", [])
	eng.add_oklad(r, "rot_flame")
	r.battle.zones[0].burn = 6
	eng.end_turn(r)
	assert(int(r.battle.zones[0].burn) == 6)
	r = arena.call("bellringer", [])
	eng.add_oklad(r, "torn_purse")
	r.battle.zones = [{}, {}, {}]
	eng.check_battle_end(r)
	var before: int = r.deck.size()
	assert(int(r.reward.silver) == 11)
	eng.claim_reward(r, 1)
	assert(r.screen == "reward" and r.reward.cards.size() == 2)
	eng.claim_reward(r, 1)
	assert(r.screen == "fate" and r.deck.size() == before + 2)

	# The new masters keep their word
	r = eng.create_run("bellringer")
	eng.start_battle(r, "boss", "boss_wolf_shepherd")
	hp = r.battle.zones[0].hp
	eng.damage_foe(r, 0, 10)
	assert(int(r.battle.zones[0].hp) == hp - 7)
	r.battle.zones[1] = {}
	r.battle.zones[0].moveIdx = 1
	r.hp = 200
	eng.end_turn(r)
	assert(r.battle.zones[1].id == "birch_wolf" and int(r.battle.zones[1].moveIdx) == 0 and not r.battle.zones[1].has("fresh"))
	eng.start_battle(r, "boss", "boss_black_helmsman")
	var full: int = eng.enemy_intent(r, 0).dmg
	r.battle.hand = []
	assert(full - int(eng.enemy_intent(r, 0).dmg) == eng.HELM_MAX)
	eng.start_battle(r, "boss", "boss_white_mother")
	r.madness = 10
	var calm: int = eng.enemy_intent(r, 0).dmg
	r.madness = 60
	assert(int(eng.enemy_intent(r, 0).dmg) == calm + eng.IZ_ATK + eng.MOTHER_ATK)
	eng.start_battle(r, "boss", "boss_first_painter")
	r.madness = 10
	calm = eng.enemy_intent(r, 0).dmg
	r.battle.will = 9
	r.battle.hand = ["wax_drop", "wax_drop", "poppy_seed"].map(func(id): return eng.make_card(id))
	eng.play_card(r, 0, 0)
	assert(int(eng.enemy_intent(r, 0).dmg) == calm)
	eng.play_card(r, 0, 0)
	eng.play_card(r, 0, 0)
	assert(int(eng.enemy_intent(r, 0).dmg) == calm + 3)
	# Forecasts stay honest against every master
	for bid in Data.BOSS_LANDS:
		for n in 12:
			r = eng.create_run("bellringer")
			eng.start_battle(r, "boss", bid)
			r.battle.zones[0].moveIdx = n
			r.madness = 60 if n % 2 == 0 else 10
			var told: Dictionary = eng.forecast(r)
			eng.end_turn(r)
			assert(int(told.hp) == maxi(0, int(r.hp)))

	# Masters differ from the last pilgrimage; the plan survives a save
	r = eng.create_run("stitcher")
	var last: Array = r.bosses
	eng.plan_bosses(r, last)
	for i in 3:
		assert(r.bosses[i] != last[i] and Data.BOSSES[i + 1].has(r.bosses[i]))
	r = eng.create_run("stitcher")
	eng.start_battle(r, "elite")
	r = eng.revive_vectors(JSON.parse_string(JSON.stringify(r)))
	eng.end_turn(r)
	r.hp = 40
	r.battle.zones = [{}, {}, {}]
	assert(eng.check_battle_end(r) and r.screen == "reward")

	# Cards found later come tempered, an elite's more so, and other cards for silver keep it
	for act in [1, 2, 3, 4]:
		var smith: Dictionary = eng.create_run("bellringer")
		smith.act = act
		smith.silver = 500
		for id in ["board_strike", "linen_ward", "iron_knell"]:
			assert(int(eng.found_card(smith, id, eng.temper_of(smith)).permBonus) == eng.TEMPER[act])
		assert(eng.found_card(smith, "viper_knot", 3).seal == "" and eng.found_card(smith, "rot_bloom", 3).seal == "moss")
		eng._grant_reward(smith, {"kind": "elite"})
		var tempered := func(c) -> bool: return int(c.permBonus) == eng.TEMPER[act] + eng.ELITE_TEMPER or not ["dmg", "allDmg", "ward"].any(func(k): return c.face.fx.has(k))
		assert(smith.reward.cards.all(tempered) and eng.reroll_reward(smith) and smith.reward.cards.all(tempered))
	# A seam instead of an elite's card, and a paid one that gives the silver back if nothing is sewn
	eng.claim_reward(r, eng.SEAM_PICK)
	assert(r.screen == "stitch")
	eng.leave_to_fate(r)
	r.silver = 100
	eng.open_shop(r)
	assert(eng.buy_seam(r) and r.screen == "stitch" and int(r.silver) == 60)
	eng.leave_to_fate(r)
	assert(r.screen == "shop" and int(r.silver) == 100)
	assert(eng.buy_seam(r) and not eng.stitch_in_workshop(r, 0, 1).is_empty())
	assert(r.screen == "shop" and int(r.silver) == 60 and not eng.buy_seam(r))

	# Behind the icon: closed on the first pilgrimage, opened by a victory or by the lantern
	for way in ["", "deepOpen", "lantern"]:
		r = eng.create_run("stitcher")
		r.act = 3
		if way != "":
			r[way] = true
		eng.start_battle(r, "boss", "boss_white_mother")
		r.battle.zones = [{}, {}, {}]
		eng.check_battle_end(r)
		assert(r.screen == ("victory" if way == "" else "crossroad"))
	eng.go_deeper(r)
	assert(r.screen == "reward" and r.winCounted)
	eng.claim_reward(r, 0, true, true)
	assert(int(r.act) == 4 and r.screen == "chapter" and r.landChoices.size() == 2)
	eng.start_battle(r, "boss", eng.boss_of(r, 4))
	assert(r.battle.zones[0].id == "boss_first_painter")
	r.battle.zones = [{}, {}, {}]
	eng.check_battle_end(r)
	assert(r.screen == "victory")

# A finger: a tap acts on release, a hold only shows, a drag plays, "back" never loses the run
func _test_touch() -> void:
	var ui = load("res://game/main.tscn").instantiate()
	ui.run_path = "res://build/test-touch-run.json"
	ui.meta_path = "res://build/test-touch-meta.json"
	root.add_child(ui)
	ui.lang = "ru" # whatever the system speaks
	ui.touch = true
	ui.snd.muted = true
	ui.tutorial_wanted = false
	ui.start_new_run()
	ui._trigger_action("pick_intro_choice", 0)
	ui.eng.start_battle(ui.s, "normal", "", ["poludnitsa", "birch_wolf"])
	ui.s.battle.hand = ["linen_ward", "board_strike", "linen_ward"].map(func(id): return ui.eng.make_card(id))
	ui.queue_redraw()
	await create_timer(1.2).timeout
	var press := func(at: Vector2, down: bool) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		ui._gui_input(e)
	var slide := func(at: Vector2) -> void:
		var e := InputEventMouseMotion.new()
		e.position = at
		ui._gui_input(e)
	var spot: Vector2 = ui.hand_hitboxes[0].rect.get_center()
	press.call(spot, true)
	assert(ui.s.battle.hand.size() == 3)
	assert(not ui._holding_card())
	ui.finger_time -= 1.0 # held
	ui.queue_redraw()
	await process_frame
	await process_frame
	assert(ui._holding_card() and ui.held_felt) # the card is up, and only looked at
	press.call(spot, false)
	assert(ui.s.battle.hand.size() == 3 and int(ui.s.battle.ward) == 0)
	# A tap only chooses a card of defence, a second one puts it back, and the button plays it
	for chosen in [0, -1, 0]:
		press.call(spot, true)
		press.call(spot, false)
		assert(ui.selected_card_idx == chosen and not ui.dragging_card)
		assert(ui.s.battle.hand.size() == 3 and int(ui.s.battle.ward) == 0)
		ui.queue_redraw()
		await process_frame
		await process_frame
		assert(ui.hitboxes.any(func(h): return h.id == "play_chosen") == (chosen == 0))
	ui._trigger_action("click_enemy", 1) # a foe is only looked at, the card is not spent
	assert(ui.overlay == "foe" and ui.s.battle.hand.size() == 3)
	ui._close_overlay()
	ui.selected_card_idx = 0
	ui.queue_redraw()
	await process_frame
	await process_frame
	var play: Vector2 = ui.hitboxes.filter(func(h): return h.id == "play_chosen")[0].rect.get_center()
	press.call(play, true)
	press.call(play, false)
	assert(ui.s.battle.hand.size() == 2 and int(ui.s.battle.ward) > 0 and ui.selected_card_idx == -1)
	# Carried above the hand, it is played too, by a finger and by a mouse
	for finger in [true, false]:
		var kept: Dictionary = ui.s.battle.duplicate(true)
		ui.touch = finger
		ui.queue_redraw()
		await create_timer(1.2).timeout
		var last: Vector2 = ui.hand_hitboxes.filter(func(h): return h.idx == 1)[0].rect.get_center()
		press.call(last, true)
		slide.call(Vector2(last.x, 380.0))
		press.call(Vector2(last.x, 380.0), false)
		assert(ui.s.battle.hand.size() == 1 and int(ui.s.battle.ward) > int(kept.ward))
		ui.s.battle = kept
	ui.touch = true
	ui.queue_redraw()
	await create_timer(1.2).timeout
	# The slit between two cards is not dead, while the table above the hand stays free
	var c0: Rect2 = ui.hand_hitboxes[0].rect
	var c1: Rect2 = ui.hand_hitboxes[1].rect
	assert(c1.position.x > c0.end.x + 2.0)
	assert(ui._hand_at(ui._finger_spot(Vector2(c0.end.x + 1.0, c0.get_center().y))) == ui.hand_hitboxes[0].idx)
	assert(ui._hand_at(ui._finger_spot(Vector2(c1.position.x - 1.0, c1.get_center().y))) == ui.hand_hitboxes[1].idx)
	assert(ui._hand_at(ui._finger_spot(Vector2(c0.get_center().x, c0.position.y - 6.0))) == -1)
	var foe: Vector2 = ui.enemy_rects[1].get_center()
	var hp := int(ui.s.battle.zones[1].hp)
	press.call(ui.hand_hitboxes[0].rect.get_center(), true)
	ui.finger_time -= 1.0
	slide.call(foe)
	assert(ui.dragging_card and not ui._holding_card()) # a held card can still be carried to a foe
	assert(ui._foretold() is Array)
	press.call(foe, false)
	assert(ui.s.battle.hand.size() == 1 and int(ui.s.battle.zones[1].hp) < hp and not ui.dragging_card)
	# Outside a fight a held card opens its page and is not picked
	ui.s.screen = "stitch"
	ui.stitch_a = -1
	ui.queue_redraw()
	await process_frame
	await process_frame
	var pick: Vector2 = ui.hitboxes.filter(func(h): return h.id == "pick_stitch_card")[0].rect.get_center()
	press.call(pick, true)
	ui.finger_time -= 1.0
	ui.queue_redraw()
	await process_frame
	await process_frame
	press.call(pick, false)
	assert(ui.overlay == "inspect" and not ui.inspect_card.is_empty() and ui.stitch_a == -1)
	ui._close_overlay()
	assert(ui.overlay == "")
	ui.s.screen = "battle"
	# On a phone the vows go one step at a time and stop at both ends
	ui.menu_mode = "pilgrim"
	ui.meta.runs = 3
	ui.chosen_vow = 4
	for step in [[1, 5], [1, 5], [0, 4]]:
		ui.queue_redraw()
		await process_frame
		await process_frame
		var pair: Array = ui.hitboxes.filter(func(h): return h.id == "set_vow")
		assert(pair.size() == 2 and pair[0].rect.size.x >= 80.0)
		var at: Vector2 = pair[step[0]].rect.get_center()
		press.call(at, true)
		press.call(at, false)
		assert(ui.chosen_vow == step[1])
	ui.menu_mode = ""
	ui.queue_redraw()
	await process_frame
	await process_frame
	# A near miss reaches the button, but never the costly ones; the slip is measured from the real touch
	var plain := func(id: String) -> Rect2:
		return ui.hitboxes.filter(func(h): return h.id == id)[0].rect
	var seal: Rect2 = plain.call("end_turn")
	var snuff: Rect2 = plain.call("snuff_candle")
	assert(not ui.hitboxes.any(func(h): return h.id == "kindle_blood")) # one button, one deed
	assert(plain.call("toggle_flip").position.y - snuff.end.y >= 20.0)
	assert(ui._button_at(ui._finger_spot(snuff.end + Vector2(8, -20))) == "snuff_candle")
	ui.s.madness = 60
	ui.queue_redraw()
	await process_frame
	await process_frame
	var blood: Rect2 = plain.call("kindle_blood")
	assert(blood == snuff and not ui.hitboxes.any(func(h): return h.id == "snuff_candle"))
	assert(ui._button_at(ui._finger_spot(blood.end + Vector2(8, -20))) == "")
	ui.s.madness = 10
	# The seal asks once while there is Will and a card for it
	assert(int(ui.s.battle.will) > 0)
	var turn := int(ui.s.battle.turn)
	for tap in 2:
		assert(int(ui.s.battle.turn) == turn and ui.replay.is_empty())
		press.call(seal.get_center(), true)
		press.call(seal.get_center(), false)
	assert(not ui.replay.is_empty() or int(ui.s.battle.turn) > turn)
	if not ui.replay.is_empty():
		ui._finish_replay()
	ui.overlay = "rulebook"
	ui._go_back()
	assert(ui.overlay == "" and ui.menu_mode == "")
	ui._go_back()
	assert(ui.menu_mode == "cover" and ui.has_saved_run())
	# Narrow clasp buttons keep clear of both 22px brass rivets on a phone in Russian and English
	for code in ["ru", "en"]:
		ui.lang = code
		for btn in [[176.0, "Коллекция", 17, 28.0], [166.0, "← К обложке", 16, 0.0], [214.0, "Обучение: Выкл", 16, 28.0], [132.0, "В меню", 16, 0.0]]:
			ui.grow = 1.0
			var word: String = ui.say(btn[1])
			var px: int = ui._fit_clasp(Rect2(0, 0, btn[0], 56.0), word, btn[2], btn[3], 22.0)
			assert(ui.wide(ui.font_title, word, px).x + float(btn[3]) <= float(btn[0]) - 54.0)
		ui.grow = 1.0
	ui.lang = "ru"
	for pair in ui.TOUCH_WORDS:
		assert(not String(pair[0]) in ui.say("— " + pair[0]))
	ui.queue_free()

# The same novelties through the buttons the player presses
func _test_replay_ui() -> void:
	var ui = load("res://game/main.tscn").instantiate()
	ui.run_path = "res://build/test-replay-run.json"
	ui.meta_path = "res://build/test-replay-meta.json"
	root.add_child(ui)
	ui.lang = "ru" # whatever the system speaks
	ui.snd.muted = true
	ui.tutorial_wanted = false
	ui.meta.runs = 0
	ui.meta.wins = 0
	ui.start_new_run()
	assert(not ui.s.deepOpen and ui.eng.boss_of(ui.s, 1) == "boss_midnight_spinner")
	ui.meta.wins = 1
	var before := []
	for n in 6: # masters change from one pilgrimage to the next
		ui.start_new_run()
		assert(ui.s.deepOpen)
		if not before.is_empty():
			assert(before[0] != ui.s.bosses[0])
		before = [ui.s.bosses[0]]
	ui._trigger_action("pick_intro_choice", 0)

	ui.eng.start_battle(ui.s, "elite")
	ui.s.battle.zones = [{}, {}, {}]
	ui.eng.check_battle_end(ui.s)
	ui._trigger_action("claim_reward_card", ui.eng.SEAM_PICK)
	assert(ui.s.screen == "stitch")
	ui._trigger_action("stitch_skip_heal", null)
	assert(ui.s.screen == "fate")

	ui.s.silver = 50
	ui.eng.open_shop(ui.s)
	ui.s.hp = 20
	ui._trigger_action("buy_seam", null)
	assert(ui.s.screen == "stitch" and int(ui.s.silver) == 10)
	ui._trigger_action("stitch_skip_heal", null) # no free healing at the counter
	assert(ui.s.screen == "shop" and int(ui.s.silver) == 50 and int(ui.s.hp) == 20)

	# A new Chimera waits for a touch: the first one hurries the needle, the second puts the card away.
	ui.s.screen = "stitch"
	ui.stitch_a = 0
	ui.stitch_b = 1
	ui._trigger_action("confirm_stitch", null)
	assert(not ui.sew_card.is_empty())
	ui._go_back()
	assert(not ui.sew_card.is_empty())
	ui._go_back()
	assert(ui.sew_card.is_empty() and ui.menu_mode == "")

	# A living pilgrimage is never erased without a question.
	ui.save_state()
	var living := String(ui.s.classId)
	ui.chosen_class_idx = 4
	for ask in ["start_run", "start_tutorial_run"]:
		ui._trigger_action(ask, null)
		assert(ui.overlay == "abandon" and ui.eng.load_json(ui.run_path).classId == living)
		ui._trigger_action("close_overlay", null)
		assert(ui.overlay == "" and ui.s.classId == living)
	ui._trigger_action("start_run", null)
	ui._trigger_action("abandon_run", false)
	assert(ui.overlay == "" and ui.s.classId == "whisperer")

	for way in ["dawn", "deep"]:
		ui.start_new_run()
		ui.s.act = 3
		ui.eng.start_battle(ui.s, "boss", ui.eng.boss_of(ui.s, 3))
		ui.s.battle.zones = [{}, {}, {}]
		ui.eng.check_battle_end(ui.s)
		ui.save_state()
		ui.resume_saved_run()
		assert(ui.s.screen == "crossroad")
		for _i in 3: # every screen on the way is drawn once without errors
			await process_frame
		var wins := int(ui.meta.wins)
		ui.story_reveal = 1.0
		ui._trigger_action("crossroad", way)
		assert(int(ui.meta.wins) == wins + 1)
		if way == "dawn":
			assert(ui.s.screen == "victory" and not ui.has_saved_run())
			continue
		ui._trigger_action("claim_reward_card", 0)
		assert(ui.s.screen == "chapter" and int(ui.s.act) == 4)
		await process_frame
		ui.story_reveal = 1.0
		ui._trigger_action("leave_chapter", null)
		await process_frame
		ui.eng.start_battle(ui.s, "boss", "boss_first_painter")
		ui.s.battle.zones = [{}, {}, {}]
		ui.eng.check_battle_end(ui.s)
		ui._record_end_meta()
		assert(int(ui.meta.wins) == wins + 1 and int(ui.meta.trueWins) == 1) # one pilgrimage, one victory
		await process_frame
	for f in [ui.run_path, ui.meta_path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	ui.queue_free()

# A run saved by 0.4 carries the old Light on its cards, foes and in the fight itself
func _test_old_save() -> void:
	var old := eng.create_run("stitcher")
	eng.start_battle(old, "normal", "", ["swamp_ikotka", "poludnitsa"])
	old.merge({"baseLight": 3, "omen": "thaw", "pathBelt": [], "pendingCombo": "", "stitchBonusSeal": ""})
	old.battle.merge({"candle": 2, "peekUsed": false, "bellWager": true, "snuffUntil": 0})
	var card := eng.make_card("candle_prayer")
	card.face.fx = {"light": 1, "ward": 5, "draw": 1, "madness": -8}
	var hit := eng.make_card("two_finger_sign")
	hit.face.fx = {"dmg": 13, "ward": 7, "lightBonus": 6}
	old.battle.hand = [card, hit]
	old.battle.zones[0].moves = [{"type": "atk_dark", "val": 5, "light": -1, "label": "Сырой плевок"}]
	old = eng.revive_vectors(JSON.parse_string(JSON.stringify(old)))
	for again in 2: # safe to repeat
		eng.modernize(old)
		assert(not old.has("baseLight") and not old.has("omen") and not old.battle.has("candle"))
		assert(int(old.battle.hand[0].face.fx.madness) == int(Data.CARDS.candle_prayer.face.fx.madness) and not old.battle.hand[0].face.fx.has("light"))
		assert(int(old.battle.hand[1].face.fx.dmg) == int(Data.CARDS.two_finger_sign.face.fx.dmg))
		assert(int(old.battle.zones[0].moves[0].mad) == 5)
	assert(eng.play_card(old, 0, 0).ok)
	eng.end_turn(old)

# Second kits, the pull of the Reverse and the price of a black fit
func _test_kits() -> void:
	var eng := Rules.new()
	for cls in Data.CLASSES:
		var other: Dictionary = Rules.kit_class(cls.id, 1)
		assert(other.relic_name != cls.relic_name and other.passive != "" and other.tool != cls.tool)
		assert(other.deck.size() + (1 if other.stitch.size() == 2 else 0) == 10)
		assert(Rules.kit_class(cls.id).relic_name == cls.relic_name) # the class itself is untouched
		var r := eng.create_run(cls.id, 0, {}, false, false, 1)
		assert(r.kit == 1 and r.deck.size() == 10)
		eng.start_battle(r, "normal", "", ["poludnitsa", "poludnitsa"])
		var foe: Dictionary = r.battle.zones[0]
		var hp := int(foe.hp)
		r.battle.ward = 0
		r.madness = 40
		foe.blight = 4
		foe.ward = 0
		var will := int(r.battle.will)
		var left: Array = r.battle.hand.slice(0, 2).map(func(c): return c.uid)
		var sins := eng.count_phobias(r)
		assert(eng.use_relic(r) and not eng.use_relic(r))
		match String(cls.id):
			"iconographer": assert(int(r.madness) >= 50 and int(r.battle.ward) >= 8 and int(r.battle.will) == will + 1)
			"stitcher": assert(int(r.battle.will) == will and r.battle.hand.any(func(c): return c.stitched) and left.size() == 2)
			"candlebearer": assert(int(r.madness) == 60 and int(foe.hp) == hp - Rules.SNUFFER_DMG)
			"sineater": assert(int(foe.hp) == hp - 5 - 3 * sins and sins > 0 and int(r.madness) == 20)
			"whisperer": assert(int(foe.hp) == hp - 4 and int(foe.blight) == 4)
			"bellringer": assert(int(r.battle.ward) == 10 and int(foe.hp) == hp - 5)
	# A killing leech still ends the battle.
	var last := eng.create_run("whisperer", 0, {}, false, false, 1)
	eng.start_battle(last, "normal", "", ["poludnitsa"])
	last.battle.zones = [last.battle.zones[0], {}, {}]
	last.battle.zones[0].blight = 99
	assert(eng.use_relic(last) and last.screen == "reward")
	# The Reverse pulls, the Face does not, and the forecast knows about the fit.
	for start in [20, 45, 55, 95]:
		var p := eng.create_run("stitcher")
		eng.start_battle(p, "normal", "", ["birch_wolf"])
		p.battle.hand = []
		p.battle.drawPile = []
		p.battle.discardPile = []
		p.battle.ward = 99
		p.battle.zones[0].reacted = true # a lone wolf would answer with another move
		p.battle.zones[0].moveIdx = 1 if start == 45 else 0 # the howl of 10 Morok carries 45 over the edge
		p.madness = start
		var seen: Dictionary = eng.forecast(p)
		var hp0 := int(p.hp)
		eng.end_turn(p)
		if start == 95:
			assert(int(p.madness) == Rules.FIT_LEFT)
		else:
			assert(int(p.madness) == {20: 20, 45: 55, 55: 55 + Rules.IZ_PULL}[start])
		assert(int(p.hp) == hp0 - (Rules.FIT_HURT if start == 95 else 0) and int(seen.hp) == int(p.hp))

func _test_first_sight() -> void:
	var ui = load("res://game/main.tscn").instantiate()
	ui.run_path = "res://build/test-tips-run.json"
	ui.meta_path = "res://build/test-tips-meta.json"
	root.add_child(ui)
	ui.lang = "ru" # whatever the system speaks
	ui.snd.muted = true
	ui.tutorial_wanted = false
	ui.meta.runs = 3
	ui.meta.erase("tips")
	ui.meta.mastery = {}
	ui.chosen_class_idx = 1
	ui._trigger_action("set_kit", 1) # still closed
	ui.start_new_run()
	assert(int(ui.s.kit) == 0)
	preload("res://game/mastery.gd").record(ui.meta, "stitcher").points = 3
	ui._trigger_action("set_kit", 1)
	ui.start_new_run()
	assert(int(ui.s.kit) == 1)
	ui.save_state()
	ui.resume_saved_run()
	assert(int(ui.s.kit) == 1)
	ui.s.screen = "fate"
	ui.sight_at = ""
	ui._first_sight()
	assert(ui.overlay == "") # the trail needs no page of its own
	ui.s.silver = 100
	ui.eng.open_shop(ui.s)
	ui.s.shop.okladOffer = {"oklad": Data.OKLADS.filter(func(o): return o.id == "torn_purse")[0], "price": 60, "sold": false}
	ui._first_sight()
	assert(ui.overlay == "term" and ui.term_id == "law")
	ui._close_overlay()
	ui._first_sight() # one page per screen
	assert(ui.overlay == "")
	ui.s.step += 1
	ui._first_sight()
	assert(ui.overlay == "term" and ui.term_id == "seam")
	ui._close_overlay()
	for id in ui.LAW_OKLADS:
		assert(Data.OKLADS.any(func(o): return o.id == id))
	for f in [ui.run_path, ui.meta_path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	ui.queue_free()

# Every Russian line has its English pair, and the language and the links work from the settings
func _test_english() -> void:
	var tongue = load("res://game/tongue.gd").new()
	var cyr := RegEx.create_from_string("[А-Яа-яЁё]")
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var parsing := ["Чёрная Икона"] # Russian window title
	var lacking := []
	for file in ["engine", "discoveries", "mastery", "main", "data", "lore", "story"]:
		for line in FileAccess.get_file_as_string("res://game/%s.gd" % file).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for hit in quoted.search_all(line.get_slice(" # ", 0)):
				var text: String = hit.get_string(1).c_unescape()
				if cyr.search(text) != null and not tongue.words.has(text) and not text in parsing:
					lacking.append(text)
	assert(lacking.is_empty(), "No English for: %s" % [lacking])
	var eng = load("res://game/engine.gd").new()
	var run: Dictionary = eng.create_run("stitcher")
	var prev := {}
	for id in Data.CARDS:
		var card: Dictionary = eng.make_card(id)
		for one in ([card] if prev.is_empty() or card.isPhobia or prev.isPhobia else [card, eng.stitch_cards(prev, card)]):
			for side in ([false] if one.isPhobia else [false, true]):
				tongue.of(String((one.reverse if side else one.face).name))
				for row in eng.effect_rows(run, one, side):
					tongue.of(row[1])
					tongue.of(" — " + String(row[2]))
			tongue.of(String(one.lore))
		prev = card
	assert(tongue.missed.is_empty(), "Left in Russian: %s" % [tongue.missed])
	assert(tongue.of("%d яда всем  ·  +1 карта" % 4) == "4 poison to all  ·  +1 card")
	assert(tongue.of("%d яда всем  ·  +%d карты" % [4, 2]) == "4 poison to all  ·  +2 cards")

	var ui = load("res://game/main.tscn").instantiate()
	ui.run_path = "res://build/test-lang-run.json"
	ui.meta_path = "res://build/test-lang-meta.json"
	root.add_child(ui)
	ui.snd.muted = true
	ui.menu_mode = "cover"
	ui._trigger_action("open_settings", null)
	for code in ["en", "ru", "en"]:
		ui.queue_redraw()
		await process_frame
		await process_frame
		var link: Array = ui.hitboxes.filter(func(h): return h.id == "open_link")
		assert(link.size() == 5 and link.all(func(h): return String(h.payload).begins_with("https://")))
		var pick: Array = ui.hitboxes.filter(func(h): return h.id == "set_lang" and h.payload == code)
		ui._trigger_action(pick[0].id, pick[0].payload)
		assert(ui.lang == code and ui.eng.load_json(ui.meta_path).settings.lang == code)
		assert(ui.tell("Настройки") == ("Settings" if code == "en" else "Настройки"))
	ui.touch = true
	ui.said.clear()
	for pair in ui.TOUCH_WORDS_EN: # each replacement still meets its line
		var met := false
		for key in tongue.words:
			met = met or String(pair[0]) in String(tongue.words[key])
		assert(met or String(pair[0]).to_lower() == "click", "No line says: %s" % pair[0])
	for key in tongue.words:
		var line: String = ui.tell(key)
		for bad in ["right-click", "Right-click", "Hover", "hover", "Press F", "Space", " Esc"]:
			assert(not bad in line, "A phone would say: %s" % line)
	for f in [ui.run_path, ui.meta_path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	ui.queue_free()
