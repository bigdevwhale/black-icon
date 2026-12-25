extends SceneTree

const DataScript = preload("res://game/data.gd")
const EngineScript = preload("res://game/engine.gd")

func _init() -> void:
	var eng := EngineScript.new()
	eng.rng.seed = 481 # repeatable campaigns: a failure means the rules changed, not bad luck

	# 1. Verify Stitching & Knot Synergy
	var c1 := eng.make_card("red_thread_lash")
	var c2 := eng.make_card("candle_prayer")
	var ch := eng.stitch_cards(c1, c2, "gold")
	assert(bool(ch.stitched) == true)
	assert(String(ch.knot.id) == "crimson_wax")
	assert(String(ch.seal) == "gold")

	assert(int(ch.cost) == 2)
	assert(int(eng.stitch_cards(eng.make_card("witch_root"), c1).cost) == 1)
	assert(int(eng.stitch_cards(ch, eng.make_card("iron_knell")).cost) == 3)

	# 1b. Player-chosen purge & forge, save round-trip keeps vectors
	var rp := eng.create_run("sineater", 0)
	rp.hp = 10
	var gone := String(rp.deck[9].uid)
	assert(eng.purge_card(rp, 9) and int(rp.hp) == 16 and rp.deck.size() == 9)
	assert(rp.deck.all(func(c): return String(c.uid) != gone))
	eng.forge_cards(rp, [3, 7])
	assert(int(rp.deck[3].permBonus) == 3 and int(rp.deck[7].permBonus) == 3 and int(rp.deck[0].permBonus) == 0)
	rp.deck.resize(5)
	assert(not eng.purge_card(rp, 0))
	eng.start_battle(rp, "normal")
	var back: Dictionary = eng.revive_vectors(JSON.parse_string(JSON.stringify(rp)))
	assert(typeof(back.battle.zones[0].cell) == TYPE_VECTOR2I)
	assert(typeof(back.landChoices[0].art_foe) == TYPE_VECTOR2I)

	# 1c. Every event choice resolves; every elite set names real foes; drawbacks are reported
	for ev in DataScript.EVENTS:
		for ci in ev.choices.size():
			var re := eng.create_run("sineater", 0)
			re.silver = 100
			re.currentEvent = ev.duplicate(true)
			re.screen = "event"
			assert(eng.can_choose(re, ev.choices[ci]))
			eng.resolve_event(re, ci)
			assert(re.currentEvent.is_empty() and String(re.screen) in ["fate", "stitch"])
			for key in ev.choices[ci].fx:
				assert(key in ["chance", "win", "lose", "heal", "hp", "max_hp", "silver", "madness", "base_light", "seal", "phobia", "purge_phobia", "oklad", "echo", "add_card", "bonus", "go_stitch", "lantern", "temper_all"])
	for act in DataScript.ELITE_SETS:
		for foes in DataScript.ELITE_SETS[act]:
			for fid in foes:
				assert(DataScript.ENEMIES.has(fid))
	assert(eng.card_drawbacks(eng.make_card("board_strike"), true)[0].text == "+6")
	assert(eng.card_drawbacks(eng.make_card("board_strike"), false).is_empty())

	# 2. Verify Candle Zones, Shrouded Intents, Peek & Iznanka Flip
	var run := eng.create_run("stitcher", 0)
	eng.start_battle(run, "normal")
	run.battle.candle = 2
	assert(eng.get_zone_lighting(2, 0) == "lit")
	assert(eng.get_zone_lighting(2, 1) == "dusk")
	assert(eng.get_zone_lighting(2, 2) == "dark")
	run.battle.zones[2] = run.battle.zones[0].duplicate(true)
	assert(bool(eng.enemy_intent(run, 2).shrouded) == true)
	assert(eng.peek_enemy(run, 2) == true)
	assert(bool(eng.enemy_intent(run, 2).shrouded) == false)

	run.madness = 40
	assert(eng.is_iznanka(run) == false)
	eng.snuff_candle(run)
	assert(eng.is_iznanka(run) == true)

	# 3. Simulate 90 full campaigns across all 6 classes
	var total_wins := 0
	var falls := {}
	var total_stitches := 0
	for cls in DataScript.CLASSES:
		var wins := 0
		for _i in 15:
			var r := _simulate_one(eng, String(cls.id))
			if r.screen == "victory":
				wins += 1
			else:
				falls[r.fallAt] = int(falls.get(r.fallAt, 0)) + 1
			total_stitches += int(r.stats.cardsStitched)
		total_wins += wins
		print("  %-14s | Побед: %2d/15" % [cls.name, wins])
	print("Гибель бота: ", falls)
	print("Итого побед бота: %d/90 | Сшито Химер: %d" % [total_wins, total_stitches])
	# This pilgrim takes the first card offered and plays whatever fits: 3-9 wins of 90 over seeds since act 1 got rougher (8-15 before)
	assert(total_wins >= 2)
	print("GODOT HEADLESS RULES & CAMPAIGN SIMULATION PASSED!")
	quit(0)

func _simulate_one(eng, class_id: String) -> Dictionary:
	var r: Dictionary = eng.create_run(class_id, 0)
	var guard := 0
	while not (String(r.screen) in ["victory", "defeat"]) and guard < 300:
		guard += 1
		match String(r.screen):
			"fate":
				var pick := 0
				for i in r.landChoices.size():
					if int(r.hp) < int(r.maxHp) * 0.45 and r.landChoices[i].kind in ["rest", "stitch"]:
						pick = i
				eng.choose_land(r, pick)
			"battle":
				r.fallAt = "%d-%s" % [int(r.act), r.battle.kind if r.battle.kind != "boss" else String(r.battle.zones.filter(func(z): return not z.is_empty())[0].id)]
				if not bool(r.battle.relicUsed):
					eng.use_relic(r)
				var loops := 0
				while String(r.screen) == "battle" and not r.battle.is_empty() and loops < 20:
					loops += 1
					var idx := -1
					for hi in r.battle.hand.size():
						var hc: Dictionary = r.battle.hand[hi]
						if not bool(hc.webbed) and not bool(hc.isPhobia) and eng.card_cost(r, hc) <= int(r.battle.will):
							idx = hi
							break
					if idx < 0:
						break
					var alive: Array = eng.living_slots(r.battle)
					var tgt: int = alive[0] if alive.size() > 0 else 0
					var res: Dictionary = eng.play_card(r, idx, tgt)
					if not bool(res.ok):
						break
				if String(r.screen) == "battle" and not r.battle.is_empty():
					if eng.is_iznanka(r) and int(r.madness) + eng.IZ_PULL >= 100 and int(r.hp) > 12:
						eng.kindle_blood(r) # even a simple pilgrim backs off from a black fit
					eng.end_turn(r)
			"reward":
				eng.claim_reward(r, 0, true)
			"crossroad":
				r.screen = "victory"
			"stitch":
				var valid: Array[int] = []
				for di in r.deck.size():
					if not r.deck[di].isPhobia and int(r.deck[di].get("stitchCount", 0)) < 2:
						valid.append(di)
				if valid.size() >= 2:
					eng.stitch_in_workshop(r, valid[0], valid[1])
				else:
					eng.leave_to_fate(r)
			"seal":
				eng.apply_seal_workshop(r, 0, "gold")
			"shop":
				eng.leave_to_fate(r)
			"rest":
				r.hp = mini(int(r.maxHp), int(r.hp) + 18)
				eng.leave_to_fate(r)
			"event":
				var opts: Array = range(r.currentEvent.choices.size()).filter(func(i): return eng.can_choose(r, r.currentEvent.choices[i]))
				eng.resolve_event(r, opts[eng.rng.randi_range(0, opts.size() - 1)])
			_:
				eng.leave_to_fate(r)
	return r
