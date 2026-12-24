extends SceneTree

# Captures 6 live 1280x720 rendered frames directly from Godot 4.5.1 into build/

func _init() -> void:
	call_deferred("_run")

func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame

func _snap(name: String) -> void:
	await _wait_frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("res://build/" + name)
	print("Saved screenshot: build/" + name)

func _run() -> void:
	var scene: PackedScene = load("res://game/main.tscn")
	var ui = scene.instantiate()
	ui.run_path = "res://build/shot-run.json"
	ui.meta_path = "res://build/shot-meta.json"
	root.add_child(ui)
	ui.snd.muted = true

	# 1. Cover Screen
	await _snap("01-cover.png")

	# 2. Pilgrim Shrine Screen
	ui.menu_mode = "pilgrim"
	ui.chosen_class_idx = 1 # Красная Швея
	ui.queue_redraw()
	await _snap("02-pilgrim.png")

	# 3. Northern Trail Map
	ui.tutorial_wanted = false
	ui.start_new_run()
	ui._trigger_action("pick_intro_choice", 0)
	ui.toast_timer = 0
	ui.queue_redraw()
	await _snap("03-trail.png")

	# 4. Skete Chapel Battle Stage (Fanned Hand + Threaded Foes + Candle/Mirror)
	ui._enter_chosen_land(0)
	# Ensure deal animation finishes so fanned hand is cleanly posed
	ui.clock += 1.2
	ui.motion.step(1.2, ui.clock, "")
	ui.eng.use_relic(ui.s) # Thread all foes with crimson thread!
	# Hover the Chimera card if in hand, else middle card
	var hover_i := mini(2, ui.s.battle.hand.size() - 1)
	for i in ui.s.battle.hand.size():
		if bool(ui.s.battle.hand[i].get("stitched", false)):
			hover_i = i
			break
	if hover_i >= 0:
		var uid := String(ui.s.battle.hand[hover_i].uid)
		ui.motion.lift[uid] = 1.0
		ui.selected_card_idx = hover_i
	ui.queue_redraw()
	await _snap("04-battle.png")

	# 5. Close-Up Dual Card Folio (Лик vs Изнанка)
	ui.selected_card_idx = -1
	ui._open_inspect_for_hand( maxi(0, hover_i) )
	ui.queue_redraw()
	await _snap("05-inspect.png")

	# 6. Red Stitchery Altar (Two cards sewn into a Chimera)
	ui.overlay = ""
	ui.s.screen = "stitch"
	ui.stitch_a = 0
	ui.stitch_b = 5 if ui.s.deck.size() > 5 else 1
	ui.queue_redraw()
	await _snap("06-stitch.png")

	print("ALL GODOT SCREENSHOTS CAPTURED!")
	quit(0)
