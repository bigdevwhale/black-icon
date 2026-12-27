extends "res://game/folio.gd"

const Mastery = preload("res://game/mastery.gd")
const Discoveries = preload("res://game/discoveries.gd")
const DataScript = preload("res://game/data.gd")
const EngineScript = preload("res://game/engine.gd")
const MotionScript = preload("res://game/card_motion.gd")
const SoundScript = preload("res://game/sound.gd")
const StoryScript = preload("res://game/story.gd")
const LoreScript := preload("res://game/lore.gd")
const BATTLE_LESSONS := ["battle_play", "battle_end", "battle_candle", "battle_relic", "battle_iznanka"]
const STORY_WORDS_PER_SEC := 11.0
# Where the painting and the name end on a card, as a share of its height
const CARD_ART_END := 0.53
const CARD_NAME_END := 0.685
const CARD_ART_END_TOUCH := 0.50 # a phone gives the name a taller band
# The foes answer one after another; the whole turn takes about a second and a half
const BLOW_TIME := 0.42
const BLOW_LANDS := 0.17
const BLOW_REST := 0.45
const IDLE_NOTE_TIME := 7.0
const BG_SHADER = preload("res://art/candle_vellum.gdshader")

var tex_cover: Texture2D
var tex_arena: Texture2D
var tex_trail_maps: Array[Texture2D] = [] # a scroll per act
var tex_stitch: Texture2D
var tex_heroes: Texture2D
var tex_foes: Texture2D
var tex_foes2: Texture2D
var tex_foes3: Texture2D
var tex_foes4: Texture2D
var tex_foes5: Texture2D
var tex_shop: Texture2D
var tex_cell: Texture2D
var tex_battle: Array[Texture2D] = [] # battle backdrop per act
var tex_events1: Texture2D
var tex_events2: Texture2D
var tex_events3: Texture2D
var tex_events4: Texture2D
var tex_events5: Texture2D
var tex_events6: Texture2D
var tex_cards1: Texture2D
var tex_cards2: Texture2D
var tex_cards3: Texture2D
var tex_cards4: Texture2D
var tex_cards5: Texture2D
var tex_cards_own: Array[Texture2D] = [] # cards6.jpg - cards10.jpg

var run_path := EngineScript.SAVE_PATH
var meta_path := EngineScript.META_PATH
var eng = EngineScript.new()
# Old saves contain copies of descriptions. Read current wording without replacing rolled effects.
var catalogue := {}
var event_text := {}
var sample_engine = EngineScript.new()
var prediction := {}
var replay := {} # the foes' turn being shown; empty the rest of the time
var prediction_key := ""
var fx_hits: Array[Dictionary] = []
var slide_from := {}
var slide_start := -1.0
var sew_card := {}
var sew_time := 0.0
const SEW_TIME := 1.35 # the needle's work; then the new Chimera waits for a touch
var abandon := {} # the pilgrimage a new one would erase, while overlay == "abandon"
var last_side := false
var flip_start := -1.0
var battle_lesson_open := false
var tip_card := {}
var tip_rect := Rect2()
var tip_last := Rect2()
var tip_since := 0.0
var needle_tip := Vector2.INF
var needle_dir := Vector2.UP
var thread_slack := 1.0
var sewn_idx := -1
var sewn_since := 0.0
var lesson_dim := 0.0 # eases in, so passing over cards does not flash the screen
var motion = MotionScript.new()
var snd: Node

var bg_rect := TextureRect.new()
var bg_mat := ShaderMaterial.new()

var s := {}
var meta := {
	"wins": 0,
	"runs": 0,
	"chimeras": [],
	"echo": {},
	"seen_prologue": false,
	"done_tutorial": false
}
var menu_mode := "cover" # "cover" | "prologue" | "pilgrim" | ""
var chosen_class_idx := 1 # Default: Красная Швея
var chosen_vow := 0
var tutorial_wanted := true

# Story & Rulebook state
var prologue_idx := 0
var prologue_lead_to_pilgrim := false
var story_reveal := 0.0
var story_end := 0.0
var story_words := 40 # length of the current page, sets the pace of the reveal
var story_time := 0.0 # seconds since the current illustration appeared
var story_shown := ""
var story_tex := {}
var signature_cache := {}
var gift_cards := {}
var rulebook_tab := 0
var boss_page := "" # boss whose lair is shown before the fight
var boss_phase := {} # uid -> second phase already seen
var phase_time := -9.0
var phase_boss := ""
var land_touched := false
var haptics := true
var end_asked := "" # the turn, Will and hand for which the seal has already asked
var end_asked_at := -99.0

# 60 FPS Living Beeswax Candle Physics & Particle State
var candle_vis_level := 3.5
var prev_candle_int := 3
var flame_lean := 0.0
var flame_vel := 0.0
var candle_particles: Array[Dictionary] = []
var particle_accum := 0.0

var clock := 0.0
var iznanka_blend := 0.0
var shake_t := 0.0
var preview_flip := false

var hitboxes: Array[Dictionary] = []
var hand_hitboxes: Array[Dictionary] = []
var enemy_rects := {}
var mouse_pos := Vector2(-100, -100)
var hovered_card_idx := -1
var selected_card_idx := -1
var dragging_card := false
var target_enemy_slot := 0

var overlay := "" # "" | "inspect" | "deck" | "codex" | "rulebook"
const NOTES_PER_PAGE := 6
var inspect_notes_page := 0
var inspect_card := {}:
	set(value):
		inspect_card = value
		inspect_notes_page = 0
var foe_slot := 0 # whose page is open while overlay == "foe"
var term_id := "" # which word is explained while overlay == "term"
var sight_at := "" # the last screen checked for something met for the first time
var term_return := "" # overlay to reopen after a term page
var sheet_end := 0.0 # lowest line drawn on a page, checked by the layout test
var inspect_return := "" # overlay to reopen after closing the inspect view
var deck_overlay_cards := []
var deck_overlay_title := ""

var grid_rows := {"work": 0, "deck": 0} # first visible row of each card grid
var pick_mode := "" # "forge" | "purge" while overlay == "pick"
var pick_sel: Array[int] = []

var stitch_a := -1
var stitch_b := -1
var seal_card_idx := 0
var seal_kind := "gold"

var toast_text := ""
var toast_timer := 0.0
var toast_queue: Array[String] = [] # news that waits for the current notice to be read
var oklad_hint := ""
var idle_note := "" # what the fight says while nothing is pointed at: plain words that fade away
var idle_since := 0.0
var idle_fade := 1.0

func _description(saved: Dictionary) -> String:
	return String(catalogue.get(saved.get("id", ""), saved).desc)

func _ready() -> void:
	for entry in DataScript.OKLADS + DataScript.KNOT_SYNERGIES + [DataScript.DEFAULT_KNOT] + DataScript.LANDS:
		catalogue[entry.id] = entry
	for event in DataScript.EVENTS:
		event_text[event.id] = event.choices
	if touch:
		_fit_cutout.call_deferred()
	if get_tree().current_scene == self:
		_raise_splash()
	init_folio()
	make_flames()
	tex_cover = load("res://art/cover.jpg")
	tex_arena = load("res://art/arena.jpg")
	for scroll in ["trail_map", "trail_map2", "trail_map3", "trail_map4"]:
		tex_trail_maps.append(load("res://art/%s.jpg" % scroll))
	tex_stitch = load("res://art/stitch_table.jpg")
	tex_heroes = load("res://art/heroes.jpg")
	tex_foes = load("res://art/foes.jpg")
	tex_foes2 = load("res://art/foes2.jpg")
	tex_foes3 = load("res://art/foes3.jpg")
	tex_foes4 = load("res://art/foes4.jpg")
	tex_foes5 = load("res://art/foes5.jpg")
	tex_shop = load("res://art/shop.jpg")
	tex_cell = load("res://art/icon_cell.jpg")
	for act in [1, 2, 3, 4]:
		tex_battle.append(load("res://art/arena_act%d.jpg" % act))
	tex_events1 = load("res://art/events1.jpg")
	tex_events2 = load("res://art/events2.jpg")
	tex_cards1 = load("res://art/cards1.jpg")
	tex_cards2 = load("res://art/cards2.jpg")
	tex_cards3 = load("res://art/cards3.jpg")
	tex_cards4 = load("res://art/cards4.jpg")
	tex_cards5 = load("res://art/cards5.jpg")
	tex_events3 = load("res://art/events3.jpg")
	tex_events4 = load("res://art/events4.jpg")
	tex_events5 = load("res://art/events5.jpg")
	tex_events6 = load("res://art/events6.jpg")
	for sheet in range(6, 11):
		tex_cards_own.append(load("res://art/cards%d.jpg" % sheet))

	snd = SoundScript.new()
	add_child(snd)

	bg_mat.shader = BG_SHADER
	bg_mat.set_shader_parameter("grain_tex", paper)
	bg_rect.material = bg_mat
	bg_rect.texture = tex_arena
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.show_behind_parent = true
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_rect)
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var loaded_meta: Dictionary = eng.load_json(meta_path)
	if not loaded_meta.is_empty():
		for k in loaded_meta:
			meta[k] = loaded_meta[k]
	tutorial_wanted = not bool(meta.get("done_tutorial", false))
	var prefs: Dictionary = meta.get("settings", {})
	snd.music_vol = clampf(float(prefs.get("music", snd.music_vol)), 0.0, 1.0)
	snd.sfx_vol = clampf(float(prefs.get("sfx", snd.sfx_vol)), 0.0, 1.0)
	snd.muted = bool(prefs.get("muted", false))
	haptics = bool(prefs.get("haptics", true))
	# Whoever played before there was a choice keeps Russian; a newcomer gets the language of the system
	var native := "ru" if not loaded_meta.is_empty() or OS.get_locale_language() in ["ru", "be", "uk", "kk"] else "en"
	_set_lang(String(prefs.get("lang", native)))
	if bool(prefs.get("fullscreen", false)):
		_set_fullscreen(true)

# The boot picture stays for a breath over the ready game, then melts into the cover
func _raise_splash() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	var dark := ColorRect.new()
	dark.color = Color(0.047, 0.035, 0.027)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pic := TextureRect.new()
	pic.texture = load("res://art/splash_en.png" if lang == "en" else "res://art/splash.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.add_child(pic)
	layer.add_child(dark)
	add_child(layer)
	var fade := create_tween()
	fade.tween_interval(1.3)
	fade.tween_property(dark, "modulate:a", 0.0, 0.7)
	fade.tween_callback(layer.queue_free)
	dark.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			fade.kill()
			layer.queue_free())

func _set_lang(to: String) -> void:
	lang = "en" if to == "en" else "ru"
	DisplayServer.window_set_title("Black Icon" if lang == "en" else "Чёрная Икона")

func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

func _save_settings() -> void:
	meta.settings = {"music": snd.music_vol, "sfx": snd.sfx_vol, "muted": snd.muted, "haptics": haptics, "lang": lang, "fullscreen": _is_fullscreen()}
	eng.save_json(meta_path, meta)

# [texture, columns, rows] of a painted foe sheet
func _foe_atlas(sheet: int) -> Array:
	match sheet:
		2: return [tex_foes2, 3, 2]
		3: return [tex_foes3, 3, 2]
		4: return [tex_foes4, 3, 2]
		5: return [tex_foes5, 3, 2]
	return [tex_foes, 4, 3]

func show_toast(msg: String) -> void:
	msg = say(msg)
	toast_text = msg
	toast_timer = 2.4 + msg.length() * 0.025

# News never pushes out a notice that is still on screen
func queue_toast(msg: String) -> void:
	if toast_timer > 0.0:
		toast_queue.append(msg)
	else:
		show_toast(msg)

# In a fight the notice lies over the turn number: the foes' light, blows and the hand stay in view.
# Elsewhere it lies along the bottom edge, below every panel and button.
func _toast_in_fight() -> bool:
	return menu_mode == "" and boss_page == "" and overlay == "" and String(s.get("screen", "")) == "battle"

func _toast_rect(lines: int, width: float) -> Rect2:
	var fight := _toast_in_fight()
	var h := 14.0 + 19.0 * lines
	return Rect2((size.x - width) * 0.5, 9.0 if fight else size.y - h, width, h)

func _draw_toast() -> void:
	var tw := wide(font_body, toast_text, 16).x + 64.0
	var room := 650.0 if _toast_in_fight() else size.x - 60.0
	var lines := 1 if tw <= room else 2
	var tr := _toast_rect(lines, minf(tw, room))
	draw_rect(tr.grow_individual(-14.0, 0.0, -14.0, 0.0), Color(0.05, 0.03, 0.025, 0.93))
	if lines == 1:
		draw_intent_scroll(tr, toast_text, "", "", false, 16)
	else:
		draw_board(tr)
		draw_wrapped_centered(font_body, tr.grow_individual(-16.0, -4.0, -16.0, -4.0), toast_text, 16, TEXT_CREAM, 19.0)

func add_flame_gust(impulse: float) -> void:
	flame_vel = clampf(flame_vel + impulse, -3.4, 3.4)

func _spawn_candle_burst(origin: Vector2, kind: String, count: int) -> void:
	for i in count:
		var vel := Vector2(randf_range(-18.0, 18.0), randf_range(-52.0, -24.0))
		if kind == "smoke":
			vel = Vector2(randf_range(-10.0, 14.0), randf_range(-34.0, -16.0))
		candle_particles.append({
			"kind": kind,
			"pos": origin + Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0)),
			"vel": vel,
			"age": 0.0,
			"max_age": randf_range(0.75, 1.45) if kind == "smoke" else randf_range(0.45, 0.95),
			"seed": randf_range(0.0, TAU)
		})

func save_state() -> void:
	_finish_replay() # what is on screen during a replay is already the past
	prediction_key = ""
	if not s.is_empty():
		if Mastery.collect(meta, s):
			queue_toast("Открыт новый дар путника. Выберите его перед следующим походом.")
		_note_discoveries()
		if s.screen == "reward" and String(s.reward.get("sealed", "")) != "":
			queue_toast(String(s.reward.sealed))
			s.reward.sealed = ""
		if s.screen != "battle":
			preview_flip = false
			dragging_card = false
			selected_card_idx = -1
	if not s.is_empty() and not (String(s.get("screen", "")) in ["victory", "defeat"]):
		eng.save_json(run_path, s)
	eng.save_json(meta_path, meta)

func _note_discoveries() -> void:
	if not s.has("unlocks"): # a run saved before discoveries existed
		s.unlocks = Discoveries.unlocked(meta)
	var fresh := Discoveries.collect(meta, s)
	if not fresh.is_empty():
		queue_toast("Открыто: " + _found_text(fresh) + ". Уже может встретиться в пути.")

func _found_text(list: Array) -> String:
	return ", ".join(list.map(func(d): return "%s «%s»" % [String(Discoveries.KINDS[d.kind]).to_lower(), Discoveries.title(d, DataScript)]))

# A pilgrimage under way is lost once another begins: ask first
func _ask_abandon(guided: bool) -> void:
	var sv: Dictionary = eng.load_json(run_path)
	abandon = {"guided": guided, "who": "%s · Акт %d, шаг %d" % [String(sv.get("className", "")), int(sv.get("act", 1)), int(sv.get("step", 0))]}
	overlay = "abandon"
	snd.play("page")

func _draw_abandon_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.86))
	var sheet := Rect2(size.x * 0.5 - 380.0, size.y * 0.5 - 150.0, 760.0, 300.0)
	plaque(sheet)
	var cx := sheet.get_center().x
	draw_centered_text(font_title, Vector2(cx, sheet.position.y + 62.0), "Прервать поход?", 30, GOLD_BRIGHT)
	draw_trim_divider(Vector2(cx, sheet.position.y + 84.0), 300.0, GOLD_DIM)
	draw_centered_text(font_title, Vector2(cx, sheet.position.y + 124.0), String(abandon.who), 20, GOLD)
	draw_fit_text(font_body, Vector2(cx, sheet.position.y + 162.0), "Он ещё не окончен. Новый поход сотрёт его навсегда.", 17, sheet.size.x - 60.0, TEXT_CREAM)
	var r_keep := Rect2(sheet.position.x + 36.0, sheet.end.y - 92.0, 334.0, 56.0)
	draw_clasp_button(r_keep, "Оставить поход", true, true, register_btn("close_overlay", r_keep), 18, "candle")
	var r_go := Rect2(sheet.end.x - 370.0, sheet.end.y - 92.0, 334.0, 56.0)
	draw_clasp_button(r_go, "Прервать и начать новый", false, true, register_btn("abandon_run", r_go, bool(abandon.guided)), 17)

func has_saved_run() -> bool:
	var sv: Dictionary = eng.load_json(run_path)
	return not sv.is_empty() and not (String(sv.get("screen", "")) in ["victory", "defeat", ""])

func start_new_run(force_tutorial := false) -> void:
	replay = {}
	var cls: Dictionary = DataScript.CLASSES[chosen_class_idx]
	meta.runs = int(meta.get("runs", 0)) + 1
	var tut_on: bool = force_tutorial or tutorial_wanted
	s = eng.create_run(cls.id, chosen_vow, meta.get("echo", {}), true, tut_on, Mastery.kit(Mastery.record(meta, cls.id)))
	s.firstRun = int(meta.runs) == 1
	s.deepOpen = int(meta.get("wins", 0)) > 0
	s.tale = int(meta.runs) - 1 # which of its stories every land of the act tells
	if s.firstRun:
		s.bosses = [] # the first pilgrimage meets the old masters
	else:
		eng.plan_bosses(s, meta.get("lastBosses", []))
		meta.lastBosses = s.bosses
		if not tut_on:
			var signs: Array = DataScript.OMENS.keys().filter(func(id): return id != meta.get("lastOmen", ""))
			s.unlocks = Discoveries.unlocked(meta)
			eng.set_omen(s, signs[eng.rng.randi_range(0, signs.size() - 1)])
			meta.lastOmen = s.omen
	eng.roll_fate_choices(s)
	Mastery.apply_gift(s, Mastery.record(meta, cls.id))
	s.unlocks = Discoveries.unlocked(meta)
	gift_cards.clear()
	_reset_combat_view()
	menu_mode = ""
	overlay = ""
	story_reveal = 0.0
	selected_card_idx = -1
	stitch_a = -1
	stitch_b = -1
	prev_candle_int = int(s.baseLight)
	candle_vis_level = float(prev_candle_int)
	add_flame_gust(0.85)
	snd.play("candle_up")
	save_state()

func resume_saved_run() -> void:
	replay = {}
	var sv: Dictionary = eng.load_json(run_path)
	if not sv.is_empty():
		s = sv
		if not s.has("map"): # saved before the act had a map: lay one out from the current step
			var at: String = s.screen
			eng.roll_fate_choices(s)
			s.screen = at
		eng.scout_map(s) # saved before the map showed who waits
		_reset_combat_view()
		menu_mode = ""
		overlay = ""
		story_reveal = 1.0
		if String(s.get("screen", "")) == "battle" and not s.battle.is_empty():
			motion.reset_hand(s.battle.hand, clock)
			prev_candle_int = int(s.battle.candle)
			candle_vis_level = float(prev_candle_int)
		snd.play("candle_up")

func _step_candle_physics(delta: float, cur_candle_int: int, wick_world: Vector2) -> void:
	if cur_candle_int != prev_candle_int:
		if cur_candle_int < prev_candle_int:
			_spawn_candle_burst(wick_world, "smoke", 10)
			add_flame_gust(1.25)
		else:
			_spawn_candle_burst(wick_world, "spark", 12)
			add_flame_gust(-1.05)
		prev_candle_int = cur_candle_int

	candle_vis_level = lerpf(candle_vis_level, float(cur_candle_int), minf(1.0, delta * 5.2))

	# Spring-damped draft sway around natural skete room air currents
	var natural_draft := 0.13 * sin(clock * 1.35) + 0.08 * cos(clock * 2.85)
	var accel := (natural_draft - flame_lean) * 18.0 - flame_vel * 5.6
	flame_vel += accel * delta
	flame_lean = clampf(flame_lean + flame_vel * delta, -0.95, 0.95)

	# Ambient rising sparks when lit, or thin curling smoke thread when snuffed
	particle_accum += delta
	if particle_accum >= 0.13:
		particle_accum = 0.0
		if cur_candle_int > 0 and randf() < 0.02 + float(cur_candle_int) * 0.012:
			_spawn_candle_burst(wick_world + Vector2(flame_lean * 6.0, -14.0), "spark", 1)
		elif cur_candle_int == 0 and randf() < 0.65:
			_spawn_candle_burst(wick_world + Vector2(0, -2.0), "smoke", 1)

	for i in range(candle_particles.size() - 1, -1, -1):
		var p: Dictionary = candle_particles[i]
		p.age = float(p.age) + delta
		if float(p.age) >= float(p.max_age):
			candle_particles.remove_at(i)
			continue
		var sway_x := sin(clock * 5.5 + float(p.seed) + float(p.age) * 4.0) * 14.0 + flame_lean * 16.0
		p.pos = (p.pos as Vector2) + ((p.vel as Vector2) + Vector2(sway_x, 0.0)) * delta

# The first meeting with an omen, a seam on the road or a law-changing oklad opens its page once, one per screen
const LAW_OKLADS := ["hollow_needle", "two_faced_case", "stopped_pendulum", "blood_candle", "iron_tongue", "torn_purse", "rot_flame", "toothed_frame"]

func _first_sight() -> void:
	if menu_mode != "" or overlay != "" or boss_page != "" or s.is_empty() or not replay.is_empty():
		return
	var scr := String(s.get("screen", ""))
	var here := "%s|%d|%d" % [scr, int(s.act), int(s.step)]
	if here == sight_at:
		return
	var seen: Dictionary = meta.get("tips", {})
	var tip := ""
	match scr:
		"fate":
			if s.get("omen", "") != "":
				tip = "omen"
		"reward":
			if s.reward.get("oklad", {}).get("id", "") in LAW_OKLADS and not seen.has("law"):
				tip = "law"
			elif s.reward.get("seam", false):
				tip = "seam"
		"shop":
			if s.shop.get("okladOffer", {}).get("oklad", {}).get("id", "") in LAW_OKLADS and not seen.has("law"):
				tip = "law"
			else:
				tip = "seam"
		"battle":
			if eng.is_iznanka(s) and not s.get("tutorial", false) and not seen.has("pull"):
				seen.pull = true
				meta.tips = seen
				eng.save_json(meta_path, meta)
				show_toast("Изнанка тянет: каждый ход там добавляет %d Морока. На 100 случится припадок." % EngineScript.IZ_PULL)
			return
	sight_at = here
	if tip == "" or seen.has(tip):
		return
	seen[tip] = true
	meta.tips = seen
	eng.save_json(meta_path, meta)
	_open_term(tip)

func _process(delta: float) -> void:
	_step_replay(delta)
	_first_sight()
	var teaching: bool = bool(s.get("tutorial", false)) and (battle_lesson_open or s.get("screen", "") == "stitch")
	lesson_dim = move_toward(lesson_dim, 1.0, delta * 1.6) if teaching else 0.0
	clock += delta
	while not fx_hits.is_empty() and clock - float(fx_hits[0].start) >= 0.69:
		fx_hits.pop_front()
	var shown_side := eng.is_iznanka(s) != preview_flip
	if shown_side != last_side:
		flip_start = clock
		last_side = shown_side
	toast_timer = maxf(0.0, toast_timer - delta)
	if toast_timer <= 0.0 and not toast_queue.is_empty():
		show_toast(toast_queue.pop_front())
	shake_t = maxf(0.0, shake_t - delta * 4.5)
	var scene := _story_scene()
	if scene != story_shown:
		story_shown = scene
		story_time = 0.0
	story_time += delta
	# Words follow the title at a calm pace; any click or Space shows the whole page.
	if story_time > 0.6:
		story_reveal = minf(1.0, story_reveal + delta * STORY_WORDS_PER_SEC / maxf(12.0, story_words))

	var is_iz: bool = (menu_mode == "" and not s.is_empty() and eng.is_iznanka(s))
	iznanka_blend = lerpf(iznanka_blend, 1.0 if is_iz else 0.0, minf(1.0, delta * 5.0))

	var scr := String(s.get("screen", "fate")) if not s.is_empty() else ""
	var cur_candle_int := 3
	var is_boss_fight := false
	if menu_mode == "" and scr == "battle" and not s.get("battle", {}).is_empty():
		cur_candle_int = int(s.battle.candle)
		is_boss_fight = String(s.battle.get("kind", "")) == "boss"
	elif menu_mode == "" and not s.is_empty():
		cur_candle_int = int(s.get("baseLight", 3))

	var candle_pos := Vector2(101, 156)
	var wick_world := candle_pos - Vector2(59.0, 56.0) + Vector2(89.5 / 180.0, 57.5 / 180.0) * Vector2(118.0, 118.0)
	_step_candle_physics(delta, cur_candle_int, wick_world)

	snd.update_scene_audio(menu_mode, scr, is_iz, is_boss_fight, cur_candle_int)

	var c_pow := 0.80
	var target_tex := tex_arena
	var bg_alpha := 0.84
	var flame_uv := Vector2(0.5, 0.45)
	if menu_mode != "":
		target_tex = tex_arena
		c_pow = 0.78
		bg_alpha = 0.56
		flame_uv = Vector2(0.27, 0.48)
	elif not s.is_empty():
		if scr == "fate":
			target_tex = tex_trail_maps[clampi(int(s.act), 1, 4) - 1]
			c_pow = 0.68
			bg_alpha = 0.94
		elif scr == "stitch":
			target_tex = tex_stitch
			bg_alpha = 0.70
		elif scr in ["shop", "seal"]:
			target_tex = tex_shop if scr == "shop" else tex_cell
			c_pow = 0.45
			bg_alpha = 0.92
		elif scr == "battle" and not s.battle.is_empty():
			target_tex = tex_battle[clampi(int(s.act), 1, 4) - 1]
			c_pow = 0.16 + candle_vis_level * 0.21
			bg_alpha = 0.90
			flame_uv = wick_world / Vector2(maxf(1.0, size.x), maxf(1.0, size.y))
		else:
			target_tex = tex_arena
			c_pow = 0.72
			bg_alpha = 0.62

	var iz_tint := iznanka_blend
	var zoom := 1.0
	var veil := 1.0
	if scene != "":
		if not story_tex.has(scene):
			story_tex[scene] = load("res://art/story/%s.jpg" % scene)
		target_tex = story_tex[scene]
		c_pow = 0.10
		bg_alpha = 1.0
		flame_uv = Vector2(0.25, 0.55)
		iz_tint = 0.0
		zoom = 1.0 + 0.07 * (1.0 - exp(-story_time / 14.0))
		veil = smoothstep(0.0, 0.45 if menu_mode == "pilgrim" or scr == "rest" else 1.1, story_time)
	bg_mat.set_shader_parameter("zoom", zoom)
	bg_mat.set_shader_parameter("veil", veil)
	if bg_rect.texture != target_tex:
		bg_rect.texture = target_tex
	bg_mat.set_shader_parameter("extent", size)
	bg_mat.set_shader_parameter("time_sec", clock)
	bg_mat.set_shader_parameter("candle_power", c_pow)
	bg_mat.set_shader_parameter("iznanka_mix", iz_tint)
	bg_mat.set_shader_parameter("bg_alpha", bg_alpha)
	if sewn_idx != selected_card_idx:
		sewn_idx = selected_card_idx
		sewn_since = clock
	step_flames(clock, flame_lean, iznanka_blend)
	bg_mat.set_shader_parameter("flicker", flame_breath)
	bg_mat.set_shader_parameter("flame_lean", flame_lean)
	bg_mat.set_shader_parameter("flame_origin", flame_uv)

	var hov_uid := ""
	if menu_mode == "" and overlay == "" and scr == "battle" and not s.battle.is_empty():
		if hovered_card_idx >= 0 and hovered_card_idx < s.battle.hand.size():
			hov_uid = String(s.battle.hand[hovered_card_idx].uid)
		elif selected_card_idx >= 0 and selected_card_idx < s.battle.hand.size():
			hov_uid = String(s.battle.hand[selected_card_idx].uid)
	motion.step(delta, clock, hov_uid)
	queue_redraw()

# Pages a card grid by rows (mouse wheel or buttons); returns the first visible index.
func grid_start(key: String, count: int, cols: int, rows: int, pager_c: Vector2) -> int:
	var total := ceili(float(count) / float(cols))
	var last := maxi(0, total - rows)
	var row := clampi(int(grid_rows[key]), 0, last)
	grid_rows[key] = row
	if last > 0:
		var r_up := Rect2(pager_c.x - 244.0, pager_c.y - 25.0, 152.0, 52.0) if touch else Rect2(pager_c.x - 210.0, pager_c.y - 20.0, 120.0, 40.0)
		draw_clasp_button(r_up, "← Выше", false, row > 0, register_btn("grid_scroll", r_up, [key, -1]), 15)
		var r_dn := Rect2(pager_c.x + 92.0, pager_c.y - 25.0, 152.0, 52.0) if touch else Rect2(pager_c.x + 90.0, pager_c.y - 20.0, 120.0, 40.0)
		draw_clasp_button(r_dn, "Ниже →", row < last, row < last, register_btn("grid_scroll", r_dn, [key, 1]), 15)
		draw_fit_text(font_body, pager_c + Vector2(0, 5), "Карты %d–%d из %d" % [row * cols + 1, mini(count, (row + rows) * cols), count], 16, 172.0, TEXT_CREAM)
	return row * cols

func register_btn(id: String, rect: Rect2, payload = null) -> bool:
	hitboxes.append({"id": id, "rect": rect, "payload": payload})
	return rect.has_point(mouse_pos)

func card_tex_and_rect(art_arr: Array) -> Array:
	var idx := int(art_arr[0]) if art_arr.size() > 0 else 1
	var col := int(art_arr[1]) if art_arr.size() > 1 else 0
	var row := int(art_arr[2]) if art_arr.size() > 2 else 0
	if idx >= 6:
		return [tex_cards_own[idx - 6], atlas_cell_rect(tex_cards_own[idx - 6], 3, 2, col, row, 0.04)]
	if idx == 5:
		return [tex_cards5, atlas_cell_rect(tex_cards5, 3, 2, col, row, 0.04)]
	if idx >= 3:
		var small := tex_cards4 if idx == 4 else tex_cards3
		return [small, atlas_cell_rect(small, 3, 3, col, row, 0.04)]
	var tex := tex_cards2 if idx == 2 else tex_cards1
	return [tex, atlas_cell_rect(tex, 4, 4, col, row, 0.04)]

# ==================== PHYSICAL WOODEN & TARNISHED-BRASS ICON CARD ====================
# The painted frame is cut in three, so the name and the numbers get more height than the painting left them
func _art_end() -> float:
	return CARD_ART_END_TOUCH if touch else CARD_ART_END

func _draw_card_frame(tex: Texture2D, r: Rect2, mod: Color) -> void:
	var from := [0.0, 0.59, 0.70, 1.0]
	var to := [0.0, _art_end(), CARD_NAME_END, 1.0]
	var ts := tex.get_size()
	for i in 3:
		draw_texture_rect_region(tex, Rect2(r.position.x, r.position.y + r.size.y * to[i], r.size.x, r.size.y * (to[i + 1] - to[i])),
			Rect2(0.0, ts.y * from[i], ts.x, ts.y * (from[i + 1] - from[i])), mod)

# The name in one line or two, whichever lets it be larger: [lines, size]
func _fit_card_name(title: String, width: float, height: float, px: int) -> Array:
	var fit := func(lines: Array, top: int) -> int:
		while top > 9 and lines.any(func(l): return wide(font_title, l, top).x > width):
			top -= 1
		return top
	title = tell(title)
	var best := [[title], fit.call([title], px)]
	var words := title.split(" ")
	for i in range(1, words.size()):
		if words[i] == "·": # the dot stays with the first half
			continue
		var pair := [" ".join(words.slice(0, i)), " ".join(words.slice(i))]
		var two: int = fit.call(pair, mini(px, int(height * (0.5 if touch else 0.46))))
		if two > int(best[1]):
			best = [pair, two]
	return best

func draw_physical_card(card: Dictionary, center: Vector2, csize: Vector2, angle := 0.0, scale_v := Vector2.ONE, opts := {}) -> Rect2:
	var was := grow
	grow = 0.0 # a card face fits its own words
	var r := _paint_card(card, center, csize, angle, scale_v, opts)
	grow = was
	return r

func _paint_card(card: Dictionary, center: Vector2, csize: Vector2, angle: float, scale_v: Vector2, opts: Dictionary) -> Rect2:
	var force_back := bool(opts.get("back", false))
	var selected := bool(opts.get("selected", false))
	var hovered := bool(opts.get("hovered", false))
	var unplayable := bool(opts.get("unplayable", false))
	var reveal_true := bool(opts.get("reveal", false))
	var side_iz: bool = bool(opts.get("iznanka", (not s.is_empty() and eng.is_iznanka(s)) != preview_flip)) and not bool(card.get("isPhobia", false))

	var disp: Dictionary = card
	if not reveal_true and not card.get("disguise", {}).is_empty():
		disp = card.disguise

	if hovered and opts.get("no_bookmark", false) and not force_back:
		tip_card = card
		tip_rect = Rect2(center - csize * 0.5, csize)

	draw_set_transform(center, angle, scale_v)
	var half := csize * 0.5
	var local := Rect2(-half, csize)

	if hovered or selected: # candlelight behind the chosen card
		draw_texture_rect(tex_glow, Rect2(-csize * 0.95, csize * 1.9), false, Color(1.0, 0.62, 0.24, 0.55 * flame_breath))
	var sh_off := Vector2(4, 14) if (hovered or selected) else Vector2(3, 8)
	draw_colored_polygon(cut(Rect2(local.position + sh_off, local.size), 9.0), Color(0, 0, 0, 0.82))

	if force_back:
		_draw_card_frame(tex_frame_lik, local, Color(0.55, 0.45, 0.36, 1.0))
		draw_symbol("oklad", Vector2.ZERO, csize.x * 0.22)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return Rect2(center - half, csize)

	var art_rect := Rect2(
		local.position + Vector2(csize.x * 0.055, csize.y * 0.04),
		Vector2(csize.x * 0.89, csize.y * (_art_end() - 0.035))
	)
	var art_tint := Color(0.68, 0.66, 0.64, 1.0) if unplayable else Color.WHITE
	if side_iz and not disp.isPhobia:
		art_tint = Color(1.06, 0.80, 0.80, 1.0) * (0.72 if unplayable else 1.0)
		art_tint.a = 1.0

	if bool(disp.get("stitched", false)) and disp.get("parts", []).size() >= 2:
		var p_top := card_tex_and_rect(disp.parts[0])
		var p_bot := card_tex_and_rect(disp.parts[1])
		var tex_a: Texture2D = p_top[0]
		var src_a: Rect2 = p_top[1]
		var tex_b: Texture2D = p_bot[0]
		var src_b: Rect2 = p_bot[1]

		var y_left := art_rect.position.y + art_rect.size.y * 0.63
		var y_right := art_rect.position.y + art_rect.size.y * 0.38
		var poly_top := PackedVector2Array([
			art_rect.position,
			Vector2(art_rect.end.x, art_rect.position.y),
			Vector2(art_rect.end.x, y_right),
			Vector2(art_rect.position.x, y_left)
		])
		var poly_bot := PackedVector2Array([
			Vector2(art_rect.position.x, y_left),
			Vector2(art_rect.end.x, y_right),
			art_rect.end,
			Vector2(art_rect.position.x, art_rect.end.y)
		])
		var uv_a := PackedVector2Array()
		for pt in poly_top:
			uv_a.append(cover_uv_for_point(pt, art_rect, src_a, tex_a.get_size()))
		var uv_b := PackedVector2Array()
		for pt in poly_bot:
			uv_b.append(cover_uv_for_point(pt, art_rect, src_b, tex_b.get_size()))

		draw_colored_polygon(poly_top, art_tint, uv_a, tex_a)
		draw_colored_polygon(poly_bot, art_tint, uv_b, tex_b)

		var p1 := Vector2(art_rect.position.x, y_left)
		var p2 := Vector2(art_rect.end.x, y_right)
		var seam_mid := (p1 + p2) * 0.5
		var seam_ang := (p2 - p1).angle()
		var seam_len := p1.distance_to(p2) * 1.02
		var seam_h := seam_len * 0.28
		var c_ang := cos(seam_ang)
		var s_ang := sin(seam_ang)
		var ux := Vector2(c_ang, s_ang) * (seam_len * 0.5)
		var uy := Vector2(-s_ang, c_ang) * (seam_h * 0.5)
		var s_pts := PackedVector2Array([
			seam_mid - ux - uy,
			seam_mid + ux - uy,
			seam_mid + ux + uy,
			seam_mid - ux + uy
		])
		var s_uv := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		if opts.has("sewing"):
			var progress := float(opts.sewing)
			var needle := p1.lerp(p2, progress)
			draw_line(p1, needle, CRIMSON_BRIGHT, 3.2, true)
			for j in 9:
				var u := (j + 0.5) / 9.0
				if u > progress:
					break
				var pt := p1.lerp(p2, u)
				for sign_x in [-1, 1]:
					var v := Vector2(6 * sign_x, 10)
					draw_line(pt - v, pt + v, Color("510b0d"), 5, true)
					draw_line(pt - v, pt + v, CRIMSON_BRIGHT, 2.4, true)
			if progress < 1:
				var tail := needle + Vector2(39, -32 + 11 * sin(progress * 56))
				draw_line(needle, tail, GOLD_BRIGHT, 3, true)
				draw_circle(needle, 5, GOLD_BRIGHT)
		else:
			draw_colored_polygon(s_pts, Color.WHITE, s_uv, tex_seam_stitch)
	else:
		var pair := card_tex_and_rect(disp.art)
		var tex: Texture2D = pair[0]
		var src: Rect2 = pair[1]
		var pts := PackedVector2Array([
			art_rect.position,
			Vector2(art_rect.end.x, art_rect.position.y),
			art_rect.end,
			Vector2(art_rect.position.x, art_rect.end.y)
		])
		var uvs := PackedVector2Array()
		for pt in pts:
			uvs.append(cover_uv_for_point(pt, art_rect, src, tex.get_size()))
		draw_colored_polygon(pts, art_tint, uvs, tex)

	var seal_id := String(disp.get("seal", ""))
	if seal_id != "" and DataScript.SEALS.has(seal_id):
		var sinfo: Dictionary = DataScript.SEALS[seal_id]
		var srect := Rect2(art_rect.end.x - 75.0, art_rect.end.y - 23.0, 73.0, 20.0)
		draw_texture_rect(tex_stat_plate, srect, false, Color.WHITE)
		draw_fit_text(font_body, srect.get_center() + Vector2(0, 4.5), String(sinfo.short), 15, srect.size.x - 9.0, GOLD_BRIGHT)

	var harms := eng.card_drawbacks(disp, side_iz)
	var harm_y := art_rect.end.y - (45.0 if seal_id != "" and csize.x < 145.0 else 23.0) # above the seal on a narrow card
	for hi in harms.size():
		var hr := Rect2(art_rect.position.x + 3.0, harm_y - hi * 22.0, 54.0, 21.0)
		draw_texture_rect(tex_stat_plate, hr, false, Color(1.5, 0.62, 0.62, 1.0))
		draw_symbol(String(harms[hi].icon), hr.position + Vector2(13.0, 10.5), 8.5)
		draw_fit_text(font_body, hr.get_center() + Vector2(9.0, 5.0), String(harms[hi].text), 16, 29.0, Color("ffd2c8"))

	var frame_tex := tex_frame_phobia if disp.isPhobia else (tex_frame_iznanka if side_iz else tex_frame_lik)
	var frame_mod := Color(1.18, 1.12, 1.04, 1.0) if (hovered or selected) else (Color(0.75, 0.72, 0.70, 1.0) if unplayable else Color.WHITE)
	if disp.get("seal", "") == "gold":
		frame_mod = Color(1.22, 1.14, 0.92, 1.0)
	_draw_card_frame(frame_tex, local, frame_mod)

	if selected:
		draw_edge_stitches(local, float(opts.get("sewn", 1.0)))

	var side_dict: Dictionary = disp.reverse if side_iz else disp.face
	var name_h := csize.y * (CARD_NAME_END - _art_end())
	var name_cy := local.position.y + csize.y * _art_end() + name_h * 0.5
	var fitted := _fit_card_name(String(side_dict.name), csize.x - 22.0, name_h, 25 if touch else (20 if csize.x >= 145.0 else 18))
	var t_size: int = fitted[1]
	for li in fitted[0].size():
		var line_y: float = name_cy + t_size * 0.33 + (li - (fitted[0].size() - 1) * 0.5) * t_size * 0.98
		draw_centered_text(font_title, Vector2(0, line_y), fitted[0][li], t_size, GOLD_BRIGHT if not side_iz else Color("ffd6e0"))

	var chips := eng.card_face_chips(s, card if (reveal_true and not card.is_empty()) else disp, side_iz)
	var chip_y := local.position.y + csize.y * (CARD_NAME_END + 0.02)
	var chip_h := csize.y * 0.165 if touch else clampf(csize.y * 0.14, 22.0, 34.0)
	if chips.size() == 1:
		var cr := Rect2(local.position.x + csize.x * 0.14, chip_y, csize.x * 0.72, chip_h)
		_draw_stat_chip(cr, chips[0], 29 if touch else (24 if csize.x >= 145.0 else 21))
	elif chips.size() >= 2:
		var cw := csize.x * 0.44
		_draw_stat_chip(Rect2(local.position.x + csize.x * 0.05, chip_y, cw, chip_h), chips[0], 26 if touch else (21 if csize.x >= 145.0 else 18))
		_draw_stat_chip(Rect2(local.end.x - csize.x * 0.05 - cw, chip_y, cw, chip_h), chips[1], 26 if touch else (21 if csize.x >= 145.0 else 18))

	var suit_info: Dictionary = DataScript.SUITS.get(disp.suit, DataScript.SUITS.wax)
	var foot_y := local.end.y - csize.y * 0.065
	if csize.x >= 125:
		var suit_at := Vector2(local.position.x + 21.0, foot_y - 2.0) # ringed, so the suit is not read as an effect
		draw_circle(suit_at, 10.5, Color("1d150e"))
		draw_arc(suit_at, 10.5, 0.0, TAU, 24, GOLD_DIM, 1.2, true)
		draw_symbol(String(suit_info.icon), suit_at, 6.4)
	var in_hand := opts.has("number")
	if in_hand:
		_draw_hand_foot(card if reveal_true else disp, side_iz, csize, foot_y, int(opts.number))
	# The foot: suit on the left, the side lying up on the right, and between them the key and what else the card does
	var foot_col := GOLD if not side_iz else Color("ff9caa")
	var foot_px := 16 if csize.x >= 145.0 else (15 if csize.x >= 100.0 else 13)
	var more := [] if disp.isPhobia else eng.card_more_icons(s, card if reveal_true else disp, side_iz)
	var tag := "+" if not more.is_empty() else ""
	if more.is_empty() and bool(disp.get("stitched", false)):
		more = ["sign_chimera"]
	var broad := csize.x >= 125.0
	var alone := not broad and more.is_empty() and tag == ""
	var side_at := Vector2(0.0 if alone else local.end.x - (21.0 if broad else 15.0), foot_y - 2.0)
	if not in_hand:
		draw_symbol("sign_phobia" if disp.isPhobia else ("side_reverse" if side_iz else "side_face"), side_at, 10.5 if broad else 8.5)
	var tag_w := wide(font_body, tag, foot_px).x
	var room := csize.x - (68.0 if broad else 42.0) - tag_w
	var step := minf(23.0 if csize.x >= 160.0 else (20.0 if broad else 16.0), room / maxi(1, more.size()))
	var fx0 := (0.0 if broad else -9.0) - (tag_w + more.size() * step) * 0.5
	if not in_hand:
		pen(font_body, Vector2(fx0, foot_y + 2.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, foot_px, foot_col)
	for mi in (0 if in_hand else more.size()):
		draw_symbol(more[mi], Vector2(fx0 + tag_w + 4.0 + (mi + 0.5) * step, foot_y - 2.0), minf(9.0, step * 0.46))

	var cost_val := eng.card_cost(s, disp) if not s.is_empty() else int(disp.cost)
	var c_rad := clampf(csize.x * 0.135, 17.0, 22.0)
	var d_pos := local.position + Vector2(9.0, 9.0)
	draw_circle(d_pos + Vector2(2, 4), c_rad * 0.92, Color(0, 0, 0, 0.82))
	var cost_mod := Color(1.15, 0.68, 0.75, 1.0) if side_iz else Color.WHITE
	draw_texture_rect(tex_cost_medallion, Rect2(d_pos - Vector2(c_rad, c_rad), Vector2(c_rad * 2.0, c_rad * 2.0)), false, cost_mod)
	draw_centered_text(font_title, d_pos + Vector2(0, 7), str(cost_val), 22 if touch or csize.x >= 145.0 else 18, GOLD_BRIGHT)

	if not bool(opts.get("no_bookmark", false)):
		var eye_pos := Vector2(float(opts.get("eye_x", local.end.x - 16.0)), local.position.y + 16.0)
		draw_circle(eye_pos + Vector2(1, 2), 12.5, Color(0, 0, 0, 0.75))
		draw_circle(eye_pos, 11.5, Color("1d150e"))
		draw_symbol("eye", eye_pos, 8.2)

	if bool(card.get("webbed", false)) and not reveal_true:
		stain(cut(local, 9.0), Color(0.05, 0.02, 0.02, 0.72))
		var s_rect := Rect2(local.position.x + 8.0, -24.0, csize.x - 16.0, 48.0)
		draw_texture_rect(tex_seam_stitch, s_rect, false, Color.WHITE)
		var banner := minf(128.0, csize.x - 6.0)
		draw_intent_scroll(Rect2(-banner * 0.5, -17, banner, 34), "СВЯЗАНА", "", "", false, 14)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Rect2(center - half * scale_v, csize * scale_v)

# In a fight the frame already tells the side, so the foot keeps only what else the card does, large, and its key
func _draw_hand_foot(card: Dictionary, side_iz: bool, csize: Vector2, foot_y: float, key: int) -> void:
	var wide := csize.x >= 125.0
	draw_centered_text(font_body, Vector2(csize.x * 0.5 - (17.0 if wide else 13.0), foot_y + 2.0), str(key), 14, Color(TEXT_MUTED, 0.9))
	var more: Array = ["sign_phobia"] if card.isPhobia else eng.card_more_icons(s, card, side_iz)
	if more.is_empty():
		return
	var room := csize.x - (76.0 if wide else 48.0)
	var step := minf(30.0, room / more.size())
	var mid := 0.0 if wide else -7.0
	for i in more.size():
		draw_symbol(more[i], Vector2(mid + (i - (more.size() - 1) * 0.5) * step, foot_y - 3.0), minf(12.5, step * 0.46))

# The name of a card side with its painted sign in front
func _draw_side_title(at: Vector2, reverse: bool, words: String) -> void:
	var tw := wide(font_title, words, 19).x
	draw_symbol("side_reverse" if reverse else "side_face", at + Vector2(-tw * 0.5 - 4.0, -6.0), 10.5)
	pen(font_title, at + Vector2(-tw * 0.5 + 15.0, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, IZNANKA_RIM if reverse else GOLD_BRIGHT)

# Every effect of the card under the cursor, icon and words, for both sides
func _draw_card_tip() -> void:
	if tip_card.is_empty():
		tip_last = Rect2()
		return
	if absf(tip_rect.get_center().x - tip_last.get_center().x) > 1.0 or absf(tip_rect.get_center().y - tip_last.get_center().y) > 9.0:
		tip_since = clock
		tip_last = tip_rect
	var a := smoothstep(0.22, 0.38, clock - tip_since)
	if a <= 0.0 or not sew_card.is_empty():
		return
	var on_right := tip_rect.get_center().x <= size.x * 0.5
	var room := (size.x - tip_rect.end.x if on_right else tip_rect.position.x) - 24.0
	var w := minf(470.0 if touch else 364.0, room)
	var x := tip_rect.end.x + 14.0 if on_right else tip_rect.position.x - w - 14.0
	var was := grow
	var layout := _fit_tip(tip_card, w, size.y - 24.0)
	var px: int = layout.px
	grow = 0.0
	var h: float = layout.height
	var r := Rect2(x, clampf(tip_rect.get_center().y - h * 0.5, 10.0, size.y - h - 14.0), w, h)
	draw_rect(Rect2(r.position + Vector2(4, 8), r.size), Color(0, 0, 0, 0.7 * a))
	draw_nine_slice(tex_parchment, r, 60.0, 20.0, Color(1, 1, 1, a))
	for section in layout.sections:
		pen(font_title, Vector2(x + 24.0, r.position.y + section.title_y), section.title, HORIZONTAL_ALIGNMENT_LEFT, w - 48.0, px + 3, Color(section.col, a))
		draw_blocks(Rect2(x + 24.0, r.position.y + section.y, w - 48.0, 0), section.rules, px, px * 1.22, Color(TEXT_CREAM, a), false)
	grow = was

# If both sides have many effects, keep every action and pack them on shared lines.
func _fit_tip(view: Dictionary, w: float, room: float) -> Dictionary:
	var was := grow
	var px := big(16)
	grow = 0.0
	var layout := _tip_layout(view, w, px, false)
	if layout.height > room:
		layout = _tip_layout(view, w, px, true)
		while layout.height > room and px > 12:
			px -= 1
			layout = _tip_layout(view, w, px, true)
	grow = was
	return layout

func _tip_layout(view: Dictionary, w: float, px: int, compact: bool) -> Dictionary:
	var sections := []
	for side in ([false] if view.isPhobia else [false, true]):
		var title := ("Изнанка · " + String(view.reverse.name)) if side else String(view.face.name)
		var rules := []
		for row in eng.effect_rows(s, view, side):
			var action := tell(row[1])
			if not compact and row[2] != "":
				action += " — " + tell(row[2])
			rules.append({"icon": row[0], "text": action, "sep": "  ·  ", "newline": not compact})
		sections.append({"title": title, "rules": rules, "col": Color("ff9caa") if side else GOLD_BRIGHT})
	var seal := String(view.get("seal", ""))
	if seal != "":
		var info: Dictionary = DataScript.SEALS[seal]
		sections.append({"title": info.name, "rules": [{"icon": "", "text": info.desc, "sep": ""}], "col": GOLD})
	var y := 16.0
	for section in sections:
		section.title_y = y + px + 3.0
		section.y = section.title_y + px + 8.0
		y = section.y + _lay_blocks(Rect2(0, 0, w - 48.0, 0), section.rules, px, px * 1.22, TEXT_CREAM, false, false, true) + 15.0
	return {"sections": sections, "height": y + 8.0, "px": px}

func _draw_stat_chip(r: Rect2, chip: Dictionary, fsize := 15) -> void:
	draw_texture_rect(tex_stat_plate, r, false, Color.WHITE)
	var isz := clampf(r.size.y * 0.36, 7.0, 9.5 if r.size.x < 70.0 else 11.0)
	var to_all := bool(chip.get("all", false))
	# Icons keep their own column, so text can never cover them (or the other way round).
	var tight := r.size.x < 56.0
	var left := (24.0 if to_all else 20.0) if tight else (29.0 if to_all else (22.0 if r.size.x < 70.0 else 25.0))
	var room := r.size.x - left - (2.0 if tight else (9.0 if chip.has("short") else 5.0))
	var text := String(chip.text)
	var fit := func(t: String, px: int) -> bool: return wide(font_body, t, px).x <= room
	fsize = mini(fsize, int(r.size.y * 0.72)) # the frame of the plate stays clear
	if chip.has("short") and not fit.call(text, 18 if touch else 13):
		text = String(chip.short)
	elif chip.has("short"): # words need more room than numbers
		fsize = mini(fsize, 21 if touch else 17)
	while fsize > 11 and not fit.call(text, fsize):
		fsize -= 1
	var mid := r.get_center().y
	if text == "": # a bare icon says little: keep the word and drop the icon instead
		text = String(chip.text)
		var px := 14
		while px > 9 and wide(font_body, text, px).x > r.size.x - 8.0:
			px -= 1
		draw_centered_text(font_body, Vector2(r.get_center().x, mid + px * 0.34), text, px, chip.col)
		return
	if to_all: # twin blades mark a strike on every foe
		draw_symbol(String(chip.icon), Vector2(r.position.x + 18.0, mid), isz * 0.9)
	draw_symbol(String(chip.icon), Vector2(r.position.x + (11.0 if to_all else 13.0), mid), isz * (0.9 if to_all else 1.0))
	draw_centered_text(font_body, Vector2(r.position.x + left + room * 0.5, mid + fsize * 0.34), text, fsize, chip.col)

func _rule_blocks(card: Dictionary, side: bool, brief := false) -> Array:
	var out := []
	for row in eng.effect_rows(s, card, side, brief):
		out.append({"icon": eng.inline_icon(row), "text": row[1], "sep": " " if out.is_empty() else "  ·  "})
	return out

# Both sides of a card in words, for choices made outside battle
func _draw_sides_note(card: Dictionary, r: Rect2) -> void:
	var half := Vector2(r.size.x, r.size.y * 0.5)
	for side in [false, true]:
		var face: Dictionary = card.reverse if side else card.face
		var line := [lead_block("%s «%s»:" % ["Изнанка" if side else "Лик", face.name])] + _rule_blocks(card, side)
		draw_blocks(Rect2(r.position + Vector2(0, half.y if side else 0.0), half), line, 16, 20.0, Color("ffc4cc") if side else TEXT_CREAM)

func _draw_shrine_taper(base_pos: Vector2, height_px := 34.0, flame_scale := 0.62, phase := 0.0) -> void:
	# The same painted candle as in battle, standing with its dish on base_pos
	var side := height_px * 2.3
	var tl := base_pos - Vector2(0.5, 0.86) * side
	draw_glow(base_pos, side * 0.5, Color(0, 0, 0, 0.75))
	draw_texture_rect(tex_prop_candle, Rect2(tl, Vector2(side, side)), false)
	draw_living_flame(tl + Vector2(89.5, 57.5) / 180.0 * side, flame_scale, flame_lean, clock, iznanka_blend, phase)

# ==================== MASTER DRAW ====================
func _draw() -> void:
	hitboxes.clear()
	tip_card = {}
	hand_hitboxes.clear()
	enemy_rects.clear()

	if shake_t > 0.01:
		var shake_off := Vector2(sin(clock * 58.0), cos(clock * 47.0)) * shake_t * 7.0
		draw_set_transform(shake_off, 0.0, Vector2.ONE)

	if menu_mode == "cover":
		_draw_cover_screen()
	elif menu_mode == "prologue":
		_draw_prologue_screen()
	elif menu_mode == "pilgrim":
		_draw_pilgrim_screen()
	elif not s.is_empty():
		match String(s.get("screen", "fate")):
			"class_intro":
				_draw_class_intro_screen()
			"chapter":
				_draw_act_chapter_screen()
			"crossroad":
				_draw_crossroad()
			"fate":
				_draw_fate_map()
			"battle":
				if boss_page != "":
					_draw_boss_page()
				else:
					_draw_battle_stage()
			"stitch":
				_draw_stitch_workshop()
			"seal":
				_draw_seal_workshop()
			"shop":
				_draw_shop_screen()
			"rest":
				_draw_rest_screen()
			"event":
				_draw_event_screen()
			"reward":
				_draw_reward_screen()
			"victory":
				_draw_end_screen()
			"defeat":
				_draw_defeat_screen()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Interactive Step-by-Step Guided Tutorial Callout (non-blocking!)
	if overlay == "" and menu_mode == "" and boss_page == "" and not s.is_empty() and bool(s.get("tutorial", false)):
		_draw_tutorial_callout()

	if menu_mode == "" and boss_page == "" and s.get("screen", "") in ["battle", "reward", "victory"]:
		_draw_impacts()
		_draw_phase_banner()
	for fl in motion.floats:
		var a := 1.0 - clampf(float(fl.t) / float(fl.dur), 0.0, 1.0)
		draw_centered_text(font_title, fl.pos, String(fl.text), 26, Color(fl.col, a))

	if overlay != "":
		# Screens under an overlay must not receive its clicks
		tip_card = {}
		hitboxes.clear()
		hand_hitboxes.clear()
	if overlay == "inspect":
		_draw_inspect_overlay()
	elif overlay == "pick":
		_draw_pick_overlay()
	elif overlay == "deck" or overlay == "codex":
		_draw_deck_overlay()
	elif overlay == "rulebook":
		_draw_rulebook_overlay()
	elif overlay == "settings":
		_draw_settings_overlay()
	elif overlay == "abandon":
		_draw_abandon_overlay()
	elif overlay == "finds":
		_draw_finds_overlay()
	elif overlay == "foe":
		_draw_foe_sheet()
	elif overlay == "term":
		_draw_term_sheet()

	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hitboxes.any(func(h): return h.rect.has_point(mouse_pos)) else Control.CURSOR_ARROW
	_draw_card_tip()
	if not sew_card.is_empty():
		hitboxes.clear()
		_draw_sewing()
	elif toast_timer > 0.0 and toast_text != "":
		_draw_toast()

# ==================== 1. COVER SCREEN ====================
func _draw_cover_screen() -> void:
	var kiote_r := Rect2(size.x * 0.09, size.y * 0.09, size.x * 0.37, size.y * 0.79)
	draw_aureole(kiote_r.get_center() + Vector2(0, -18), kiote_r.size.x * 0.54, Color("e6b86538"), clock * 0.05)
	draw_arched_painting(tex_cover, Rect2(Vector2.ZERO, tex_cover.get_size()), kiote_r, Color.WHITE, GOLD, 0.38)

	# Living beeswax shrine candles burning before the Cover Kiote!
	_draw_shrine_taper(Vector2(kiote_r.position.x - 18.0, kiote_r.end.y - 8.0), 42.0, 0.76, 0.2)
	_draw_shrine_taper(Vector2(kiote_r.end.x + 18.0, kiote_r.end.y - 8.0), 36.0, 0.68, 1.9)

	var rx := size.x * 0.72
	draw_centered_text(font_body, Vector2(rx, size.y * 0.15), "СЕВЕРНЫЙ КАРТОЧНЫЙ РОУГЛАЙК · 1669", 16, GOLD)
	draw_centered_text(font_title, Vector2(rx, size.y * 0.25), "ЧЁРНАЯ ИКОНА", 58, GOLD_BRIGHT)
	draw_trim_divider(Vector2(rx, size.y * 0.30), 300.0, GOLD_DIM)
	draw_wrapped_centered(
		font_body,
		Rect2(rx - 280.0, 222.0, 560.0, 112.0) if touch else Rect2(rx - 245.0, size.y * 0.32, 490.0, 64.0),
		"Сорок ночей над Белым морем не всходит солнце. Сшивайте карты алой нитью и берегите огонь свечи по дороге к собору.",
		15,
		TEXT_CREAM,
		21.0
	)

	var bw := 364.0
	var bh := 56.0 if touch else 50.0
	var row := 65.0 if touch else 58.0
	var small := 56.0 if touch else 44.0
	var by := 344.0 if touch else size.y * 0.43
	if has_saved_run():
		var r_res := Rect2(rx - bw * 0.5, by, bw, bh)
		draw_clasp_button(r_res, "Продолжить поход", true, true, register_btn("resume_run", r_res), 20, "candle")
		by += row

	var r_new := Rect2(rx - bw * 0.5, by, bw, bh)
	draw_clasp_button(r_new, "Новый поход", not has_saved_run(), true, register_btn("goto_pilgrim_or_prologue", r_new), 20, "oklad")
	by += row

	var r_tut := Rect2(rx - bw * 0.5, by, bw, 56.0 if touch else 46.0)
	draw_clasp_button(r_tut, "Как играть", false, true, register_btn("open_rulebook", r_tut), 18, "will")
	by += row if touch else 54.0

	var half_w := (bw - 12.0) * 0.5
	var r_pro := Rect2(rx - bw * 0.5, by, half_w, small)
	draw_clasp_button(r_pro, "Пролог", false, true, register_btn("open_prologue", r_pro), 17, "eye")
	var r_cod := Rect2(rx - bw * 0.5 + half_w + 12.0, by, half_w, small)
	draw_clasp_button(r_cod, "Коллекция", false, true, register_btn("open_codex", r_cod), 17, "deck")
	by += row if touch else 54.0

	var r_mus := Rect2(rx - bw * 0.5, by, bw, 56.0 if touch else 42.0)
	draw_clasp_button(r_mus, "Настройки", false, true, register_btn("open_settings", r_mus), 16, "bell")

# ==================== 1B. CINEMATIC WORLD PROLOGUE («ЛЕТОПИСЬ НЕЗАКАТНОЙ НОЧИ») ====================
# Name of the full-screen illustration for the current story moment ("" outside the story)
func _story_scene() -> String:
	if menu_mode == "prologue":
		return "prologue%d" % (clampi(prologue_idx, 0, StoryScript.PROLOGUE_SLIDES.size() - 1) + 1)
	if menu_mode == "pilgrim":
		return "intro_" + String(DataScript.CLASSES[chosen_class_idx].id)
	if menu_mode != "" or s.is_empty():
		return ""
	match String(s.get("screen", "")):
		"battle": return boss_page
		"class_intro": return "intro_" + String(s.get("classId", "stitcher"))
		"chapter": return "act%d" % clampi(int(s.get("act", 2)), 2, 4)
		"crossroad": return "act4"
		"victory": return "dawn_true" if int(s.act) > eng.LAST_ACT else "dawn"
		"rest", "defeat": return String(s.screen)
	return ""

# Darkens the calm side of an illustration for text
func _draw_story_shade() -> void:
	var shade_l := size.x * 0.34
	var shade_r := size.x * 0.56
	var clear := Color(0.03, 0.022, 0.02, 0.0)
	var dark := Color(0.03, 0.022, 0.02, 0.80)
	draw_polygon(PackedVector2Array([Vector2(shade_l, 0), Vector2(shade_r, 0), Vector2(shade_r, size.y), Vector2(shade_l, size.y)]),
		PackedColorArray([clear, dark, dark, clear]))
	draw_rect(Rect2(shade_r, 0, size.x - shade_r, size.y), dark)

# Chronicle column over the dark side of the illustration; returns the text column
func _draw_story_page(over: String, title: String, body: String, quote: String, tall := 0.0, bottom := 604.0) -> Rect2:
	_draw_story_shade()
	var w := minf(600.0, size.x * 0.47)
	var col := Rect2(size.x - w - 52.0, 0.0, w, size.y)
	var head := smoothstep(0.15, 0.9, story_time)
	pen(font_body, Vector2(col.position.x, 112.0), over, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(GOLD, head))
	pen(font_title, Vector2(col.position.x, 158.0), title, HORIZONTAL_ALIGNMENT_LEFT, w, 38, Color(GOLD_BRIGHT, head))
	draw_line(Vector2(col.position.x, 180.0), Vector2(col.position.x + w * head, 180.0), Color(GOLD_DIM, 0.8 * head), 1.4, true)

	body = tell(body)
	quote = tell(quote)
	story_words = body.split(" ").size() + quote.split(" ").size()
	var share := 1.0 if quote == "" else 0.78
	if tall <= 0.0:
		tall = bottom - 222.0 - (122.0 if quote != "" else 0.0)
	var y := draw_story_text(font_body, Vector2(col.position.x, 222.0), w, body, 18, 27.0, story_reveal / share, TEXT_CREAM, tall)
	story_end = y
	if quote != "":
		draw_story_text(font_body, Vector2(col.position.x + 20.0, y + 60.0), w - 20.0, quote, 17, 25.0, (story_reveal - share) / (1.0 - share), GOLD, bottom - y - 60.0)
		var bar := smoothstep(share, 1.0, story_reveal)
		draw_line(Vector2(col.position.x + 2.0, y + 42.0), Vector2(col.position.x + 2.0, y + 42.0 + 52.0 * bar), Color(CRIMSON_BRIGHT, 0.85 * bar), 2.4, true)
	return col

func _draw_prologue_screen() -> void:
	var slides: Array = StoryScript.PROLOGUE_SLIDES
	var idx := clampi(prologue_idx, 0, slides.size() - 1)
	var sl: Dictionary = slides[idx]
	var col := _draw_story_page(String(sl.chapter), String(sl.title), String(sl.text), String(sl.quote))
	var r_skip := Rect2(size.x - 236.0, 14.0, 212.0, 56.0) if touch else Rect2(size.x - 220.0, 22.0, 188.0, 42.0)
	draw_clasp_button(r_skip, "Пропустить →", false, true, register_btn("finish_prologue", r_skip), 16)
	var by := size.y - 84.0
	for si in slides.size():
		var dc := Vector2(col.get_center().x + (si - (slides.size() - 1) * 0.5) * 26.0 - 28.0, by + 25.0)
		gem(dc, 6.0 if si == idx else 3.8, GOLD_BRIGHT if si == idx else GOLD_DIM)
	if idx > 0:
		var r_prev := Rect2(col.position.x, by, 150.0, 50.0)
		draw_clasp_button(r_prev, "← Назад", false, true, register_btn("prologue_prev", r_prev), 17)
	var next_lbl := "Выбрать путника →" if (idx == slides.size() - 1 and prologue_lead_to_pilgrim) else ("К обложке →" if idx == slides.size() - 1 else "Далее →")
	var r_next := Rect2(col.end.x - 224.0, by, 224.0, 50.0)
	draw_clasp_button(r_next, next_lbl, story_reveal >= 1.0, true, register_btn("prologue_next", r_next), 18, "candle")

# ==================== 2. PILGRIM SHRINE ====================
func _draw_pilgrim_screen() -> void:
	var cls := _chosen_class()
	var intro: Dictionary = StoryScript.CLASS_INTROS.get(cls.id, {})
	_draw_story_shade()
	draw_polygon(PackedVector2Array([Vector2(0, size.y - 210.0), Vector2(size.x * 0.56, size.y - 210.0), Vector2(size.x * 0.56, size.y), Vector2(0, size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.88), Color(0, 0, 0, 0.88)]))

	var r_back := Rect2(24.0, 14.0, 166.0, 56.0) if touch else Rect2(24.0, 18.0, 166.0, 42.0)
	draw_clasp_button(r_back, "← К обложке", false, true, register_btn("goto_cover", r_back), 16)
	var r_tut_tog := Rect2(200.0, 14.0, 214.0, 56.0) if touch else Rect2(200.0, 18.0, 214.0, 42.0)
	draw_clasp_button(r_tut_tog, "Обучение: Вкл" if tutorial_wanted else "Обучение: Выкл", tutorial_wanted, true, register_btn("toggle_tutorial_pref", r_tut_tog), 16, "will")

	var w := minf(600.0, size.x * 0.47)
	var x := size.x - w - 40.0
	var stride := clampf((x - 20.0) / 6.0, 98.0, 146.0) if touch else 98.0
	# Six pilgrims, named, along the foot of the painting
	for i in DataScript.CLASSES.size():
		var c_it: Dictionary = DataScript.CLASSES[i]
		var mc := Vector2(14.0 + stride * 0.5 + i * stride if touch else 62.0 + i * 98.0, size.y - 82.0)
		var hov := register_btn("pick_class", Rect2(mc - Vector2(stride * 0.5 - 1.0, 40), Vector2(stride - 2.0, 106)), i)
		var sel := i == chosen_class_idx
		if sel:
			draw_aureole(mc, 44.0, Color(GOLD_BRIGHT, 0.6), clock * 0.1)
		draw_circle_painting(tex_heroes, atlas_cell_rect(tex_heroes, 3, 2, c_it.cell.x, c_it.cell.y, 0.05), mc, 36.0 if sel or hov else 33.0, GOLD_BRIGHT if (sel or hov) else GOLD_DIM)
		var name_col := GOLD_BRIGHT if sel else (TEXT_CREAM if hov else TEXT_MUTED)
		var halves := tell(String(c_it.name)).split(" ")
		if touch and halves.size() == 2 and wide(font_body, String(c_it.name), 14).x > stride + 8.0: # two lines rather than small print
			for h in 2:
				draw_fit_text(font_body, mc + Vector2(0, 54 + h * 19), halves[h], 14, stride - 4.0, name_col)
		else:
			draw_fit_text(font_body, mc + Vector2(0, 60), String(c_it.name), 14, stride - 4.0, name_col)

	var up := 1.0 if touch else 0.0 # larger words need more air, so the heading moves up
	pen(font_title, Vector2(x, 62.0 - 14.0 * up), String(cls.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, GOLD_BRIGHT)
	pen(font_body, Vector2(x, 91.0 - 15.0 * up), String(intro.get("title", cls.sub)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var stats := [["heart", "%d ОЗ" % int(cls.hp)], ["candle", "Свет %d/5" % int(cls.light)], ["mirror", "Морок %d" % int(cls.madness)]]
	for i in stats.size():
		draw_symbol(stats[i][0], Vector2(x + 12.0 + i * 150.0, 118.0 - 16.0 * up), 11.0)
		pen(font_title, Vector2(x + 32.0 + i * 150.0, 125.0 - 16.0 * up), stats[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, TEXT_CREAM)
	draw_line(Vector2(x, 142.0 - 19.0 * up), Vector2(x + w, 142.0 - 19.0 * up), Color(GOLD_DIM, 0.7), 1.2, true)
	draw_story_text(font_body, Vector2(x, 168.0 - 19.0 * up), w, String(cls.desc), 17, 23.0, 1.0, TEXT_CREAM, 34.0)

	var traits := [
		[DataScript.SUITS.get(cls.suit, DataScript.SUITS.wax).icon, say("Приём [R] · ") + String(cls.relic_name), cls.relic_desc],
		["oklad", "Действует всегда", cls.passive]
	]
	for i in traits.size():
		var y := (204.0 + i * 80.0) if touch else (216.0 + i * 72.0)
		_draw_medallion(Vector2(x + 26.0, y + 28.0), 24.0, traits[i][0])
		pen(font_title, Vector2(x + 64.0, y + (12.0 if touch else 15.0)), traits[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD_BRIGHT)
		draw_story_text(font_body, Vector2(x + 64.0, y + 36.0 + 3.0 * up), w - 64.0, String(traits[i][2]), 16, 20.0, 1.0, TEXT_CREAM, 28.0)

	if int(meta.get("runs", 0)) > 0:
		var kit_rec := Mastery.record(meta, cls.id)
		var kit := Mastery.kit(kit_rec)
		pen(font_body, Vector2(x + w - (154.0 if touch else 92.0) - wide(font_body, "Набор", 16).x, 50.0 if touch else 224.0), "Набор", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
		for k in 2:
			var kr := Rect2(x + w - 142.0 + k * 76.0, 14.0, 66.0, 60.0) if touch else Rect2(x + w - 84.0 + k * 42.0, 203.0, 38.0, 29.0)
			var can := k == 0 or Mastery.kit_open(kit_rec)
			var hov := register_btn("set_kit", kr, k)
			draw_nine_slice(tex_slot, kr, 60.0, 10.0, Color(1.35, 1.25, 1.1) if hov else Color.WHITE)
			if k == kit:
				draw_rect(kr.grow(-5.0), Color(CRIMSON, 0.85))
			draw_centered_text(font_title, kr.get_center() + Vector2(0, sit(24 if touch else 18)), ["I", "II"][k], 24 if touch else 18, GOLD_BRIGHT if k == kit else (TEXT_CREAM if can else Color(TEXT_MUTED, 0.5)))

	# The cards that set this pilgrim apart
	var cards := _signature_cards(cls)
	var csize := Vector2(112.0, 152.0) if touch else Vector2(98.0, 142.0)
	for i in cards.size():
		var cc := Vector2(x + 58.0 + i * 120.0, 442.0) if touch else Vector2(x + 52.0 + i * 108.0, 438.0)
		var hov := register_btn("inspect_card_obj", Rect2(cc - csize * 0.5, csize), cards[i])
		draw_physical_card(cards[i], cc - Vector2(0, 5 if hov else 0), csize, 0.0, Vector2.ONE, {"hovered": hov, "no_bookmark": true, "iznanka": false})
	var r_deck := Rect2(x + w - 118.0, 392.0, 130.0, 92.0) if touch else Rect2(x + w - 156.0, 392.0, 156.0, 92.0)
	var on_deck := register_btn("preview_starter", r_deck)
	draw_symbol("deck", Vector2(r_deck.get_center().x, 416.0), 17.0 if on_deck else 15.0)
	draw_centered_text(font_title, Vector2(r_deck.get_center().x, 456.0), "Вся колода", 18, GOLD_BRIGHT if on_deck else TEXT_CREAM)
	draw_centered_text(font_body, Vector2(r_deck.get_center().x, 477.0), "10 карт", 16, TEXT_MUTED)

	var laws := ["Обычный поход", "враги крепче", "враги бьют больнее, каждый 3-й ход −1 Свет", "Как на уровне 2, плюс Фобия в колоде", "Как на уровне 3. У стражей и боссов щит, победы не лечат", "Как на уровне 4. Враги бьют сильнее, между актами вдвое меньше лечения"]
	if touch and int(meta.get("runs", 0)) > 0: # one step at a time: six small squares are too close for a finger
		var less := Rect2(x, 525.0, 84.0, 54.0)
		var next_vow := Rect2(x + w - 92.0, 525.0, 84.0, 54.0)
		draw_clasp_button(less, "−", false, chosen_vow > 0, register_btn("set_vow", less, chosen_vow - 1), 44)
		draw_clasp_button(next_vow, "+", false, chosen_vow < 5, register_btn("set_vow", next_vow, chosen_vow + 1), 44)
		draw_fit_text(font_title, Vector2(x + 151.0, 545.0), "Сложность", 16, 116.0, GOLD)
		draw_centered_text(font_title, Vector2(x + 151.0, 572.0), str(chosen_vow), 24, GOLD_BRIGHT)
		draw_wrapped_centered(font_body, Rect2(x + 214.0, 527.0, w - 314.0, 48.0), laws[chosen_vow], 15, TEXT_CREAM, 18.0)
	elif int(meta.get("runs", 0)) > 0:
		pen(font_title, Vector2(x, 543.0), "Сложность", HORIZONTAL_ALIGNMENT_LEFT, 102.0, 19, GOLD_BRIGHT)
		for v in 6:
			var pr := Rect2(x + 112.0 + v * 42.0, 519.0, 38.0, 36.0)
			var hov := register_btn("set_vow", pr, v)
			draw_nine_slice(tex_slot, pr, 60.0, 10.0, Color(1.35, 1.25, 1.1) if hov else Color.WHITE)
			if v == chosen_vow:
				draw_rect(pr.grow(-5.0), Color(CRIMSON, 0.85))
			draw_centered_text(font_title, pr.get_center() + Vector2(0, sit(19)), str(v), 19, GOLD_BRIGHT if v == chosen_vow else TEXT_CREAM)
		pen(font_body, Vector2(x + 376.0, 543.0), ["обычный поход", "чуть труднее", "свеча тает", "и Фобия в колоде", "стражи со щитом", "меньше лечения"][chosen_vow], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT_CREAM)
		if chosen_vow > 0:
			pen(font_body, Vector2(x, 575.0), laws[chosen_vow], HORIZONTAL_ALIGNMENT_LEFT, w, 16, TEXT_MUTED)
	else:
		draw_story_text(font_body, Vector2(x, 543.0), w, "Выберите героя внизу слева. Нажмите на карту, чтобы узнать, как она работает.", 16, 21.0, 1.0, TEXT_MUTED)

	# Gifts: always show what a locked one gives and what it takes
	var rec := Mastery.record(meta, cls.id)
	var rank := Mastery.rank(int(rec.points))
	var gw := w / float(Mastery.GIFTS.size())
	for i in Mastery.GIFTS.size() if int(meta.get("runs", 0)) > 0 else 0:
		var gift: Dictionary = Mastery.GIFTS[i]
		var r := Rect2(x + gw * i, 587.0, gw - 8.0, 54.0) if touch else Rect2(x + gw * i, 586.0, gw - 8.0, 46.0)
		var open := rank >= i
		var hov := open and register_btn("choose_gift", r, i)
		var on := i == int(rec.gift)
		draw_board(r, on, hov, open)
		grow = 0.6 # two lines share a low plate
		var boon := "+1 энергии" if touch and i == 3 else String(gift.title)
		draw_fit_text(font_body, Vector2(r.get_center().x, r.position.y + 20.0 + 2.0 * up), boon, 15, r.size.x - 10.0, GOLD_BRIGHT if on else (TEXT_CREAM if open else Color(TEXT_MUTED, 0.7)))
		var state: String = "выбран" if on else ("можно взять" if open else "боёв %d из %d" % [int(rec.points), int(gift.at)])
		if touch and i == 3 and open:
			state = "в первом бою"
		draw_centered_text(font_body, Vector2(r.get_center().x, r.position.y + 37.0 + 7.0 * up), state, 14, GOLD if open else Color(TEXT_MUTED, 0.8))
		grow = 1.0

	var r_go := Rect2(x, 650.0 if touch else 646.0, w - 8.0, 60.0 if touch else 56.0)
	draw_clasp_button(r_go, "В поход · " + String(cls.name), true, true, register_btn("start_run", r_go), 22, "candle")

# The pilgrim on the choice screen with the kit picked for them
func _chosen_class() -> Dictionary:
	var id := String(DataScript.CLASSES[chosen_class_idx].id)
	return EngineScript.kit_class(id, Mastery.kit(Mastery.record(meta, id)))

# Up to four distinct cards of the starting deck beyond the common strike and ward
func _signature_cards(cls: Dictionary) -> Array:
	var key := "%s|%s" % [cls.id, cls.relic_name]
	if not signature_cache.has(key):
		var out := []
		if cls.stitch.size() == 2:
			out.append(sample_engine.stitch_cards(sample_engine.make_card(cls.stitch[0]), sample_engine.make_card(cls.stitch[1])))
		var seen := ["board_strike", "linen_ward"]
		for cid in cls.deck:
			if not seen.has(cid) and out.size() < 4:
				seen.append(cid)
				out.append(sample_engine.make_card(cid))
		signature_cache[key] = out
	return signature_cache[key]

# The card a starting gift changes, already in its improved form
func _gift_card(fx: Dictionary) -> Dictionary:
	var key := str(fx)
	if gift_cards.has(key):
		return gift_cards[key]
	var card := {}
	var bonus := int(fx.get("bonus", 0))
	if fx.has("buff_chimera"):
		for c in s.deck:
			if c.stitched:
				card = c.duplicate(true)
				card.permBonus = int(card.permBonus) + int(fx.buff_chimera)
				break
	elif fx.has("add_card"):
		card = sample_engine.make_card(fx.add_card, "", bonus)
	elif fx.has("buff_card"):
		card = sample_engine.make_card(fx.buff_card, "", bonus)
	elif fx.has("seal_card"):
		card = sample_engine.make_card(fx.seal_card, fx.seal)
	gift_cards[key] = card
	return card

func _draw_medallion(c: Vector2, r: float, icon: String, label := "", lit := false) -> void:
	draw_circle(c + Vector2(1, 4), r + 2.0, Color(0, 0, 0, 0.7))
	draw_circle(c, r, Color("3a2618") if lit else Color("21170f"))
	draw_arc(c, r, 0, TAU, 40, GOLD_BRIGHT if lit else GOLD, 1.8, true)
	draw_arc(c, r - 4.0, 0, TAU, 40, Color(GOLD_DIM, 0.6), 1.0, true)
	if label != "":
		draw_centered_text(font_title, c + Vector2(0, 7), label, 19, GOLD_BRIGHT)
	else:
		draw_symbol(icon, c, r * 0.56)

# One pickable option: painted card or medallion on the left, words on the right
func _draw_choice_tile(r: Rect2, title: String, effect: String, note: String, hov: bool, look := {}) -> void:
	var can := bool(look.get("can", true))
	var card: Dictionary = look.get("card", {})
	draw_board(r, hov and can, false, can)

	var tx := r.position.x + 92.0
	if not card.is_empty():
		var ch := r.size.y + 6.0
		var cs := Vector2(ch * 0.69, ch)
		tx = r.position.x + cs.x + 44.0
		draw_physical_card(card, Vector2(r.position.x + 20.0 + cs.x * 0.5, r.get_center().y - (5.0 if hov else 0.0)), cs, 0.0 if hov else -0.04, Vector2.ONE, {"hovered": hov, "no_bookmark": true, "iznanka": false})
	else:
		_draw_medallion(Vector2(r.position.x + 48.0, r.get_center().y), minf(30.0, r.size.y * 0.38), String(look.get("icon", "oklad")), String(look.get("label", "")), hov)
	var tw := r.end.x - tx - 14.0
	var said_blocks := sentence_blocks(effect)
	var was := grow
	while touch and grow > 0.0 and _lay_blocks(Rect2(0, 0, tw, 0), said_blocks, 16, 1.0, GOLD, false, not can, true) > 1.0:
		grow = maxf(0.0, grow - 0.2)
	var ty := r.position.y + (36.0 if note != "" else r.size.y * 0.5 - 7.0)
	if note == "" and touch: # a second line lifts the title
		ty -= _lay_blocks(Rect2(0, 0, tw, 0), said_blocks, 16, 20.0, GOLD, false, not can, true) * 0.6
	pen(font_title, Vector2(tx + 1, ty + 2), title, HORIZONTAL_ALIGNMENT_LEFT, tw, 22 if note != "" else 20, Color(0, 0, 0, 0.9))
	pen(font_title, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, tw, 22 if note != "" else 20, (GOLD_BRIGHT if hov else TEXT_CREAM) if can else Color(TEXT_MUTED, 0.6))
	var y := draw_blocks(Rect2(tx, ty + 25.0, tw, 0), said_blocks, 16, 20.0, GOLD if can else Color(TEXT_MUTED, 0.6), false, not can)
	grow = was
	if note != "":
		draw_story_text(font_body, Vector2(tx, y + 25.0), tw, note, 15, 19.0, 1.0, TEXT_MUTED, maxf(1.0, r.end.y - 14.0 - y - 25.0))

# Medallion for an event choice: the odds if it is a gamble, otherwise its main effect
func _event_look(ch: Dictionary) -> Dictionary:
	var fx: Dictionary = ch.fx
	if fx.has("chance"):
		return {"label": "%d%%" % int(fx.chance)}
	for pair in [["temper_all", "sword"], ["lantern", "candle"], ["go_stitch", "thread"], ["echo", "thread"], ["oklad", "oklad"], ["seal", "oklad"], ["add_card", "deck"], ["purge_phobia", "eye"], ["base_light", "candle"], ["max_hp", "heart"], ["silver", "silver"], ["heal", "heart"], ["madness", "mirror"]]:
		if fx.has(pair[0]):
			return {"icon": pair[1]}
	return {}

func _vow_text(v: int) -> String:
	if v == 0:
		return "Сложность от 0 до 5. На уровне 0 правила обычные."
	var parts := ["враги +%d%% ОЗ" % roundi(float(eng.VOW_HP[v]) * 100.0)]
	var atk := int(eng.VOW_ATK[v])
	if atk > 0:
		var last := eng.vow_attack(v, 3)
		parts.append("удары врагов +%d" % atk if last == atk else "удары от +%d до +%d" % [atk, last])
	parts.append("Морок +%d" % (v * 4))
	if v >= 2:
		parts.append("каждый 3-й ход −1 Свет")
		parts.append("серебра 30")
	if v >= 3:
		parts.append("Фобия в колоде")
		parts.append("ваши ОЗ −5")
	if v >= 4:
		parts.append("стражи и боссы с %d щита" % eng.GUARD_WARD)
		parts.append("победы не лечат")
	return "Сложность %d · " % v + " · ".join(parts)

# ==================== 2B. UNIQUE CLASS INTRO & STARTING RPG VOW CHOICE (ALL 6 CLASSES!) ====================
func _draw_class_intro_screen() -> void:
	var cid := String(s.get("classId", "stitcher"))
	var intro: Dictionary = StoryScript.CLASS_INTROS.get(cid, StoryScript.CLASS_INTROS["stitcher"])
	var stage := int(s.get("introStage", 0))
	var by := size.y - 84.0

	var r_menu := Rect2(24.0, 14.0, 146.0, 56.0) if touch else Rect2(24.0, 18.0, 146.0, 40.0)
	draw_clasp_button(r_menu, "В меню", false, true, register_btn("goto_cover", r_menu), 16)

	if stage == 0:
		var col := _draw_story_page(String(intro.place), String(intro.title), String(intro.story_1) + "\n" + String(intro.story_2), "")
		var r_skip := Rect2(size.x - 256.0, 14.0, 232.0, 56.0) if touch else Rect2(size.x - 236.0, 18.0, 212.0, 40.0)
		draw_clasp_button(r_skip, "К выбору дара →", false, true, register_btn("skip_class_intro", r_skip), 15)
		var r_next := Rect2(col.end.x - 290.0, by, 290.0, 50.0)
		draw_clasp_button(r_next, "Шагнуть к порогу →", story_reveal >= 1.0, true, register_btn("advance_class_intro", r_next), 19, "candle")
		return

	var col := _draw_story_page(String(intro.place), String(intro.title), String(intro.prompt), "", 28.0)
	var choices: Array = intro.choices
	for i in choices.size():
		var ch: Dictionary = choices[i]
		var cr := Rect2(col.position.x, 262.0 + i * 178.0, col.size.x, 156.0)
		var hov := register_btn("pick_intro_choice", cr, i)
		var parts := tell(String(ch.label)).split(" · ", true, 1)
		var note := String(ch.desc)
		if ch.fx.has("seal"): # say what the seal does, not only its name
			var seal: Dictionary = DataScript.SEALS[ch.fx.seal]
			note = "%s: %s" % [seal.name, seal.desc]
		_draw_choice_tile(cr, parts[0], parts[1] if parts.size() > 1 else "", note, hov, {"card": _gift_card(ch.fx)})

	var r_back_st := Rect2(col.position.x, by, 180.0, 50.0)
	draw_clasp_button(r_back_st, "← К истории", false, true, register_btn("back_class_intro", r_back_st), 16)

# ==================== 2C. ACT II & ACT III STORY INTERLUDES ====================
func _draw_act_chapter_screen() -> void:
	var act_num := clampi(int(s.get("act", 2)), 2, 4)
	var ch_data: Dictionary = StoryScript.ACT_CHAPTERS.get(act_num, StoryScript.ACT_CHAPTERS[2])
	var col := _draw_story_page(String(ch_data.chapter), String(ch_data.title), String(ch_data.get("after", {}).get(eng.boss_of(s, act_num - 1), "")) + String(ch_data.text), String(ch_data.quote))
	var r_go := Rect2(col.end.x - 340.0, size.y - 84.0, 340.0, 50.0)
	draw_clasp_button(r_go, "Ступить на новый рубеж →", story_reveal >= 1.0, true, register_btn("leave_chapter", r_go), 19, "candle")

# The icon is broken: go home with the dawn, or step through it to the one who painted it
func _draw_crossroad() -> void:
	var col := _draw_story_page("Чёрная Икона расколота", "ЩЕЛЬ В КИОТЕ", StoryScript.CROSSROAD, "", 174.0)
	var ways := [
		["dawn", "Уйти к рассвету", "Поход окончен победой", "candle"],
		["deep", "Шагнуть за икону", "Акт IV, новые враги и Тот, Кто Писал. Победа уже ваша: даже гибель там её не отнимет", "eye"]
	]
	for i in ways.size():
		var r := Rect2(col.position.x, 430.0 + i * 116.0, col.size.x, 106.0 if touch else 96.0)
		_draw_choice_tile(r, ways[i][1], ways[i][2], "", register_btn("crossroad", r, ways[i][0]), {"icon": ways[i][3]})

# ==================== FLOATING DIEGETIC CORNER HUD ====================
func _draw_floating_hud(show_vitals := true) -> void:
	var bar_y := 6.0 if touch else 14.0
	var bar_h := 56.0 if touch else 40.0
	var r_menu := Rect2(18.0, bar_y, 132.0, bar_h)
	draw_clasp_button(r_menu, "В меню", false, true, register_btn("goto_cover", r_menu), 16)

	var r_deck := Rect2(158.0, bar_y, 146.0, bar_h)
	draw_clasp_button(r_deck, str(s.deck.size()) if touch else "Колода (%d)" % s.deck.size(), false, true, register_btn("open_run_deck", r_deck), 22 if touch else 16, "deck")

	if show_vitals:
		var v_scroll := Rect2(312.0, 14.0, 234.0, 40.0)
		draw_nine_slice(tex_banner_intent, v_scroll, 40.0, 20.0, Color(0.95, 0.9, 0.88, 0.92))
		draw_symbol("heart", Vector2(340.0, 34.0), 10.0)
		pen(font_title, Vector2(356.0, 40.0), "%d/%d" % [int(s.hp), int(s.maxHp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, TEXT_CREAM)
		draw_symbol("silver", Vector2(448.0, 34.0), 10.0)
		pen(font_title, Vector2(464.0, 40.0), str(int(s.silver)), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD_BRIGHT)

	oklad_hint = ""
	var start_ox := 570.0 if show_vitals else 326.0
	var ok_step := 46.0
	var ok_grow := 1.0
	if touch: # as large as the room before the turn or the act allows
		var till := size.x - 330.0 if show_vitals else size.x * 0.5 - 96.0
		ok_step = clampf((till - start_ox + 20.0) / maxi(1, s.oklads.size()), 46.0, 60.0)
		ok_grow = ok_step / 46.0
		start_ox += (ok_grow - 1.0) * 20.0
	for i in s.oklads.size():
		var ok: Dictionary = s.oklads[i]
		var mc := Vector2(start_ox + i * ok_step, 34.0)
		var m_rect := Rect2(mc - Vector2(20, 20) * ok_grow, Vector2(40, 40) * ok_grow)
		var hov := register_btn("toast_oklad", m_rect, ok)
		if hov:
			oklad_hint = "%s: %s" % [ok.name, _description(ok)]
		draw_circle(mc + Vector2(1, 3), 21.0 * ok_grow, Color(0, 0, 0, 0.72))
		draw_circle(mc, 20.0 * ok_grow, Color("241910"))
		draw_arc(mc, 20.0 * ok_grow, 0, TAU, 32, GOLD_BRIGHT if hov else GOLD, 1.6, true)
		draw_symbol(String(ok.id), mc, 13.5 * ok_grow)

	# Top-Right: Act Scroll, [? Устав] Tutorial/Rulebook Clasp & Sound Bell
	var act_r := Rect2(size.x - 330.0, 14.0, 120.0, 40.0)
	draw_intent_scroll(act_r, "Акт %d из 3" % int(s.act) if int(s.act) <= eng.LAST_ACT else "За иконой", "", "", false, 16)

	var r_help := Rect2(size.x - 204.0, bar_y, 124.0, bar_h)
	draw_clasp_button(r_help, "Помощь", false, true, register_btn("open_rulebook", r_help), 16)

	var r_snd := Rect2(size.x - 74.0, bar_y, 56.0, bar_h)
	draw_clasp_button(r_snd, "×" if snd.muted else "", false, true, register_btn("open_settings", r_snd), 38 if touch else 16, "" if snd.muted else "bell")

# ==================== 3. BIRCH-BARK SCROLL TRAIL MAP («РАСКЛАД СУДЬБЫ») ====================
func _map_spot(step: int, lane: int) -> Vector2:
	var steps := eng.map_steps(s)
	if step >= steps:
		return Vector2(size.x * 0.5 + 318.0, 306.0)
	var dx := minf(170.0, 504.0 / (steps - 1))
	var spread := 116.0
	var rows: Array = s.get("map", [])
	if int(s.get("act", 1)) > 2 and not rows.is_empty() and rows[step][1].is_empty(): # the walls close in
		spread = 74.0
	return Vector2(size.x * 0.5 - 80.0 + (step - (steps - 1) * 0.5) * dx, 306.0 + (lane - 1) * spread)

func _land_art(land: Dictionary) -> Array:
	if land.has("art_boss"): # the face from the lair painting, squared for a round frame
		var look := _foe_look({"id": land.art_boss}, Vector2.ZERO)
		var src: Rect2 = look.src
		var side := minf(src.size.x, src.size.y)
		return [look.tex, Rect2(src.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))]
	if land.has("art_event"):
		return [tex_events5, atlas_cell_rect(tex_events5, 3, 2, int(land.art_event[1]), int(land.art_event[2]), 0.05)]
	if land.has("art_foe"):
		return [tex_foes, atlas_cell_rect(tex_foes, 4, 3, land.art_foe.x, land.art_foe.y, 0.04)]
	if land.has("art_single"):
		if land.art_single == "shop": # the coins on the raven market log
			return [tex_events3, Rect2(Vector2(0.21, 0.765) * tex_events3.get_size(), Vector2(0.22, 0.22) * tex_events3.get_size())]
		return [tex_stitch, Rect2(Vector2.ZERO, tex_stitch.get_size())]
	return card_tex_and_rect(land.art_card)

func _foe_face(id: String) -> Array:
	var foe: Dictionary = DataScript.ENEMIES[id]
	var atlas := _foe_atlas(int(foe.get("sheet", 1)))
	return [atlas[0], atlas_cell_rect(atlas[0], atlas[1], atlas[2], foe.cell.x, foe.cell.y, 0.04)]

func _is_combo(from: Dictionary, to: Dictionary) -> bool:
	return String(from.get("tag", "")) != "" and String(from.get("tag", "")) == String(to.get("comboTag", ""))

# A dotted trail between two map stops; the scarlet one joins matching signs
func _draw_trail(a: Vector2, b: Vector2, state: String, combo: bool) -> void:
	var dir := (b - a).normalized()
	a += dir * 42.0
	b -= dir * (42.0 if b.x < size.x * 0.5 + 300.0 else 74.0)
	var col := Color("9a1f18") if combo else Color("3a2a1c")
	if state == "walked":
		draw_line(a, b, Color("5a120e"), 5.0, true)
		return
	col.a = 1.0 if state == "open" else 0.62
	var n := int(a.distance_to(b) / 9.0)
	for i in n + 1:
		draw_circle(a.lerp(b, float(i) / maxi(1, n)), 3.4 if state == "open" else 2.3, col)
	if combo:
		draw_centered_text(font_title, (a + b) * 0.5 + Vector2(0, 7), "✦", 22, CRIMSON_BRIGHT)

const ACT_ROADS := [
	"Тропа видна до самого босса. Алый путь ✦ даёт дар",
	"Два берега до самой переправы: верхний спокойнее, нижний опаснее и богаче",
	"Залы сходятся к вратам: там бой со стражем или исповедь",
	"За иконой всего три шага. Выбирайте каждый"
]

func _draw_fate_map() -> void:
	_draw_floating_hud(true)
	var act_titles := {1: "Чёрный Бор и Околица", 2: "Затопленный Посад", 3: "Собор Белого Безмолвия", 4: "Перевёрнутое Поморье"}
	var cx := size.x * 0.5
	draw_centered_text(font_title, Vector2(cx, 96.0), String(act_titles.get(int(s.act), "")), 28, GOLD_BRIGHT)
	var steps := eng.map_steps(s)
	var note := "Последняя схватка акта" if int(s.step) >= steps else String(ACT_ROADS[clampi(int(s.act), 1, 4) - 1])
	if String(s.get("omen", "")) != "" and (int(s.act) == 1 or int(s.step) > 0): # a new road is explained first
		var omen: Dictionary = DataScript.OMENS[s.omen]
		note = "Знамение «%s»: %s" % [omen.name, omen.desc]
	draw_fit_text(font_body, Vector2(cx, 122.0), note, 16, 930.0 if touch else 800.0, TEXT_CREAM)

	var choices: Array = s.landChoices
	var sel_idx := clampi(int(s.get("selectedLand", 0)), 0, maxi(0, choices.size() - 1))
	var step_now := int(s.step)
	var trail: Array = s.get("trail", [])
	var rows: Array = s.get("map", [])
	var prev_belt: Dictionary = s.pathBelt.back() if s.pathBelt.size() > 0 else {}
	var open := {}
	for i in choices.size():
		open[int(choices[i].get("lane", 1))] = i

	# Trails first, stops above them
	for step in rows.size():
		for lane in 3:
			if rows[step][lane].is_empty():
				continue
			var from := eng.land_tpl(rows[step][lane].id)
			var here := _map_spot(step, lane)
			var nexts: Array = rows[step][lane].next if step < steps - 1 else [1]
			var been: bool = step < trail.size() and int(trail[step]) == lane
			for nl in nexts:
				var last: bool = step == steps - 1
				var state := "far"
				if been and step + 1 < trail.size() and int(trail[step + 1]) == int(nl):
					state = "walked"
				elif been and step + 1 == step_now:
					state = "open"
				elif step < step_now:
					state = "past"
				if state != "past":
					_draw_trail(here, _map_spot(step + 1, int(nl)), state, not last and state != "walked" and _is_combo(from, eng.land_tpl(rows[step + 1][int(nl)].id)))

	# Lands that can still be reached from here stay bright, the rest fade
	var within := rows.map(func(_r): return [])
	for step in range(step_now, rows.size()):
		if step == step_now:
			within[step] = open.keys()
		else:
			for lane in within[step - 1]:
				for nl in rows[step - 1][int(lane)].next:
					within[step].append(int(nl))
	var shown: Dictionary = choices[sel_idx].duplicate() if not choices.is_empty() else {}
	if shown.has("lane"):
		shown.foes = eng.land_foes(s, step_now, int(shown.lane))
	var shown_open := true
	for step in rows.size():
		for lane in 3:
			if rows[step][lane].is_empty():
				continue
			var land := eng.land_tpl(rows[step][lane].id)
			var c := _map_spot(step, lane)
			var reach: bool = step == step_now and open.has(lane)
			var been: bool = step < trail.size() and int(trail[step]) == lane
			var hov := register_btn("select_land" if reach else "map_peek", Rect2(c - Vector2(46, 42), Vector2(92, 100)), open.get(lane, -1))
			var foes: Array = eng.land_foes(s, step, lane)
			land.foes = foes
			if hov:
				shown = land
				shown_open = reach
			var sel: bool = reach and int(open[lane]) == sel_idx
			var faded: bool = not been and not within[step].has(lane)
			var r := 40.0 if sel or (reach and hov) else (37.0 if reach else 32.0)
			if reach:
				draw_aureole(c, r + 12.0, Color(CRIMSON_BRIGHT if _is_combo(prev_belt, land) else GOLD_BRIGHT, 0.75 if sel else 0.35 + 0.2 * sin(clock * 3.0)), clock * 0.1)
			var art := _foe_face(foes[0]) if not foes.is_empty() else _land_art(land)
			draw_circle(c, r + 3.0, Color("1a120c"))
			draw_circle_painting(art[0], art[1], c, r, GOLD_BRIGHT if reach or hov else GOLD_DIM)
			if not reach:
				draw_circle(c, r, Color(0.06, 0.04, 0.03, 0.62 if faded else (0.45 if been else 0.18)))
			for fi in range(1, foes.size()): # the rest of the company, small, along the lower edge
				var mate := _foe_face(foes[fi])
				var at := c + Vector2.from_angle(PI * (0.80 if fi == 1 else 0.20)) * r
				draw_circle(at, 17.0, Color("1a120c"))
				draw_circle_painting(mate[0], mate[1], at, 15.0, GOLD_BRIGHT if reach or hov else GOLD_DIM)
				if faded or been:
					draw_circle(at, 15.0, Color(0.06, 0.04, 0.03, 0.6))
			var sign_at := c + Vector2(r * 0.76, -r * 0.70)
			draw_circle(sign_at, 12.0, Color("1d140d"))
			draw_arc(sign_at, 12.0, 0, TAU, 24, GOLD_DIM if faded else GOLD, 1.4, true)
			draw_symbol("thread" if land.tag == "blood" else ("eye" if land.tag == "dark" else "candle"), sign_at, 7.5)
			var ink := Color("1a110a")
			if reach:
				var tag_r := Rect2(c.x - 58.0, c.y + r + 3.0, 116.0, 24.0)
				draw_nine_slice(tex_banner_intent, tag_r, 40.0, 12.0)
				draw_centered_text(font_title, Vector2(c.x, c.y + r + 21.0), String(land.short), 16, GOLD_BRIGHT if sel else TEXT_CREAM)
			else:
				ink.a = 0.74 if faded else 0.98
				pen(font_title, Vector2(c.x - 60.0, c.y + r + 28.0), String(land.short), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 18, Color(0.95, 0.87, 0.74, 0.36 if faded else 0.52))
				pen(font_title, Vector2(c.x - 60.0, c.y + r + 27.0), String(land.short), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 18, ink)

	var boss := eng.boss_land(s)
	var bc := _map_spot(steps, 1)
	var at_boss: bool = step_now >= steps
	var b_hov := register_btn("select_land" if at_boss else "map_peek", Rect2(bc - Vector2(72, 72), Vector2(144, 180)), 0 if at_boss else -1)
	if b_hov:
		shown = boss
		shown_open = at_boss
	draw_aureole(bc, 88.0, Color(CRIMSON_BRIGHT, 0.75 if at_boss else 0.4), -clock * 0.06)
	draw_circle(bc, 70.0, Color("1a120c"))
	var b_art := _land_art(boss)
	draw_circle_painting(b_art[0], b_art[1], bc, 66.0, GOLD_BRIGHT if at_boss or b_hov else CRIMSON_BRIGHT)
	draw_nine_slice(tex_banner_intent, Rect2(bc.x - 92.0, bc.y + 74.0, 184.0, 34.0), 40.0, 16.0)
	draw_centered_text(font_title, Vector2(bc.x, bc.y + 97.0), String(boss.short), 18, GOLD_BRIGHT)

	# The pilgrim stands where the last step ended
	var cls: Dictionary = DataScript.CLASSES[0]
	for hero in DataScript.CLASSES:
		if hero.id == s.classId:
			cls = hero
	var stand := Vector2(size.x * 0.5 - 420.0, 306.0) if trail.is_empty() else _map_spot(trail.size() - 1, int(trail.back()))
	draw_circle_painting(tex_heroes, atlas_cell_rect(tex_heroes, 3, 2, cls.cell.x, cls.cell.y, 0.05), stand, 27.0, GOLD_BRIGHT)

	if shown.is_empty():
		return
	if s.get("tutorial", false) and String(s.get("tutStep", "")) == "fate_intro":
		shown = {} # the lesson takes this place
	var combo := shown_open and _is_combo(prev_belt, shown)
	var panel := Rect2(cx - 460.0, 534.0, 920.0, 96.0) if touch else Rect2(cx - 420.0, 550.0, 840.0, 78.0)
	if not shown.is_empty():
		draw_board(panel)
		var entry: Dictionary = catalogue.get(shown.id, shown)
		var about := eng.land_description(s, entry)
		if not shown.get("foes", []).is_empty(): # who waits matters more than how the place looks
			about = "%s. %s" % [eng.foe_names(shown.foes), tell(about).substr(maxi(0, tell(about).find("Reward" if lang == "en" else "Награда")))]
		var has_combo := entry.has("comboText")
		var desc_r := Rect2(panel.position + Vector2(22.0 if touch else 18.0, 8.0 if touch else 7.0), Vector2(panel.size.x - (44.0 if touch else 36.0), (50.0 if touch else 42.0) if has_combo else panel.size.y - (16.0 if touch else 14.0)))
		draw_wrapped_centered(font_body, desc_r, String(shown.name) + " · " + about, 17, TEXT_CREAM, 20.0)
		if has_combo:
			draw_fit_text(font_body, Vector2(cx, panel.end.y - (14.0 if touch else 12.0)), "✦ " + String(entry.comboText), 15 if touch else 16, panel.size.x - 44.0, Color("ffb3a6") if combo else TEXT_MUTED)
	var go_r := Rect2(cx - 190.0, 640.0, 380.0, 54.0) if touch else Rect2(cx - 175.0, 638.0, 350.0, 52.0)
	draw_clasp_button(go_r, "Ступить · " + String(choices[sel_idx].name), true, true, register_btn("enter_land", go_r, sel_idx), 20 if String(choices[sel_idx].name).length() < 20 else 17)

# ==================== 4. DIEGETIC BATTLE STAGE IN THE SKETE ====================
# Portrait of a foe on the battle stage: bosses get a wide painted icon of their own
func _foe_look(foe: Dictionary, sc: Vector2) -> Dictionary:
	if StoryScript.BOSS_OMENS.has(String(foe.get("id", ""))):
		var scene := String(foe.id)
		if not story_tex.has(scene):
			story_tex[scene] = load("res://art/story/%s.jpg" % scene)
		var tex: Texture2D = story_tex[scene]
		var face: Rect2 = StoryScript.BOSS_OMENS[scene].face
		return {"tex": tex, "src": Rect2(face.position * tex.get_size(), face.size * tex.get_size()), "rect": Rect2(sc.x - 160, 64, 320, 196), "bend": 0.30, "boss": true}
	var atlas := _foe_atlas(int(foe.get("sheet", 1)))
	return {"tex": atlas[0], "src": atlas_cell_rect(atlas[0], atlas[1], atlas[2], foe.cell.x, foe.cell.y, 0.04), "rect": Rect2(sc - Vector2(90, 84), Vector2(180, 168)), "bend": 0.42, "boss": false}

# Lair of the boss: who waits, what they do and how to hold out
func _draw_boss_page() -> void:
	var omen: Dictionary = StoryScript.BOSS_OMENS[boss_page]
	var col := _draw_story_page("Босс акта %d" % int(s.act) if int(s.act) <= eng.LAST_ACT else "За Чёрной Иконой", String(omen.name).to_upper(), String(omen.text), String(omen.quote), 0.0, 420.0)
	var show := smoothstep(0.75, 1.0, story_reveal)
	if show > 0.0:
		for i in omen.rules.size():
			var y: float = 454.0 + i * 84.0
			_draw_medallion(Vector2(col.position.x + 24.0, y + 14.0), 21.0, String(omen.rules[i][0]))
			draw_story_text(font_body, Vector2(col.position.x + 60.0, y + 8.0), col.size.x - 60.0, String(omen.rules[i][1]), 16, 21.0, show, TEXT_CREAM, 53.0)
	var r_go := Rect2(col.end.x - 300.0, size.y - 84.0, 300.0, 54.0)
	draw_clasp_button(r_go, "Принять бой", story_reveal >= 1.0, true, register_btn("face_boss", r_go), 21, "sword")

func _draw_phase_banner() -> void:
	var t := (clock - phase_time) / 2.4
	if t < 0.0 or t >= 1.0 or s.get("battle", {}).is_empty():
		return
	var a := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.75, 1.0, t))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.0, 0.0, 0.45 * a))
	var y := size.y * 0.5 - 12.0
	draw_rect(Rect2(0, y - 62.0, size.x, 116.0), Color(0.02, 0.0, 0.0, 0.88 * a))
	for edge in [y - 62.0, y + 54.0]:
		draw_line(Vector2(0, edge), Vector2(size.x, edge), Color(CRIMSON_BRIGHT, a), 2.0)
	draw_centered_text(font_title, Vector2(size.x * 0.5, y), "ВТОРАЯ ФАЗА", 44, Color(GOLD_BRIGHT, a))
	draw_centered_text(font_body, Vector2(size.x * 0.5, y + 34.0), String(StoryScript.BOSS_OMENS.get(phase_boss, {}).get("break", "")), 18, Color(TEXT_CREAM, a))

# Scarlet cracks over a boss icon broken at half health
func _draw_cracks(r: Rect2) -> void:
	var glow := 0.75 + 0.25 * sin(clock * 3.3)
	var hub := r.position + r.size * Vector2(0.62, 0.30)
	for i in 6:
		var ang := i * 1.05 + 0.4
		var p := hub
		for k in 4:
			var q := p + Vector2.from_angle(ang + sin(i * 7.3 + k * 2.9) * 0.55) * (15.0 + 5.0 * ((i + k) % 3))
			if not r.grow(-10.0).has_point(q):
				break
			draw_line(p, q, Color(0.05, 0.0, 0.0, 0.9), 5.0 - k, true)
			draw_line(p, q, Color(CRIMSON_BRIGHT, glow), 2.2 - k * 0.4, true)
			p = q

func _attack_snapshot() -> Array:
	var result := []
	var centers := _slot_centers(s.battle)
	for slot in eng.living_slots(s.battle):
		var foe: Dictionary = s.battle.zones[slot]
		result.append({"slot": slot, "pos": centers[slot], "hp": int(foe.hp), "ward": int(foe.ward),
			"look": _foe_look(foe, centers[slot])})
	return result

func _show_impacts(snapshot: Array) -> void:
	if s.screen == "defeat":
		return
	if not s.battle.is_empty() and eng.living_slots(s.battle).size() < snapshot.size():
		slide_start = clock
		slide_from.clear()
		for hit in snapshot:
			slide_from[hit.slot] = hit.pos.x
	for hit in snapshot:
		var foe: Dictionary = {} if s.battle.is_empty() else s.battle.zones[hit.slot]
		var loss := int(hit.hp) - int(foe.get("hp", 0))
		var absorbed := int(hit.ward) - int(foe.get("ward", 0))
		if loss <= 0 and absorbed <= 0:
			continue
		hit.dead = foe.is_empty()
		hit.start = clock
		hit.col = CRIMSON_BRIGHT if loss > 0 else FROST
		fx_hits.append(hit)
		var label := "−%d" % loss if loss > 0 else "−%d щита" % absorbed
		motion.spawn_float(hit.pos - Vector2(0, 20), label, hit.col)

func _draw_impacts() -> void:
	for hit in fx_hits:
		var t := minf(1, (clock - hit.start) / (0.68 if hit.dead else 0.38))
		var origin: Vector2 = hit.pos
		if hit.dead:
			# Split the actual portrait into painted shards, keeping the original UVs.
			var tex: Texture2D = hit.look.tex
			var src: Rect2 = hit.look.src
			var frame: Rect2 = hit.look.rect
			var outline := arch_poly(frame, hit.look.bend)
			for i in outline.size():
				var a := outline[i]
				var b := outline[(i + 1) % outline.size()]
				var drift := ((a+b)*0.5 - origin).normalized() * (42 + i%5 * 10) * t
				drift.y += 145*t*t - 46*t
				var pts := PackedVector2Array()
				var uv := PackedVector2Array()
				for p in [origin, a, b]:
					pts.append(origin + (p-origin).rotated((i%3 - 1)*t*0.52) + drift)
					uv.append(cover_uv_for_point(p, frame, src, tex.get_size()))
				draw_colored_polygon(pts, Color(1.0, 0.92, 0.82, 1.0-t), uv, tex)
		var u := minf(1, t * 1.8)
		var blade := Vector2(84, -67)
		var start := origin + blade * (2*u*u - 1)
		var end := origin + blade * (1 - 2*pow(1-u, 3))
		draw_line(start, end, Color(hit.col, 1-u), 12, true)
		draw_line(start, end, Color(GOLD_BRIGHT, 1-u), 3, true)
		for j in 17:
			var dir := Vector2.from_angle(j * 2.4)
			var pos := origin + dir * (40 + 16*(j%6)) * (1-pow(1-t, 2)) + Vector2(0, 86*t*t)
			draw_line(pos, pos - dir * (11-10*t), Color(GOLD_BRIGHT if j%2 else hit.col, 1-t), 2.4, true)

# The first touch hurries the needle, the next one puts the finished card away
func _skip_sewing() -> void:
	if clock - sew_time < SEW_TIME:
		sew_time = clock - SEW_TIME
	else:
		sew_card = {}
		snd.play("card")

func _draw_sewing() -> void:
	var age := clock - sew_time
	var t := clampf(age / SEW_TIME, 0.0, 1.0)
	var shown := smoothstep(SEW_TIME, SEW_TIME + 0.4, age) # the Reverse comes out from behind the Face
	var c := size * 0.5 - Vector2(0, 26)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.018, 0.012, 0.88 + 0.06 * shown))
	var zoom := 1.0 + 0.07 * sin(t * PI)
	var aside := Vector2(140.0 * shown, 0)
	draw_aureole(c, 205 * zoom, Color(GOLD, 0.45), age * 0.45)
	if shown > 0.0:
		draw_physical_card(sew_card, c + aside, Vector2(230, 340), 0.0, Vector2.ONE, {"no_bookmark": true, "iznanka": true})
	draw_physical_card(sew_card, c - aside, Vector2(230, 340), 0.0, Vector2.ONE * zoom, {
		"no_bookmark": true, "iznanka": false, "sewing": smoothstep(0.06, 0.76, t)})
	draw_centered_text(font_title, c - Vector2(0, 220), "Красная Швейня" if shown <= 0.0 else "Карты сшиты", 32, GOLD_BRIGHT)
	draw_centered_text(font_title, c + Vector2(0, 218), sew_card.knot.name, 24, TEXT_CREAM)
	if shown > 0.0:
		draw_fit_text(font_body, c + Vector2(0, 254), String(sew_card.knot.desc), 18, size.x - 120.0, Color(GOLD, shown))
		draw_fit_text(font_body, c + Vector2(0, 312), "Коснитесь, чтобы продолжить", 16, size.x - 120.0, Color(TEXT_MUTED, shown))

func _reset_combat_view() -> void:
	prediction_key = ""
	preview_flip = false
	selected_card_idx = -1
	hovered_card_idx = -1
	dragging_card = false
	target_enemy_slot = 0
	boss_page = ""
	boss_phase.clear()
	phase_time = -9.0
	land_touched = false
	flip_start = -1
	last_side = eng.is_iznanka(s)
	fx_hits.clear()
	slide_from.clear()
	enemy_rects.clear()
	hand_hitboxes.clear()
	motion.floats.clear()
	motion.lift.clear()

func _slot_centers(b: Dictionary) -> Array[Vector2]:
	var out: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var living := eng.living_slots(b)
	var gap := minf(318.0, (size.x - 414) / 3.0)
	for i in living.size():
		out[living[i]] = Vector2(size.x * 0.5 + (i - (living.size() - 1) * 0.5) * gap, 176)
	if living.size() == 2 and b.zones[living[0]].isBoss: # room for the wide icon
		out[living[0]].x -= 30.0
		out[living[1]].x += 34.0
	elif living.size() == 3 and b.zones[living[0]].isBoss:
		out[living[0]].x -= 40.0
	for slot in living:
		if slide_from.has(slot):
			out[slot].x = lerpf(slide_from[slot], out[slot].x, smoothstep(0.18, 0.55, clock - slide_start))
	return out

# The guided run introduces side controls one battle at a time.
func _lesson_stage() -> int:
	return int(s.get("tutSeen", {}).get("lessons", 4)) if s.get("tutorial", false) else 4

func _draw_deed(r: Rect2, title: String, effect: String, icon: String, primary: bool, can: bool, hov: bool) -> void:
	draw_clasp_button(r, "", primary, can, hov, 16)
	var cx := r.get_center().x
	title = tell(title)
	var halves := title.split(" ")
	if touch and effect == "" and halves.size() == 2 and wide(font_title, title, 17).x > r.size.x - 64.0:
		var ink := Color("7b7064") if not can else (GOLD_BRIGHT if hov else TEXT_CREAM)
		draw_symbol(icon, Vector2(r.position.x + 32.0, r.get_center().y), 11.0, Color.WHITE if can else Color(0.5, 0.5, 0.5))
		for h in 2:
			draw_fit_text(font_title, Vector2(cx + 12.0, r.get_center().y - 3.0 + h * 22.0), halves[h], 17, r.size.x - 64.0, ink)
		return
	if effect == "": # a small deed: the name alone, the note under the foes explains it on hover
		r.position.y += r.size.y * 0.5 - 16.0
	var off := Color("7b7064")
	var was := grow
	while touch and grow > 0.0 and wide(font_title, title, 17).x > r.size.x - 76.0:
		grow = maxf(0.0, grow - 0.2)
	var tw := wide(font_title, title, 17).x
	draw_symbol(icon, Vector2(cx - tw * 0.5 - 3.0, r.position.y + 16.0), 8.0, Color.WHITE if can else Color(0.5, 0.5, 0.5))
	draw_centered_text(font_title, Vector2(cx + 9.0, r.position.y + 22.0), title, 17, off if not can else (GOLD_BRIGHT if hov else TEXT_CREAM))
	grow = was
	if effect != "":
		draw_fit_text(font_body, Vector2(cx, r.position.y + 40.0), effect, 16, r.size.x - (44.0 if touch else 36.0), off if not can else GOLD)

func _combat_sides(b: Dictionary, idx: int) -> String:
	var hint := ""
	var stage := _lesson_stage()
	var x := size.x - 101
	var c := Vector2(101, 156)
	if _term_zone("candle", Rect2(14, 62, 174, 168)):
		hint = _term_hint("candle")
	draw_living_candle_prop(c, candle_vis_level, int(b.candle), flame_lean, clock, iznanka_blend, candle_particles)
	draw_centered_text(font_title, Vector2(c.x, 223), "Свет  %d / 5" % int(b.candle), 21, GOLD_BRIGHT)
	var deed_h := 62.0 if touch else 38.0
	var deed_y := 326.0 if touch else 280.0 # a wide gap: the lower ones cost health and light
	var snuff := Rect2(14, 236, 174, deed_h)
	var blood := Rect2(14, deed_y, 174, deed_h)
	var cool := int(b.turn) <= int(b.get("snuffUntil", 0))
	var can := eng.can_snuff(s)
	var over := stage >= 2 and register_btn("snuff_candle", snuff)
	if stage >= 2:
		_draw_deed(snuff, "Фитиль тлеет" if cool else "Притушить", "", "will", false, can and not preview_flip, over)
	if over:
		hint = "Перенесите 1 энергию со следующего хода на этот. Цена — 2 Света и +15 Морока. Повторить можно через ход."
		if not can:
			hint = "Свеча уже использована." if b.candleUsed else ("Дайте фитилю отдохнуть один ход." if cool else "Нужно потратить 2 Света.")
	over = stage >= 2 and register_btn("kindle_blood", blood)
	if stage >= 2:
		_draw_deed(blood, "Зажечь кровью", "", "heart", false, not preview_flip and not b.candleUsed and int(s.hp) > 3, over)
	if over:
		hint = "Отдать 3 ОЗ за 2 Света и снять 14 Морока. При 4–5 Света освещённые враги бьют на 2 слабее."

	var cls := EngineScript.kit_class(s.classId, int(s.get("kit", 0)))
	var base := size.y - 241
	var hero_pos := Vector2(c.x, base)
	for zone in [["hero", Rect2(48, base - 52, 106, 96)], ["hp", Rect2(10, base + 45, 182, 38)], ["ward", Rect2(22, base + 86, 158, 29)], ["will", Rect2(22, base + 116, 158, 31)]]:
		if _term_zone(zone[0], zone[1]):
			hint = _term_hint(zone[0])
	draw_circle_painting(tex_heroes, atlas_cell_rect(tex_heroes, 3, 2, cls.cell.x, cls.cell.y, 0.05), hero_pos, 48, GOLD_BRIGHT)
	draw_intent_scroll(Rect2(10, base + 45, 182, 38), "%d / %d ОЗ" % [int(s.hp), int(s.maxHp)], "heart", "", false, 18)
	draw_symbol("ward", Vector2(51, base + 101), 12)
	draw_fit_text(font_title, Vector2(119, base + 108), "Щит  %d" % int(b.ward), 18, 118.0, FROST)
	draw_symbol("will", Vector2(51, base + 131), 12)
	draw_fit_text(font_title, Vector2(119, base + 138), "Энергия  %d/%d" % [int(b.will), int(b.maxWill)], 20, 118.0, GOLD_BRIGHT)
	if int(b.nextWill) != 0:
		draw_fit_text(font_body, Vector2(101, base + 163), "Следующий ход  %+d" % int(b.nextWill), 16, 176.0, TEXT_CREAM)
	var rel := Rect2(10, size.y - 66, 182, 52)
	over = register_btn("use_relic", rel)
	_draw_deed(rel, String(cls.tool) + say(" [R]"), "уже в деле" if b.relicUsed else String(cls.deed), DataScript.SUITS[cls.suit].icon, not b.relicUsed, not b.relicUsed and not preview_flip, over)
	if over:
		hint = cls.relic_desc

	var iz := eng.is_iznanka(s)
	var bowl := Vector2(x, 132)
	for zone in [["madness", Rect2(x - 87, 72, 174, 135)], ["sides", Rect2(x - 87, 208, 174, 22)]]:
		if _term_zone(zone[0], zone[1]):
			hint = _term_hint(zone[0])
	draw_texture_rect(tex_prop_bowl, Rect2(bowl - Vector2(52, 52), Vector2(104, 104)), false, Color("ff9ba7") if iz else Color.WHITE)
	var col := Color("ffa2af") if iz else FROST
	draw_arc(bowl, 48, -PI * 0.5, -PI * 0.5 + TAU * float(s.madness) / 100, 48, col, 3, true)
	draw_centered_text(font_title, Vector2(x, 202), "Морок  %d" % int(s.madness), 21, col)
	gem(bowl + Vector2(0, 48), 4, col) # half of the ring: here the hand turns over
	var threshold := "Переворот при 50"
	if iz:
		threshold = "Припадок в конце хода!" if int(s.madness) + EngineScript.IZ_PULL >= 100 else "Удары +%d · Морок +%d" % [eng.iz_toll(s), EngineScript.IZ_PULL]
	elif int(s.madness) >= 35:
		threshold = "До переворота %d" % (50 - int(s.madness))
	draw_fit_text(font_body, Vector2(x, 224), threshold, 16, 176.0, col)
	var flip := Rect2(x - 87, 236, 174, deed_h)
	var show_flip := stage >= 3 or iz or preview_flip
	over = show_flip and register_btn("toggle_flip", flip)
	if show_flip:
		_draw_deed(flip, say("Вернуться [F]" if preview_flip else "Подсмотреть [F]"), "", "eye", preview_flip, true, over)
	if over:
		hint = "Осмотр другой стороны руки. Для розыгрыша вернитесь клавишей F или Esc."
	var bell := Rect2(x - 87, deed_y, 174, deed_h)
	over = stage >= 4 and register_btn("ring_bell", bell)
	if stage >= 4:
		_draw_deed(bell, "Серебро ×2" if b.bellWager else "Ставка", "", "bell", false, not b.bellWager and not preview_flip, over)
	if over:
		hint = "−1 Света. Врагам +22% ОЗ и +2 урона. За победу получите двойное серебро и печать."
	var seal := Vector2(x, size.y - 96)
	draw_wax_seal(seal, 54, "Конец", "хода", not preview_flip and replay.is_empty(), register_btn("end_turn", Rect2(seal - Vector2(55, 55), Vector2(110, 110))))
	draw_centered_text(font_body, seal + Vector2(0, 76), "Пробел", 16, TEXT_MUTED)

	if not replay.is_empty():
		var ry := size.y - 259
		draw_trim_divider(Vector2(x, ry - 32), 132, GOLD_DIM)
		draw_centered_text(font_title, Vector2(x, ry), "Ход врагов", 21, Color("ff9484"))
		draw_fit_text(font_body, Vector2(x, ry + 30), "Щелчок или Пробел", 16, 176.0, TEXT_CREAM)
		draw_centered_text(font_body, Vector2(x, ry + 51), "— пропустить", 16, TEXT_CREAM)
		return ""
	var after: bool = idx >= 0 and prediction.ok and not preview_flip
	var hidden := bool(prediction.hidden)
	var py := size.y - 259
	if _term_zone("forecast", Rect2(x - 87, py - 22, 174, 112)):
		hint = _term_hint("forecast")
	draw_trim_divider(Vector2(x, py - 32), 132, GOLD_DIM)
	draw_centered_text(font_title, Vector2(x, py), "С этой картой" if after else "Ответ врагов", 19, GOLD_BRIGHT)
	draw_centered_text(font_body, Vector2(x, py + 28), "Урон скрыт" if hidden else "Удар  %d" % int(prediction.incoming), 17, TEXT_CREAM)
	var hp := int(prediction.hp)
	var tint := FROST if hidden else (Color("ff9484") if hp < int(s.hp) else Color("bde3ad"))
	draw_centered_text(font_title, Vector2(x, py + 60), "ОЗ  ?" if hidden else "ОЗ  %d → %d" % [int(s.hp), hp], 21, tint)
	if int(prediction.get("heart", 0)) > 0: # Ward that is not on the counter yet, so the sum would look wrong
		var gain := "+%d щита" % int(prediction.heart)
		draw_symbol("beeswax_heart", Vector2(x - 66 if touch else x - 55, py + (81 if touch else 78)), 10)
		draw_centered_text(font_body, Vector2(x + 10, py + (88 if touch else 83)), gain, 16, FROST)
		if hint == _term_hint("forecast"):
			hint = "Восковое сердце: в конце хода каждая единица энергии даст +%d щита, сейчас это %s." % [EngineScript.HEART_WARD, gain]
	return hint

const PLAY_ROOM := 192.0 # the right end of the board, kept for the button that plays the chosen card

func _battle_note(message: String, preview: bool, rules := [], aside := 0.0) -> void:
	var r := Rect2(204, size.y - 345, size.x - 408, 74)
	draw_board(r)
	r.size.x -= aside
	var title := "ТОЛЬКО ПРОСМОТР    ·    F или Esc — вернуться" if preview else ""
	if title != "":
		draw_fit_text(font_title, Vector2(r.get_center().x, r.position.y + 24), title, 18, r.size.x - 24.0, GOLD_BRIGHT)
		r.position.y += 25
		r.size.y -= 25
	if not rules.is_empty():
		var inner := r.grow_individual(-12, -6, -12, -6)
		if not preview and _lay_blocks(inner, rules, 17, 1.0, TEXT_CREAM, true, false, true) == 0.0:
			draw_fit_text(font_body, Vector2(r.get_center().x, r.end.y - 11.0), "Правая кнопка или глаз на карте — подробности", 15, inner.size.x, Color(TEXT_MUTED, 0.85))
			inner.size.y -= 24.0 if touch else 18.0
		draw_blocks(inner, rules, 17, 20.0, TEXT_CREAM)
		return
	message = tell(message)
	draw_wrapped_centered(font_body, r.grow(-12), message, 17 if message.length() < 165 else 15, TEXT_CREAM, 20.0 if message.length() < 165 else 18.0)

func _drag_center(center: Vector2) -> Vector2:
	if not dragging_card:
		return center
	return Vector2(clampf(lerpf(center.x, mouse_pos.x, 0.18), 281, size.x - 281), size.y - 143)

func _hand_width(count: int) -> float:
	return minf(200 if touch else 174, (size.x - 397) / maxf(1, count) - 6)

func _draw_battle_stage() -> void:
	var b: Dictionary = s.battle
	if b.is_empty():
		return
	_draw_floating_hud(false)
	var alive := eng.living_slots(b)
	if not alive.is_empty() and not alive.has(target_enemy_slot):
		target_enemy_slot = alive[0]
	var slot_centers := _slot_centers(b)
	var hcount: int = b.hand.size()
	var width := _hand_width(hcount)
	var csize := Vector2(width, 232)
	var poses: Array[Dictionary] = []
	hovered_card_idx = -1
	for i in hcount:
		var pose := motion.compute_fan_pose(i, hcount, b.hand[i].uid, size, csize, clock)
		poses.append(pose)
		# Use stable lanes when the lifted card grows over its neighbour.
		var lane := Rect2(pose.center.x - width * 0.5 - 2, size.y - 259, width + 4, 254)
		if overlay == "" and not dragging_card and lane.has_point(mouse_pos):
			hovered_card_idx = i
	var tip := hovered_card_idx if hovered_card_idx >= 0 else selected_card_idx
	if tip >= hcount or not replay.is_empty():
		tip = -1
	var probe := -1 if preview_flip else tip
	var key := "%d:%d" % [probe, target_enemy_slot]
	if not replay.is_empty():
		prediction_key = ""
		prediction = {"ok": false, "msg": "", "hidden": false, "incoming": 0, "heart": 0, "hp": int(s.hp), "foes": {}}
	elif prediction_key != key:
		prediction_key = key
		prediction = eng.forecast(s, probe, target_enemy_slot)
		if not prediction.ok:
			var reason: String = prediction.msg
			prediction = eng.forecast(s)
			prediction.ok = false
			prediction.msg = reason
	var aim_path := PackedVector2Array()
	# The aiming thread passes behind notes, portraits and damage forecasts.
	if selected_card_idx >= 0 and selected_card_idx < hcount and b.hand[selected_card_idx].target != "self":
		var start: Vector2 = _drag_center(poses[selected_card_idx].center) - Vector2(0, 76)
		var dest: Vector2 = mouse_pos if dragging_card else slot_centers[target_enemy_slot]
		var goal := -1 if dragging_card else target_enemy_slot
		for k in alive:
			if dragging_card and absf(mouse_pos.x - slot_centers[k].x) < (170 if b.zones[k].isBoss else 114) and mouse_pos.y > 62 and mouse_pos.y < 321:
				goal = k
		# Slack wool droops and sways; at a foe the needle bites the icon's outer edge and the thread pulls tight
		thread_slack = lerpf(thread_slack, 0.0 if goal >= 0 else 1.0, 0.16)
		var bend := (start + dest) * 0.5 + Vector2(sin(clock * 1.9) * 16.0, 86.0)
		if goal >= 0:
			var out := 1.0 if start.x > slot_centers[goal].x else -1.0
			dest = slot_centers[goal] + Vector2((130.0 if b.zones[goal].isBoss else 66.0) * out, 6.0)
			bend = dest + Vector2(92.0 * out, 112.0 + sin(clock * 31.0) * 1.2)
		needle_tip = dest if needle_tip == Vector2.INF else needle_tip.lerp(dest, 0.4)
		needle_dir = needle_dir.slerp((dest - bend).normalized(), 0.3).normalized()
		var eye := needle_tip - needle_dir * 97.0
		for i in 29:
			var u := i / 28.0
			aim_path.append(start.lerp(bend, u).lerp(bend.lerp(eye, u), u))
		if thread_slack < 0.5:
			draw_thread(aim_path, 9.0)
	else:
		thread_slack = 1.0
		needle_tip = Vector2.INF
	var hint := _combat_sides(b, tip)
	if oklad_hint != "":
		hint = oklad_hint
	if register_btn("open_term", Rect2(size.x * 0.5 - 84, 13, 184, 42), "turn"):
		hint = _term_hint("turn")
	draw_intent_scroll(Rect2(size.x * 0.5 - 84, 13, 184, 42), "Ход %d" % int(b.turn), "", "", false, 19)
	var linked: Array[Vector2] = []
	var trait_hint := ""
	for idx in alive:
		var foe: Dictionary = b.zones[idx]
		var sc: Vector2 = slot_centers[idx]
		var zlight := eng.get_zone_lighting(int(b.candle), idx)
		var look := _foe_look(foe, sc)
		var arch: Rect2 = look.rect
		var striking := idx == _striker()
		if striking: # the icon leans out at the player and falls back
			arch.position.y += 20.0 * sin(PI * clampf(float(replay.t) / BLOW_TIME, 0.0, 1.0))
			draw_aureole(sc, 109, Color(CRIMSON_BRIGHT, 0.8), clock * 0.3)
		var big: bool = look.boss
		var zone := Rect2(sc.x - 114, 62, 228, 249)
		if big:
			zone = Rect2(sc.x - 170, 58, 340, 256)
			if foe.phase2 and boss_phase.get(foe.uid) == false:
				phase_time = clock
				phase_boss = String(foe.id)
				shake_t = 1.0
				snd.play("bell")
			boss_phase[foe.uid] = bool(foe.phase2)
		enemy_rects[idx] = zone
		var over := register_btn("click_enemy", zone, idx)
		var target := idx == target_enemy_slot
		var enemy_rule := eng.trait_text(foe)
		if over and not dragging_card and selected_card_idx < 0:
			hint = (enemy_rule + " " if enemy_rule != "" else "") + "Нажмите: кто это и как с ним биться."
		if target:
			trait_hint = enemy_rule
		if foe.threaded:
			linked.append(sc + Vector2(0, 3))
		if zlight == "lit" and not big:
			draw_aureole(sc, 103, Color("f0be6255"), clock * 0.08)
		if target and not big:
			draw_aureole(sc, 109, Color("f3bb6fa0"), clock * 0.13)
		var tint := Color("adc3dc") if zlight == "dark" else Color.WHITE
		var edge := CRIMSON_BRIGHT if target and selected_card_idx >= 0 else (GOLD_BRIGHT if target or over else GOLD_DIM)
		if striking:
			edge = CRIMSON_BRIGHT
		draw_arched_painting(look.tex, look.src, arch, tint, CRIMSON_BRIGHT if big and foe.phase2 else edge, look.bend)
		if big and foe.phase2:
			_draw_cracks(arch)
		var light_name := ("Во тьме  +%d" % eng.dark_attack(s) if eng.dark_attack(s) > 0 else "Во тьме") if zlight == "dark" else ("Полумрак" if zlight == "dusk" else ("На свету  −2" if int(b.candle) >= 4 else "На свету"))
		if zlight != "dusk": # half-light changes nothing, so it is not announced
			draw_intent_scroll(Rect2(sc.x - 83, 64, 166, 31), light_name, "candle" if zlight == "lit" else "", "", zlight == "dark", 16)
		if target and alive.size() > 1:
			gem(Vector2(sc.x - 88, 79), 7, CRIMSON_BRIGHT)
		var hp_rect := Rect2(sc.x - (172 if big else 119), 239, 344 if big else 238, 35)
		draw_texture_rect(tex_stat_plate, hp_rect, false)
		var bar := hp_rect.grow(-5)
		bar.size.x *= float(foe.hp) / float(foe.maxHp)
		draw_rect(bar, Color("8c241b"))
		if big and not foe.phase2: # the notch where the second phase begins
			for y in [hp_rect.position.y + 7, hp_rect.end.y - 7]:
				gem(Vector2(sc.x, y), 5, GOLD_BRIGHT)
		var forecast: Dictionary = prediction.foes.get(idx, {})
		if probe >= 0 and prediction.ok and not forecast.is_empty():
			var loss := int(foe.hp) - int(forecast.hp)
			var absorbed := int(foe.ward) - int(forecast.ward)
			if loss > 0 or absorbed > 0:
				var portion := float(loss) / float(foe.hp) * bar.size.x
				draw_rect(Rect2(bar.end.x - portion, bar.position.y, portion, bar.size.y), Color("e27546"))
				var result := "−%d  →  %d ОЗ" % [loss, forecast.hp] if loss > 0 else "−%d щита" % absorbed
				if forecast.hp == 0:
					result = "−%d  ·  Гибель" % loss
				draw_intent_scroll(Rect2(sc.x - 92, 196, 184, 38), result, "", "", false, 18)
		var name := "%s  %d/%d" % [foe.name, int(foe.hp), int(foe.maxHp)]
		draw_on_plate(font_title, hp_rect, name, 20 if big else 18, TEXT_CREAM)
		var intent: Dictionary = replay.done[idx] if replay.get("done", {}).has(idx) else eng.enemy_intent(s, idx)
		if not replay.is_empty() and replay.done.has(idx): # the blow has been struck, nothing is hidden any more
			intent = intent.merged({"shrouded": false, "label": intent.name}, true)
		var ir := Rect2(sc.x - 131, 275, 262, 38)
		var effects: Array[String] = []
		if intent.shrouded:
			draw_intent_scroll(ir, "Действие скрыто", "", "", true, 16)
			if not b.peekUsed and replay.is_empty():
				var peek := Rect2(sc.x - 92, 310, 184, 38) if touch else Rect2(sc.x - 68, 314, 136, 31)
				draw_clasp_button(peek, "Светить", true, not preview_flip, register_btn("peek_foe", peek, idx), 16, "candle")
		else:
			var ic := "sword" if intent.dmg > 0 else ("ward" if intent.ward > 0 else "mirror")
			var val := maxi(int(intent.dmg), int(intent.ward) if intent.dmg == 0 else 0)
			draw_intent_scroll(ir, intent.label, ic, str(val) if val else "", false, 16 if String(intent.label).length() > 16 else 18)
			if intent.ward > 0 and intent.dmg > 0:
				effects.append("+%d щита" % int(intent.ward))
			if intent.mad:
				effects.append("%+d Морока" % int(intent.mad))
			if intent.light:
				effects.append("%+d Свет" % int(intent.light))
			if intent.phobia:
				effects.append("+Фобия")
			if not effects.is_empty():
				draw_fit_text(font_body, Vector2(sc.x, 332), "  ·  ".join(effects), 17, 264.0, GOLD_BRIGHT)
		var status := []
		for field in ["ward", "blight", "burn", "threaded", "daze"]:
			if foe[field]:
				status.append({"ic": "thread" if field == "threaded" else field, "val": str(int(foe[field]))})
		for n in status.size():
			var under_peek: bool = touch and intent.shrouded and not b.peekUsed
			var chip := Vector2(minf(64.0, 256.0 / status.size()), 26 if under_peek else 32) if touch else Vector2(50, 24)
			var pos := Vector2(sc.x + (n - (status.size() - 1) * 0.5) * (chip.x + 2.0), 361 if under_peek else 357)
			var plate := Rect2(pos - chip * 0.5, chip)
			draw_texture_rect(tex_stat_plate, plate, false)
			draw_symbol(status[n].ic, pos - Vector2(chip.x * 0.22, 0), 10 if touch else 8)
			draw_fit_text(font_body, pos + Vector2(chip.x * 0.17, sit(16)), status[n].val, 16, chip.x * 0.51, TEXT_CREAM)
			if register_btn("open_term", plate, status[n].ic):
				hint = FOE_STATUS[status[n].ic]
	if not aim_path.is_empty() and thread_slack < 0.5:
		draw_needle(needle_tip, needle_dir)
	for i in range(1, linked.size()):
		var path := PackedVector2Array()
		for j in 21:
			var u := j / 20.0
			path.append(linked[i-1].lerp(linked[i], u) + Vector2(0, sin(PI*u) * (22 + 2*sin(clock*4))))
		draw_thread(path, 8.0)
	var note := hint
	var note_rules := []
	if preview_flip and tip < 0:
		note = "Наведите на карту для описания или нажмите, чтобы сравнить обе стороны."
	if tip >= 0 and (hint == "" or preview_flip):
		var card: Dictionary = b.hand[tip]
		var disp: Dictionary = card.disguise if not card.disguise.is_empty() else card
		var iz: bool = (eng.is_iznanka(s) != preview_flip) and not disp.isPhobia
		note_rules = [lead_block(String((disp.reverse if iz else disp.face).name) + ":")] + _rule_blocks(disp, iz, true)
		if not prediction.ok:
			note_rules.push_front(lead_block(prediction.msg))
			note_rules[1].sep = "   "
	var idle := note == "" and note_rules.is_empty() and replay.is_empty()
	if idle:
		var chief: bool = b.zones[target_enemy_slot].get("isBoss", false)
		note = trait_hint if trait_hint != "" and (chief or int(b.turn) == 1) else String(b.log)
		if note != idle_note:
			idle_note = note
			idle_since = clock
		idle_fade = 1.0 if chief else 1.0 - smoothstep(IDLE_NOTE_TIME, IDLE_NOTE_TIME + 1.2, clock - idle_since)
	if not replay.is_empty():
		note = String(replay.note)
		note_rules = []
	battle_lesson_open = replay.is_empty() and _lesson_visible() and tip < 0 and hint == "" and not preview_flip
	if not battle_lesson_open:
		if dragging_card and tip >= 0:
			var aimed: bool = enemy_rects.has(target_enemy_slot) and enemy_rects[target_enemy_slot].has_point(mouse_pos)
			var cue := say("Отпустите на цели" if aimed else "Наведите на врага")
			if b.hand[tip].target == "self":
				cue = say("Отпустите над рукой")
			note += "   ·   " + cue
			note_rules.append({"icon": "", "text": cue, "sep": "  ·  "})
		if idle and not dragging_card:
			draw_wrapped_centered(font_body, Rect2(216, size.y - 333, size.x - 432, 50), note, 17, Color(TEXT_CREAM, idle_fade), 20.0)
		elif not _holding_card():
			_battle_note(note, preview_flip, note_rules, PLAY_ROOM if _self_chosen() else 0.0)
	if _self_chosen() and not dragging_card and not _holding_card():
		var r_play := Rect2(size.x - 204.0 - PLAY_ROOM, size.y - 337.0, PLAY_ROOM - 12.0, 58.0)
		draw_clasp_button(r_play, "Сыграть", true, prediction.ok or tip != selected_card_idx, register_btn("play_chosen", r_play), 19)
	if not aim_path.is_empty() and thread_slack >= 0.5: # still searching: over the note, under the hand
		draw_thread(aim_path, 9.0)
		draw_needle(needle_tip, needle_dir)
	for i in hcount:
		if i != tip:
			_draw_hand_slot(i, poses[i], csize, false)
	if tip >= 0:
		_draw_hand_slot(tip, poses[tip], csize, true)
		if _holding_card():
			_draw_held_card(b.hand[tip], poses[tip].center, csize, probe >= 0)

# A card that needs no target is only chosen by a tap; the button plays it
func _self_chosen() -> bool:
	return selected_card_idx >= 0 and selected_card_idx < s.battle.hand.size() and s.battle.hand[selected_card_idx].target == "self" and not preview_flip and replay.is_empty()

# A finger resting on a card of the hand: letting go plays nothing
func _holding_card() -> bool:
	return touch and hovered_card_idx >= 0 and finger_at != Vector2.INF and not finger_slid and overlay == "" and replay.is_empty() and clock - finger_time >= HOLD_TIME

# The held card comes up above the finger, with every effect in plain words and its outcome.
# It hides the foes for a moment, so the outcome is written out.
func _draw_held_card(card: Dictionary, from: Vector2, csize: Vector2, foretold: bool) -> void:
	if not held_felt:
		held_felt = true
		_buzz(0)
	var disp: Dictionary = card.disguise if not card.get("disguise", {}).is_empty() else card
	var iz: bool = (eng.is_iznanka(s) != preview_flip) and not disp.isPhobia
	var rows := _held_rows(disp, iz)
	var r := Rect2(200.0, 58.0, size.x - 400.0, 388.0) # all the room between the side columns, so no foe is cut in half
	plaque(r)
	var at_left := from.x <= r.get_center().x
	var full := Vector2(230.0, 336.0)
	var rest := Vector2(r.position.x + 142.0 if at_left else r.end.x - 142.0, r.get_center().y)
	var x := r.position.x + (278.0 if at_left else 28.0)
	var tw := r.size.x - 306.0
	var foot: Array = [] # what becomes of each foe: [name, words]
	if not prediction.ok:
		foot = [["", String(prediction.msg)]]
	elif foretold:
		foot = _foretold()
	var top := r.position.y + 58.0
	var fit := _lay_held(rows, r.size.x, not foot.is_empty())
	var pictured: bool = fit.pictured
	var bottom: float = top + fit.room
	if not pictured:
		x = r.position.x + 28.0
		tw = r.size.x - 56.0
	pen(font_title, Vector2(x, r.position.y + 42.0), String((disp.reverse if iz else disp.face).name), HORIZONTAL_ALIGNMENT_LEFT, tw, 24, Color("ff9caa") if iz else GOLD_BRIGHT)
	var was := grow
	grow = fit.grow
	for c in fit.cols.size():
		var col: Array = fit.cols[c]
		var left: float = x + c * (fit.width + 24.0)
		var gap := clampf((bottom - top - _sum(fit.tall[c])) / maxi(1, col.size()), 2.0, 14.0)
		var y := top
		for i in col.size():
			var row: Array = col[i]
			draw_symbol(row[0], Vector2(left + 13.0, y + big(18) * 0.6), 11.0)
			var end := draw_story_text(font_body, Vector2(left + 36.0, y + big(18) * 0.92), fit.width - 36.0, row[1], 18, 20.7, 1.0, EFFECT_COLS.get(row[0], TEXT_CREAM))
			if row[2] != "":
				draw_story_text(font_body, Vector2(left + 36.0, end + big(15) * 1.15), fit.width - 36.0, row[2], 15, 17.25, 1.0, TEXT_CREAM)
			y += fit.tall[c][i] + gap
	grow = was
	if not foot.is_empty():
		draw_line(Vector2(x, bottom + 6.0), Vector2(x + tw, bottom + 6.0), Color(GOLD_DIM, 0.6), 1.0)
	for n in foot.size():
		var col_w := tw / foot.size()
		var mid := Vector2(x + col_w * (n + 0.5), r.end.y - 50.0)
		if not pictured: # one line
			draw_fit_text(font_title, Vector2(mid.x, r.end.y - 18.0), (tell(foot[n][0]) + "  " + tell(foot[n][1])).strip_edges(), 17, col_w - 12.0, GOLD_BRIGHT)
		elif foot[n][0] == "":
			draw_fit_text(font_body, mid + Vector2(0, 14.0), foot[n][1], 18, col_w, Color("ff9484"))
		else:
			draw_fit_text(font_body, mid, foot[n][0], 15, col_w - 12.0, TEXT_CREAM)
			draw_fit_text(font_title, mid + Vector2(0, 28.0), foot[n][1], 19, col_w - 12.0, GOLD_BRIGHT)
	if not pictured:
		return
	# Last, so that it flies over its own plaque
	var rise := smoothstep(0.0, 1.0, clampf((clock - finger_time - HOLD_TIME) / 0.14, 0.0, 1.0))
	draw_physical_card(card, from.lerp(rest, rise), csize.lerp(full, rise), 0.0, Vector2.ONE, {"iznanka": eng.is_iznanka(s) != preview_flip, "no_bookmark": true})

# Each effect carries its own help link. A second effect of the same kind needs no second explanation.
func _held_rows(card: Dictionary, iz: bool) -> Array:
	var rows := []
	var told := {}
	for row in eng.effect_rows(s, card, iz):
		var id: String = row[3]
		var mean := ""
		if not told.has(id):
			mean = String(DataScript.SEALS.gold.desc if id == "seal" and row[0] == "oklad" else LoreScript.TERMS[id].short)
			told[id] = true
		rows.append([row[0], row[1], mean])
	if card.isPhobia and not told.has("phobia"):
		rows.append(["sign_phobia", LoreScript.TERMS.phobia.name, LoreScript.TERMS.phobia.short])
	var seal := String(card.get("seal", ""))
	if seal != "":
		rows.append(["oklad", String(DataScript.SEALS[seal].name), String(DataScript.SEALS[seal].desc)])
	if card.stitched and not card.get("knot", {}).is_empty():
		rows.append(["thread", String(card.knot.name), _description(card.knot)])
	return rows

func _sum(heights: Array) -> float:
	return heights.reduce(func(sum, h): return sum + h, 0.0)

var held_key := 0
var held_lay := {}

# Where the words of a held card go. A wordy Chimera takes the room of its picture too, for the card
# itself still lies in the hand. Measuring text is slow, so it is done once, not in every frame.
func _lay_held(rows: Array, width: float, footed: bool) -> Dictionary:
	var key := hash([rows, width, footed, lang])
	if key == held_key and not held_lay.is_empty():
		return held_lay
	var room := 248.0 if footed else 306.0
	var out := _fit_held(rows, width - 306.0, room)
	out.pictured = out.fits
	if not out.fits:
		room = 282.0 if footed else 306.0
		rows = rows.duplicate(true)
		out = _fit_held(rows, width - 56.0, room)
		for i in range(rows.size() - 1, -1, -1): # the last resort: the page of the card tells the rest
			if out.fits:
				break
			rows[i][2] = ""
			out = _fit_held(rows, width - 56.0, room, 0.0)
		out.pictured = false
	out.room = room
	held_key = key
	held_lay = out
	return out

# One column while the words stay large in it, else two, and smaller letters only after that
func _fit_held(rows: Array, width: float, room: float, from := 1.0) -> Dictionary:
	var was := grow
	var out := {}
	grow = from
	while out.is_empty():
		for count in [1, 2]:
			var w := width if count == 1 else (width - 24.0) * 0.5
			var tall := rows.map(func(row): return story_lines(font_body, w - 36.0, row[1], 18) * big(18) * 1.15 + (story_lines(font_body, w - 36.0, row[2], 15) * big(15) * 1.15 if row[2] != "" else 0.0))
			var cut_at := rows.size()
			var worst: float = _sum(tall) + rows.size() * 4.0
			if count == 2:
				for n in range(1, rows.size()): # the most even split
					var higher := maxf(_sum(tall.slice(0, n)) + n * 4.0, _sum(tall.slice(n)) + (rows.size() - n) * 4.0)
					if higher < worst:
						worst = higher
						cut_at = n
			if worst <= room or (grow <= 0.0 and count == 2):
				out = {"cols": [rows.slice(0, cut_at), rows.slice(cut_at)], "tall": [tall.slice(0, cut_at), tall.slice(cut_at)], "width": w, "grow": grow, "fits": worst <= room}
				break
		grow = maxf(0.0, grow - 0.25)
	grow = was
	return out

func _foretold() -> Array:
	var out := []
	for k in prediction.foes:
		var foe: Dictionary = s.battle.zones[int(k)]
		var after: Dictionary = prediction.foes[k]
		if foe.is_empty() or after.is_empty():
			continue
		var loss := int(foe.hp) - int(after.hp)
		var absorbed := int(foe.ward) - int(after.ward)
		if loss > 0:
			out.append([foe.name, "Гибель" if int(after.hp) == 0 else "%d → %d ОЗ" % [int(foe.hp), int(after.hp)]])
		elif absorbed > 0:
			out.append([foe.name, "−%d щита" % absorbed])
	return out

func _lesson_visible() -> bool:
	return s.get("tutorial", false) and String(s.get("tutStep", "")).begins_with("battle_")

func _draw_hand_slot(i: int, pose: Dictionary, csize: Vector2, is_top: bool) -> void:
	var b: Dictionary = s.battle
	var card: Dictionary = b.hand[i]
	var disp: Dictionary = card.disguise if not card.get("disguise", {}).is_empty() else card
	var unplay := eng.blood_price(s, disp) < 0 or bool(card.get("webbed", false))
	var center: Vector2 = pose.center
	if dragging_card and i == selected_card_idx:
		center = _drag_center(center)
	var scale_v: Vector2 = pose.scale
	# Reflow the expanded card instead of stretching its text and painting.
	if scale_v.x > 1.0:
		csize.x *= scale_v.x
		scale_v.x = 1.0
	if not dragging_card and scale_v.x == 1.0:
		center.x = clampf(center.x, 183.0 + csize.x * 0.5, size.x - 183.0 - csize.x * 0.5)
	var phase := clampf((clock - flip_start - i * 0.022) / 0.32, 0.0, 1.0)
	var spin := cos(PI * smoothstep(0.0, 1.0, phase))
	scale_v.x *= maxf(0.035, absf(spin))
	var rect := draw_physical_card(card, center, csize, float(pose.angle), scale_v, {
		"number": i + 1,
		"eye_x": _hand_width(b.hand.size()) * 0.5 - 16.0 + (float(pose.center.x) - center.x if not dragging_card else 0.0),
		"iznanka": eng.is_iznanka(s) != preview_flip,
		# During the first half the inactive face is never actionable.
		"back": bool(pose.back) or spin > 0,
		"selected": i == selected_card_idx,
		"sewn": (clock - sewn_since) / 0.45,
		"hovered": is_top and i == hovered_card_idx,
		"unplayable": unplay
	})
	var bm_rect := Rect2(rect.end.x - 32.0, rect.position.y, 32.0, 34.0)
	if not dragging_card:
		var lane_w := _hand_width(b.hand.size())
		bm_rect.position.x = pose.center.x + lane_w * 0.5 - 32
		rect = Rect2(pose.center.x - lane_w * 0.5 - 2, size.y - 259, lane_w + 4, 254)
	hand_hitboxes.append({"idx": i, "rect": rect, "bookmark": bm_rect})

# ==================== INTERACTIVE STEP-BY-STEP GUIDED TUTORIAL CALLOUT ====================
func _draw_tutorial_callout() -> void:
	var step_id := String(s.get("tutStep", ""))
	if step_id == "" or not StoryScript.TUTORIAL_STEPS.has(step_id):
		return
	var scr := String(s.get("screen", ""))
	if step_id.begins_with("battle_") and scr != "battle":
		return
	if step_id == "fate_intro" and scr != "fate":
		return
	if step_id == "stitch_intro" and scr != "stitch":
		return

	var info: Dictionary = StoryScript.TUTORIAL_STEPS[step_id]
	if scr == "battle" and not battle_lesson_open:
		return
	if scr == "stitch" and stitch_a >= 0 and stitch_b >= 0:
		return # the finished preview speaks for itself
	var glow := 0.65 + 0.35 * sin(clock * 4.0)
	var spots := _lesson_spots(step_id)
	if spots.size() == 1:
		# Everything but the subject of the lesson steps back into the dark
		var f: Rect2 = spots[0]
		var dim := Color(0.01, 0.008, 0.008, 0.55 * lesson_dim)
		draw_rect(Rect2(0, 0, size.x, f.position.y), dim)
		draw_rect(Rect2(0, f.end.y, size.x, maxf(0.0, size.y - f.end.y)), dim)
		draw_rect(Rect2(0, f.position.y, f.position.x, f.size.y), dim)
		draw_rect(Rect2(f.end.x, f.position.y, maxf(0.0, size.x - f.end.x), f.size.y), dim)
	for f in spots:
		rim(cut(f, 10.0), Color(GOLD_BRIGHT, glow), 2.6)

	# Status chips occupy the space above the battle lesson, even on the first turn.
	var r := Rect2(201, size.y - 346, size.x - 402, 92)
	if scr == "fate":
		r = Rect2(size.x * 0.5 - 470.0, 506.0, 940.0, 124.0) if touch else Rect2(size.x * 0.5 - 370.0, 516.0, 740.0, 112.0)
	elif scr == "stitch":
		r = Rect2(818.0 if touch else 802.0, 420.0, size.x - (864.0 if touch else 848.0), 214.0)
	plaque(r)
	var tall := scr == "stitch"
	var tw := r.size.x - (44.0 if tall else 206.0)
	var title_y := 27.0 if scr == "battle" else 31.0
	pen(font_title, r.position + Vector2(22, title_y), String(info.title), HORIZONTAL_ALIGNMENT_LEFT, tw, 20, GOLD_BRIGHT)
	var nth := BATTLE_LESSONS.find(step_id)
	if nth >= 0:
		var nx := r.position.x + 34.0 + wide(font_title, String(info.title), 20).x
		pen(font_body, Vector2(nx, r.position.y + title_y), "урок %d из %d" % [nth + 1, BATTLE_LESSONS.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	var words := String(info.get("text", ""))
	if step_id == "battle_relic":
		words = EngineScript.kit_class(s.classId, int(s.get("kit", 0))).relic_desc
	if step_id == "battle_candle" and eng.dark_attack(s) == 0:
		words = "При 4–5 Света освещённые враги бьют на 2 слабее. В темноте они скрывают ход, но урона Шептунье не прибавляют."
	var words_y := title_y + 24.0
	draw_story_text(font_body, r.position + Vector2(22, words_y), tw, words, 16, 20.0, 1.0, TEXT_CREAM, r.size.y - words_y - (67.0 if tall else 12.0))
	var next := Rect2(r.end.x - 166.0, r.get_center().y - 42.0, 150.0, 41.0)
	var skip := Rect2(r.end.x - 166.0, r.get_center().y + 1.0, 150.0, 41.0)
	if tall:
		next.position.y = r.end.y - 52.0
		skip.position = Vector2(r.position.x + 16.0, r.end.y - 52.0)
	draw_clasp_button(next, "Понятно", true, true, register_btn("tutorial_next", next), 16)
	draw_clasp_button(skip, "Без подсказок", false, true, register_btn("tutorial_dismiss", skip), 16)

# Every living foe with its name, intent and what stands under it, however many there are
func _foes_rect() -> Rect2:
	var out := Rect2(size.x * 0.5 - 290.0, 58.0, 580.0, 290.0)
	var b: Dictionary = s.get("battle", {})
	if b.is_empty():
		return out
	var centers := _slot_centers(b)
	var living := eng.living_slots(b)
	for n in living.size():
		var half := 180.0 if b.zones[living[n]].isBoss else 138.0
		var one := Rect2(centers[living[n]].x - half, out.position.y, half * 2.0, out.size.y)
		out = one if n == 0 else out.merge(one)
	return out

# Screen areas a lesson talks about
func _lesson_spots(step_id: String) -> Array[Rect2]:
	match step_id:
		"battle_play": return [Rect2(190.0, size.y - 264.0, size.x - 380.0, 260.0), _foes_rect()]
		"battle_end": return [Rect2(size.x - 194.0, size.y - 290.0, 188.0, 284.0)]
		"battle_candle": return [Rect2(6.0, 60.0, 190.0, 336.0 if touch else 266.0)]
		"battle_relic": return [Rect2(6.0, size.y - 71.0, 190.0, 62.0)]
		"battle_iznanka": return [Rect2(size.x - 196.0, 66.0, 190.0, 240.0 if touch else 221.0)]
		"stitch_intro": return [Rect2(28.0, 112.0, 764.0, 470.0) if touch else Rect2(32.0, 112.0, 734.0, 444.0)]
	var tags: Array[Rect2] = []
	for land in s.landChoices:
		tags.append(Rect2(_map_spot(int(s.step), int(land.get("lane", 1))) - Vector2(62, 52), Vector2(124, 118)))
	return tags

func _advance_tutorial(expected_prefix := "") -> void:
	if not bool(s.get("tutorial", false)):
		return
	var cur := String(s.get("tutStep", ""))
	if expected_prefix != "" and cur != expected_prefix:
		return
	match cur:
		"fate_intro":
			s.tutStep = ""
		"battle_play":
			s.tutStep = "battle_end"
		"battle_candle":
			s.tutStep = "battle_relic"
		"battle_end", "battle_relic":
			s.tutStep = "" # the next lesson waits for the next battle
		"battle_iznanka":
			s.tutStep = ""
			meta.done_tutorial = true
			tutorial_wanted = false
		"stitch_intro":
			s.tutStep = ""
			var seen2: Dictionary = s.get("tutSeen", {})
			seen2["stitch"] = true
			s.tutSeen = seen2

# ==================== 5. RED STITCHERY WORKSHOP ====================
func _draw_stitch_workshop() -> void:
	_draw_floating_hud(true)

	draw_intent_scroll(Rect2(34.0, 64.0, 540.0, 42.0), "Красная Швейня · Выберите две карты", "thread", "", false, 16)
	var r_skip := Rect2(590.0, 66.0, 330.0, 46.0) if touch else Rect2(590.0, 64.0, 240.0, 42.0)
	draw_clasp_button(r_skip, "Вернуться в лавку" if s.has("seamPaid") else "Перевязать раны (+14 ОЗ)", false, true, register_btn("stitch_skip_heal", r_skip), 16, "heart")

	var pool := []
	for i in s.deck.size():
		if not s.deck[i].isPhobia and int(s.deck[i].get("stitchCount", 0)) < 2:
			pool.append({"card": s.deck[i], "idx": i})

	var csize := Vector2(146.0, 216.0) if touch else Vector2(134.0, 198.0)
	var cols := 5
	var first := grid_start("work", pool.size(), cols, 2, Vector2(396.0, 604.0 if touch else 580.0))
	for pi in range(first, mini(first + 10, pool.size())):
		var item: Dictionary = pool[pi]
		var vi := pi - first
		var cc := Vector2(108.0 + (vi % cols) * (151.0 if touch else 144.0), (232.0 if touch else 224.0) + (vi / cols) * (230.0 if touch else 218.0))
		var picked := int(item.idx) == stitch_a or int(item.idx) == stitch_b
		var hov := register_btn("pick_stitch_card", Rect2(cc - csize * 0.5, csize), int(item.idx))
		draw_physical_card(item.card, cc - Vector2(0, 6 if picked else 0), csize, 0.0, Vector2.ONE, {
			"selected": picked,
			"hovered": hov,
			"no_bookmark": true
		})

	var alt_x := 802.0 if touch else 786.0
	var alt_r := Rect2(alt_x, 118.0, size.x - 30.0 - alt_x, 574.0)
	plaque(alt_r)
	var acx := alt_r.get_center().x

	if stitch_a >= 0 and stitch_b >= 0 and stitch_a != stitch_b and stitch_a < s.deck.size() and stitch_b < s.deck.size():
		var preview := eng.stitch_cards(s.deck[stitch_a], s.deck[stitch_b], String(s.get("stitchBonusSeal", "")), s.classId == "stitcher", true)
		draw_fit_text(font_title, Vector2(acx, 158.0), "Бонус · " + String(preview.knot.name), 23, alt_r.size.x - 40.0, Color("ffa69e"))
		draw_fit_text(font_body, Vector2(acx, 181.0), String(preview.knot.desc), 16, alt_r.size.x - 40.0, TEXT_CREAM)

		var psize := Vector2(138.0, 202.0)
		_draw_side_title(Vector2(acx - 95.0, 212.0), false, "Лик")
		draw_physical_card(preview, Vector2(acx - 95.0, 328.0), psize, -0.03, Vector2.ONE, {"iznanka": false, "no_bookmark": true})
		_draw_side_title(Vector2(acx + 95.0, 212.0), true, "Изнанка")
		draw_physical_card(preview, Vector2(acx + 95.0, 328.0), psize, 0.03, Vector2.ONE, {"iznanka": true, "no_bookmark": true})
		register_btn("inspect_card_obj", Rect2(acx - 174.0, 220.0, 348.0, 216.0), preview)

		draw_blocks(Rect2(alt_r.position.x + 20.0, 437.0, alt_r.size.x - 40.0, 82.0), [lead_block("Лик:")] + _rule_blocks(preview, false, true), 16, 19.0, TEXT_CREAM)
		draw_blocks(Rect2(alt_r.position.x + 20.0, 525.0, alt_r.size.x - 40.0, 82.0), [lead_block("Изнанка:")] + _rule_blocks(preview, true, true), 16, 19.0, Color("ffc4cc"))

		var r_sew := Rect2(acx - 150.0, 616.0, 300.0, 50.0)
		draw_clasp_button(r_sew, "Сшить карты", true, true, register_btn("confirm_stitch", r_sew), 20, "thread")
	elif not (s.get("tutorial", false) and s.get("tutStep", "") == "stitch_intro"): # the lesson says the same
		draw_symbol("thread", Vector2(acx, 310.0), 28.0)
		draw_wrapped_centered(font_body, Rect2(alt_r.position.x + 42.0, 350.0, alt_r.size.x - 84.0, 90.0),
			"Выберите две карты слева. Здесь появятся обе стороны новой карты, её цена и бонус.", 16, TEXT_MUTED, 22.0)

# ==================== 6. SEAL WORKSHOP, SHOP, REST, EVENT, REWARD, END ====================
func _draw_seal_workshop() -> void:
	_draw_floating_hud(true)
	draw_intent_scroll(Rect2(34.0, 64.0, 480.0, 42.0), "Келья · Выберите карту и печать", "candle", "", false, 16)
	if eng.count_phobias(s) > 0:
		var rp := Rect2(530.0, 64.0, 195.0, 42.0)
		draw_clasp_button(rp, "Убрать Фобию", true, true, register_btn("purge_phobia_leave", rp), 15)
	var rl := Rect2(736.0, 64.0, 148.0, 42.0)
	draw_clasp_button(rl, "Уйти →", false, true, register_btn("leave_node", rl), 15)

	var csize := Vector2(146.0, 216.0) if touch else Vector2(134.0, 198.0)
	var pool: Array[int] = []
	for i in s.deck.size():
		if not s.deck[i].isPhobia:
			pool.append(i)
	var first := grid_start("work", pool.size(), 5, 2, Vector2(396.0, 604.0 if touch else 580.0))
	var shown := 0
	for i in pool.slice(first, first + 10):
		var cc := Vector2(108.0 + (shown % 5) * (151.0 if touch else 144.0), (232.0 if touch else 224.0) + (shown / 5) * (230.0 if touch else 218.0))
		var hov := register_btn("pick_seal_card", Rect2(cc - csize * 0.5, csize), i)
		var card: Dictionary = s.deck[i]
		if i == seal_card_idx: # show the chosen card as it will leave the bench
			card = card.duplicate()
			card.seal = seal_kind
		draw_physical_card(card, cc, csize, 0.0, Vector2.ONE, {"selected": i == seal_card_idx, "hovered": hov, "no_bookmark": true})
		shown += 1

	var alt_x := 802.0 if touch else 786.0
	var alt_r := Rect2(alt_x, 118.0, size.x - 30.0 - alt_x, 574.0)
	plaque(alt_r)
	var sy := 138.0 if touch else 148.0
	for sid in ["gold", "glass", "wax", "blood", "moss"]:
		var sinfo: Dictionary = DataScript.SEALS[sid]
		var sr := Rect2(alt_r.position.x + 24.0, sy, alt_r.size.x - 48.0, 88.0 if touch else 78.0)
		var hov := register_btn("pick_seal_type", sr, sid)
		var on: bool = seal_kind == sid
		draw_board(sr, on, hov)
		var blot := Vector2(sr.position.x + 40.0, sr.get_center().y)
		draw_circle(blot + Vector2(1, 3), 21.0, Color(0, 0, 0, 0.7))
		draw_circle(blot, 20.0, {"gold": Color("d9a63c"), "glass": Color("2c3348"), "wax": Color("b8743a"), "blood": Color("8c1616"), "moss": Color("56773f")}[sid])
		draw_arc(blot, 20.0, 0, TAU, 36, GOLD_BRIGHT if on else GOLD, 1.6, true)
		draw_symbol({"gold": "oklad", "glass": "mirror", "wax": "candle", "blood": "heart", "moss": "blight"}[sid], blot, 10.0)
		pen(font_title, Vector2(sr.position.x + 76.0, sr.position.y + 25.0), String(sinfo.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD_BRIGHT if on else TEXT_CREAM)
		draw_story_text(font_body, Vector2(sr.position.x + 76.0, sr.position.y + (47.0 if touch else 45.0)), sr.size.x - 84.0, String(sinfo.desc), 15, 16.5 if touch else 18.0, 1.0, TEXT_CREAM, 35.0 if touch else 26.0)
		sy += 93.0 if touch else 88.0

	var r_app := Rect2(alt_r.get_center().x - 150.0, 616.0, 300.0, 50.0)
	draw_clasp_button(r_app, "Наложить печать", true, true, register_btn("confirm_seal", r_app), 19, "oklad")

func _draw_shop_screen() -> void:
	_draw_floating_hud(true)
	var sh: Dictionary = s.shop
	draw_intent_scroll(Rect2(40.0, 68.0, 300.0, 46.0) if touch else Rect2(60.0, 68.0, 440.0, 44.0), "Лавка Старьёвщика" if touch else "Лавка Старьёвщика · Серебро: %d" % int(s.silver), "silver", "", false, 17)
	var rl := Rect2(size.x - 224.0, 66.0, 184.0, 52.0) if touch else Rect2(size.x - 240.0, 68.0, 180.0, 44.0)
	draw_clasp_button(rl, "В дорогу →", true, true, register_btn("leave_node", rl), 17)
	var rs := Rect2(350.0, 66.0, 310.0, 52.0) if touch else Rect2(510.0, 68.0, 240.0, 44.0)
	var can_rs := int(s.silver) >= eng.restock_price(s)
	draw_clasp_button(rs, "Другой товар · %d сер." % eng.restock_price(s), can_rs, can_rs, register_btn("restock_shop", rs), 16, "silver")
	var rp := Rect2(670.0, 66.0, 340.0, 52.0) if touch else Rect2(760.0, 68.0, 270.0, 44.0)
	var gain := eng.potion_heal(s)
	var can_po := gain > 0 and int(s.silver) >= eng.potion_price(s)
	draw_clasp_button(rp, "Снадобье +%d ОЗ · %d сер." % [gain, eng.potion_price(s)] if gain > 0 else "Снадобье · вы здоровы", can_po, can_po, register_btn("buy_potion", rp), 16, "heart")

	# Each card with both of its sides spelled out next to it
	var csize := Vector2(158.0, 234.0)
	var stride := clampf((size.x - 90.0) / 3.0, 396.0, 480.0) if touch else 396.0
	for i in sh.cards.size():
		var off: Dictionary = sh.cards[i]
		var left: float = size.x * 0.5 - stride * 1.5 + 8.0 + i * stride
		var board := Rect2(left, 126.0, stride - 16.0, 344.0)
		plaque(board)
		var cc := Vector2(left + 98.0, 270.0)
		var hov := register_btn("inspect_card_obj", Rect2(cc - csize * 0.5, csize), off.card)
		draw_physical_card(off.card, cc, csize, 0.0, Vector2.ONE, {"unplayable": bool(off.sold), "hovered": hov})
		for side in [false, true]:
			var y := 172.0 + (112.0 if side else 0.0)
			pen(font_title, Vector2(left + 190.0, y), "Изнанка" if side else "Лик", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("ff9caa") if side else GOLD_BRIGHT)
			var rules := _rule_blocks(off.card, side)
			for rule in rules:
				rule.newline = true
			draw_blocks(Rect2(left + 190.0, y + 23.0, stride - 218.0, 64.0 if not side else 86.0), rules, 16, 18.0, Color("ffc4cc") if side else TEXT_CREAM, false)
		var br := Rect2(board.get_center().x - 110.0, 408.0, 220.0, 44.0)
		var can_buy := (not bool(off.sold)) and int(s.silver) >= int(off.price)
		draw_clasp_button(br, "Куплено" if bool(off.sold) else "%d серебра" % int(off.price), can_buy, can_buy, register_btn("buy_card", br, i), 17, "silver")

	var mid := size.x * 0.5 - 640.0 if touch else 0.0
	var low := Rect2(0.0, 590.0, 0.0, 50.0) if touch else Rect2(0.0, 596.0, 0.0, 40.0) # the row of the lower buttons
	if not sh.okladOffer.is_empty():
		var ok_r := Rect2(mid + 110.0, 488.0, 510.0, 162.0)
		plaque(ok_r)
		draw_fit_text(font_title, Vector2(ok_r.get_center().x, 526.0), "Талисман · " + String(sh.okladOffer.oklad.name), 21, ok_r.size.x - 36, GOLD_BRIGHT)
		draw_wrapped_centered(font_body, Rect2(ok_r.position.x + 28.0, 536.0, ok_r.size.x - 56.0, 52.0), _description(sh.okladOffer.oklad), 16, TEXT_CREAM, 19.0)
		var bo := Rect2(ok_r.get_center().x - 115.0, low.position.y, 230.0, low.size.y)
		var can_ok: bool = (not bool(sh.okladOffer.sold)) and int(s.silver) >= int(sh.okladOffer.price) and (s.oklads as Array).size() < 5
		draw_clasp_button(bo, "Куплено" if bool(sh.okladOffer.sold) else "Купить · %d сер." % int(sh.okladOffer.price), can_ok, can_ok, register_btn("buy_oklad", bo), 16, "silver")
		_draw_medallion(Vector2(ok_r.position.x + 48.0, 616.0), 27.0, String(sh.okladOffer.oklad.id), "", true)

	var pr_r := Rect2(mid + 660.0, 488.0, 510.0, 162.0)
	plaque(pr_r)
	draw_centered_text(font_title, Vector2(pr_r.get_center().x, 526.0), "Изменить колоду", 21, GOLD_BRIGHT)
	draw_wrapped_centered(font_body, Rect2(pr_r.position.x + 28.0, 536.0, pr_r.size.x - 56.0, 52.0), "Удалите карту навсегда или сшейте две в одну. За удаление Фобии +6 ОЗ." if touch else "Удалите карту навсегда или сшейте две в одну. За Фобию +6 ОЗ. Следующее удаление дороже на %d." % eng.PURGE_STEP, 15, TEXT_CREAM, 18.0)
	var bp := Rect2(pr_r.get_center().x - 230.0, low.position.y, 226.0, low.size.y)
	var b_sew := Rect2(pr_r.get_center().x + 4.0, low.position.y, 226.0, low.size.y)
	var sewn: bool = sh.get("seamSold", false)
	var can_sew: bool = not sewn and int(s.silver) >= eng.SEAM_PRICE
	draw_clasp_button(b_sew, "Сшито" if sewn else "Сшить · %d сер." % eng.SEAM_PRICE, can_sew, can_sew, register_btn("buy_seam", b_sew), 16, "thread")
	var can_p := int(s.silver) >= int(sh.purgePrice)
	draw_clasp_button(bp, "Удалить · %d сер." % int(sh.purgePrice), can_p, can_p, register_btn("buy_purge", bp), 16, "burn")

func _draw_rest_screen() -> void:
	var col := _draw_story_page("Привал", "Погорелый скит", "Среди обугленных брёвен ещё тлеет жар лампадного масла. До рассвета хватит сил на одно дело.", "", 40.0)
	_draw_floating_hud(true)
	var heal_amt := maxi(12, int(round(float(s.maxHp) * 0.35)))
	var opts := [
		["heal", "Обогреться у углей", "ОЗ уже полны, только −15 Морока" if int(s.hp) >= int(s.maxHp) else "ОЗ %d → %d и −15 Морока" % [int(s.hp), mini(int(s.maxHp), int(s.hp) + heal_amt)], "heart"],
		["forge", "Усилить карты", "Две карты на выбор навсегда получат +3 к силе", "sword"],
		["iznanka", "Вглядеться в угли", "Случайная карта получит Позолоту (×1.5), но Морок станет 65", "mirror"]
	]
	for i in opts.size():
		var br := Rect2(col.position.x, 306.0 + i * 114.0, col.size.x, 106.0 if touch else 94.0)
		_draw_choice_tile(br, opts[i][1], opts[i][2], "", register_btn("rest_choice", br, opts[i][0]), {"icon": opts[i][3]})

func _draw_defeat_screen() -> void:
	var ec := eng.extract_echo(s)
	var msg := "Путник сгинул в метели, но опыт боёв остался." if int(s.act) <= eng.LAST_ACT else "Путник остался по ту сторону киота. Но Чёрная Икона расколота, и над Поморьем уже светает: поход засчитан победой."
	if not ec.is_empty():
		msg += " Последняя сшитая карта стала Эхом павших: её можно найти у могилы в новом походе."
	var col := _draw_story_page("%s · Акт %d, шаг %d" % [s.className, int(s.act), int(s.step)], "СВЕЧА ПОГАСЛА ВО МГЛЕ", msg, "", 140.0)
	_draw_run_summary(col)

# What the pilgrimage leaves behind: shared by victory and defeat
func _draw_run_summary(col: Rect2) -> void:
	var dy := maxf(0.0, story_end - 303.0)
	var ec := eng.extract_echo(s)
	var x := col.position.x
	if not ec.is_empty():
		draw_physical_card(ec, Vector2(col.end.x - 78.0, 428.0 + dy), Vector2(142.0, 210.0), 0.04, Vector2.ONE, {"no_bookmark": true, "iznanka": false})
	var xp := Mastery.record(meta, s.classId)
	var level := Mastery.rank(int(xp.points))
	var gained := level > Mastery.rank(int(xp.points) - int(s.stats.battlesWon))
	pen(font_title, Vector2(x, 346.0 + dy), "Выиграно боёв: %d" % int(s.stats.battlesWon), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD_BRIGHT)
	pen(font_body, Vector2(x, 378.0 + dy), "Мастерство %d из 3" % level + ("  ·  Открыт второй набор!" if Mastery.kit_open(xp) and int(xp.points) - int(s.stats.battlesWon) < Mastery.KIT_AT else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TEXT_CREAM)
	pen(font_body, Vector2(x, 404.0 + dy), "Открыт дар: %s" % Mastery.GIFTS[level].title if gained else Mastery.progress(xp), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD_BRIGHT if gained else GOLD)
	var found: Array = s.get("found", []).map(func(id): return Discoveries.entry(id))
	if not found.is_empty():
		pen(font_title, Vector2(x, 446.0 + dy), "Найдено в пути", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GOLD_BRIGHT)
		var y := draw_story_text(font_body, Vector2(x, 471.0 + dy), col.size.x - 180.0, _found_text(found), 16, 21.0, 1.0, TEXT_CREAM, 104.0 - dy)
		pen(font_body, Vector2(x, y + 25.0), "Весь список: коллекция → Открытия", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT_MUTED)
	var by := size.y - 90.0
	var r_cover := Rect2(x, by, 190.0, 54.0)
	draw_clasp_button(r_cover, "К обложке", false, true, register_btn("finish_to_cover", r_cover), 18)
	var r_again := Rect2(col.end.x - 330.0, by, 330.0, 54.0)
	draw_clasp_button(r_again, "Снова в поход →", true, true, register_btn("finish_to_pilgrim", r_again), 21, "candle")

func _draw_event_screen() -> void:
	_draw_floating_hud(true)
	var ev: Dictionary = s.currentEvent
	var current: Array = event_text.get(ev.id, ev.choices)
	var arch_r := Rect2(size.x * 0.5 - 572.0, 104.0, 372.0, 520.0)
	var art: Array = ev.get("art", [])
	if art.size() == 3:
		var a_tex: Texture2D = [tex_events1, tex_events2, tex_events3, tex_events4, tex_events5, tex_events6][int(art[0]) - 1]
		draw_arched_painting(a_tex, atlas_cell_rect(a_tex, 3 if int(art[0]) in [1, 4, 5, 6] else 2, 2, int(art[1]), int(art[2]), 0.03), arch_r, Color.WHITE, GOLD, 0.40)
	var sheet := Rect2(size.x * 0.5 - 172.0, 104.0, 752.0, 520.0)
	plaque(sheet)
	var cx := sheet.get_center().x
	draw_centered_text(font_title, Vector2(cx, 166.0), String(ev.title), 34, GOLD_BRIGHT)
	draw_trim_divider(Vector2(cx, 194.0), 380.0, GOLD_DIM)
	draw_wrapped_centered(font_body, Rect2(sheet.position.x + 40.0, 204.0, sheet.size.x - 80.0, 104.0) if touch else Rect2(sheet.position.x + 52.0, 214.0, sheet.size.x - 104.0, 96.0), String(ev.text), 17, TEXT_CREAM, 24.0)

	for i in ev.choices.size():
		var ch: Dictionary = ev.choices[i]
		var can := eng.can_choose(s, ch)
		var same: bool = i < current.size() and current[i].fx == ch.fx and current[i].get("cost", 0) == ch.get("cost", 0)
		var label: String = current[i].label if same else ch.label
		var parts := tell(label).split(" · ", true, 1)
		var br := Rect2(cx - 346.0, 320.0 + i * 98.0, 692.0, 92.0) if touch else Rect2(cx - 330.0, 334.0 + i * 88.0, 660.0, 76.0)
		var hov := register_btn("event_choice", br, i) and can
		var look := _event_look(ch)
		look.can = can
		_draw_choice_tile(br, parts[0], parts[1] if parts.size() > 1 else "", "", hov, look)

func _draw_reward_screen() -> void:
	_draw_floating_hud(true)
	var rw: Dictionary = s.reward
	var sheet := Rect2(size.x * 0.5 - 435.0, 82.0, 870.0, 594.0)
	plaque(sheet)
	var cx := sheet.get_center().x
	var title := "Трофеи схватки · +%d серебра%s" % [int(rw.silver), " (×2 СТАВКА!)" if bool(rw.bell) else ""]
	draw_centered_text(font_title, Vector2(cx, 132.0), title, 30, GOLD_BRIGHT)

	if not rw.oklad.is_empty():
		var taking := bool(rw.get("takeOklad", true))
		var ok_r := Rect2(cx - 395.0, 146.0, 590.0, 54.0)
		draw_board(ok_r, false, false, taking)
		draw_wrapped_centered(font_body, ok_r.grow_individual(-16.0, -4.0, -16.0, -4.0), "Талисман «%s» · %s" % [String(rw.oklad.name), _description(rw.oklad)], 16, TEXT_CREAM if taking else TEXT_MUTED, 19.0)
		var ot := Rect2(cx + 207.0, 151.0, 188.0, 44.0)
		draw_clasp_button(ot, "Беру талисман" if taking else "Без талисмана", taking, true, register_btn("toggle_reward_oklad", ot), 16, String(rw.oklad.id))

	var csize := Vector2(162.0, 240.0)
	var cy := 342.0 if not rw.oklad.is_empty() else 322.0
	var shown := {}
	for i in rw.cards.size():
		var cc := Vector2(cx + (i - 1) * 232.0, cy)
		var approx := Rect2(cc - csize * 0.5, csize)
		var hov := register_btn("claim_reward_card", approx, i)
		draw_physical_card(rw.cards[i], cc - Vector2(0, 8 if hov else 0), csize, (i - 1) * 0.035, Vector2.ONE, {"hovered": hov})
		var br := Rect2(cc.x - 90.0, cy + 130.0, 180.0, 50.0) if touch else Rect2(cc.x - 82.0, cy + 134.0, 164.0, 40.0)
		var on_btn := register_btn("claim_reward_card", br, i)
		draw_clasp_button(br, "Взять карту", true, true, on_btn, 16)
		if hov or on_btn:
			shown = rw.cards[i]
	var note := Rect2(cx - 400.0, cy + 184.0, 800.0, 80.0)
	if shown.is_empty():
		draw_wrapped_centered(font_body, note.grow(-4.0), ("Бонус +%d к урону и щиту уже учтён. " % int(rw.temper) if int(rw.get("temper", 0)) > 0 else "") + ("Наведите на карту, чтобы прочесть обе стороны." if int(rw.get("picks", 1)) == 1 else "Дырявый кошель: возьмите две карты."), 16, TEXT_MUTED)
	else:
		_draw_sides_note(shown, note)

	if rw.get("seam", false):
		var r_sew := Rect2(cx + 162.0, 604.0, 250.0, 54.0) if touch else Rect2(cx + 160.0, 608.0, 235.0, 44.0)
		draw_clasp_button(r_sew, "Сшить вместо карты", true, true, register_btn("claim_reward_card", r_sew, eng.SEAM_PICK), 16, "thread")
	var r_new := Rect2(cx - 412.0, 604.0, 276.0, 54.0) if touch else Rect2(cx - 395.0, 608.0, 230.0, 44.0)
	var can_new := int(s.silver) >= eng.reroll_price(s)
	draw_clasp_button(r_new, "Другие карты · %d сер." % eng.reroll_price(s), can_new, can_new, register_btn("reroll_reward", r_new), 16, "silver")
	var r_skip := Rect2(cx - 128.0, 604.0, 282.0, 54.0) if touch else Rect2(cx - 145.0, 608.0, 290.0, 44.0)
	draw_clasp_button(r_skip, "Продолжить без карты →" if int(rw.get("picks", 1)) == 1 else "Без карт →", false, true, register_btn("claim_reward_card", r_skip, -1), 16)

func _draw_end_screen() -> void:
	var c_intro: Dictionary = StoryScript.CLASS_INTROS.get(String(s.get("classId", "stitcher")), {})
	var msg := String(c_intro.get("epilogue", "Шестикрыл рассыпался в берестяной прах, и солнце впервые за сорок дней взошло над Белым морем."))
	var deep: bool = int(s.act) > eng.LAST_ACT
	if deep:
		msg = String(StoryScript.TRUE_ENDINGS[s.classId])
	elif eng.boss_of(s, eng.LAST_ACT) == "boss_white_mother":
		msg = String(StoryScript.MOTHER_ENDINGS[s.classId])
	var col := _draw_story_page("%s · Сложность %d · Сорок первое утро" % [s.className, int(s.vow)], "СОЛНЦЕ НАД ПОМОРЬЕМ" if deep else "ЧЁРНАЯ ИКОНА РАСКОЛОТА", msg, "", 140.0)
	_draw_run_summary(col)

# ==================== OVERLAY FOLIOS (INSPECT, DECK, CODEX, 5-page_r ILLUSTRATED RULEBOOK) ====================
# ==================== PAGES THAT EXPLAIN: a card, a foe, a word ====================
var page_r: Rect2: # a long phone screen gives the page all its width
	get: return Rect2(50, 40, maxf(1180.0, size.x - 100.0) if touch else 1180.0, 640)
const FOE_STATUS := {
	"ward": "Щит поглощает урон, пока враг снова не начнёт действовать.",
	"blight": "Яд ранит в обход щита перед ударом врага, затем слабеет на 1.",
	"burn": "Огонь жжёт перед ударом врага и слабеет на 2.",
	"thread": "Алая нить передаёт половину прямого удара другим связанным врагам.",
	"daze": "Ослабление снижает урон от удара на 40%."
}

func _open_foe(slot: int) -> void:
	if s.battle.is_empty() or s.battle.zones[slot].is_empty():
		return
	foe_slot = slot
	selected_card_idx = -1
	dragging_card = false
	overlay = "foe"
	snd.play("page")

func _open_term(id: String) -> void:
	if not LoreScript.TERMS.has(id):
		return
	if overlay != "term":
		term_return = overlay
	term_id = id
	selected_card_idx = -1
	dragging_card = false
	overlay = "term"
	snd.play("page")

func _term_zone(id: String, r: Rect2) -> bool:
	var over := register_btn("open_term", r, id)
	if over and overlay == "" and not dragging_card:
		stain(cut(r, 9.0), Color(GOLD, 0.10))
		rim(cut(r, 9.0), Color(GOLD, 0.45), 1.4)
	return over and not dragging_card

func _term_hint(id: String) -> String:
	if id == "zones" and eng.dark_attack(s) == 0:
		return "Враг во тьме прячет замысел, но Шептунью сильнее не бьёт. Нажмите, чтобы узнать больше."
	return String(LoreScript.TERMS[id].short) + " Нажмите, чтобы узнать больше."

func _page_back() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.86))
	plaque(page_r)
	sheet_end = 0.0

func _page_close(cx: float) -> void:
	var rc := Rect2(cx - 120.0, 618.0, 240.0, 44.0)
	draw_clasp_button(rc, "Назад [Esc]" if overlay == "term" and term_return != "" else "Закрыть [Esc]", true, true, register_btn("close_overlay", rc), 17)

# Everything on the card worth explaining: [icon, name, text, term]
func _card_notes(card: Dictionary) -> Array:
	var out := []
	var seal := String(card.get("seal", ""))
	if seal != "":
		out.append(["oklad", String(DataScript.SEALS[seal].name), String(DataScript.SEALS[seal].desc), "seal"])
	if card.stitched and not card.get("knot", {}).is_empty():
		out.append(["thread", "Бонус · " + String(card.knot.name), _description(card.knot) + ".", "chimera"])
	if int(card.get("permBonus", 0)) > 0:
		out.append(["sword", "Усиление +%d" % int(card.permBonus), "Прибавка к урону и щиту уже учтена.", "damage"])
	var back: bool = eng.is_iznanka(s) != preview_flip
	for id in eng.card_terms(card, [back, not back]):
		var term: Dictionary = LoreScript.TERMS[id]
		out.append([term.icon, term.name, term.short, id])
	if not card.isPhobia:
		var suit: Dictionary = DataScript.SUITS.get(card.suit, DataScript.SUITS.wax)
		out.append([suit.icon, "Масть · " + String(suit.name), LoreScript.TERMS.suit.short, "suit"])
	return out

func _draw_inspect_overlay() -> void:
	_page_back()
	var cx := 352.0
	draw_centered_text(font_title, Vector2(cx, 88.0), "Как работает карта", 28, GOLD_BRIGHT)
	var csize := Vector2(188.0, 278.0)

	if bool(inspect_card.get("isPhobia", false)):
		draw_physical_card(inspect_card, Vector2(cx, 280.0), csize, 0.0, Vector2.ONE, {"iznanka": false, "reveal": true, "no_bookmark": true})
		draw_blocks(Rect2(cx - 250.0, 440.0, 500.0, 40.0), [lead_block("Если разыграть:")] + _rule_blocks(inspect_card, false), 16, 20.0, TEXT_CREAM)
	else:
		var rules := [_rule_blocks(inspect_card, false), _rule_blocks(inspect_card, true)]
		var extra := 0.0
		if inspect_card.stitched:
			# Keep long lists legible by borrowing space from the two illustrations equally.
			var was := grow
			grow = 0.0
			for actions in rules:
				var lines_h := _lay_blocks(Rect2(0, 0, 268.0, 0), actions, 16, 20.0, TEXT_CREAM, true, false, true)
				extra = maxf(extra, minf(66.0, lines_h + 16.0 - 112.0))
			grow = was
			csize *= (csize.y - extra) / csize.y
		for side in [false, true]:
			var sx := cx + (145.0 if side else -145.0)
			_draw_side_title(Vector2(sx, 122.0), side, "Изнанка · Морок от 50" if side else "Лик · Морок до 49")
			draw_physical_card(inspect_card, Vector2(sx, 276.0 - extra * 0.5), csize, 0.02 if side else -0.02, Vector2.ONE, {"iznanka": side, "reveal": true, "no_bookmark": true})
			draw_blocks(Rect2(sx - 134.0, 426.0 - extra, 268.0, 112.0 + extra), rules[int(side)], 16, 20.0, Color("ffc8d4") if side else TEXT_CREAM)
		_draw_shrine_taper(Vector2(cx, 392.0 - extra), 28.0, 0.62, 0.5)
	draw_trim_divider(Vector2(cx, 552.0), 420.0, GOLD_DIM)
	var lore := EngineScript.STITCHED_LORE if inspect_card.stitched else String(inspect_card.get("lore", ""))
	draw_wrapped_centered(font_body, Rect2(cx - 262.0, 562.0, 524.0, 46.0), lore, 16, TEXT_MUTED, 19.0)
	_page_close(cx)

	# The words of the card, each opens its own page
	var x := 676.0
	draw_line(Vector2(x - 22.0, 72.0), Vector2(x - 22.0, 648.0), Color(GOLD_DIM, 0.5), 1.0)
	pen(font_title, Vector2(x, 92.0), "Пояснения", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD_BRIGHT)
	var notes := _card_notes(inspect_card)
	var pages := ceili(float(notes.size()) / NOTES_PER_PAGE)
	var y := 110.0
	if pages > 1:
		var first := inspect_notes_page * NOTES_PER_PAGE
		notes = notes.slice(first, first + NOTES_PER_PAGE)
		var middle := page_r.end.x - 158.0
		draw_centered_text(font_title, Vector2(middle, 92.0), "%d / %d" % [inspect_notes_page + 1, pages], 18, TEXT_CREAM)
		for step in [-1, 1]:
			var btn := Rect2(middle + 80.0 * step - 36.0, 60.0, 72.0, 50.0)
			var page: int = inspect_notes_page + step
			var can := page >= 0 and page < pages
			var over := can and register_btn("notes_page", btn, page)
			draw_clasp_button(btn, "←" if step < 0 else "→", false, can, over, 20)
		y = 120.0
	var available := 652.0 - y
	var px := 16
	var tw := page_r.end.x - 44.0 - x - 40.0
	var tall := []
	var total := 0.0
	var was := grow
	while true:
		tall.clear()
		total = 0.0
		for n in notes:
			tall.append((big(17) + 8.0 if touch else 22.0) + (px + 3.0) * big(px) / px * _line_count(n[2], tw, px))
			total += tall.back()
		if not touch or grow <= 0.0 or total + notes.size() * 6.0 <= available:
			break
		grow = maxf(0.0, grow - 0.2)
	var gap := clampf((available - total) / maxi(1, notes.size()), 1.0, 16.0)
	for i in notes.size():
		var r := Rect2(x - 8.0, y, page_r.end.x - 28.0 - x, tall[i] + gap * 0.6)
		var hov := register_btn("open_term", r, notes[i][3])
		if hov:
			stain(cut(r, 8.0), Color(GOLD, 0.12))
		draw_symbol(notes[i][0], Vector2(x + 14.0, y + 19.0), 11.0)
		pen(font_title, Vector2(x + 38.0, y + (big(17) * 0.85 if touch else 17.0)), notes[i][1], HORIZONTAL_ALIGNMENT_LEFT, tw, 17, GOLD_BRIGHT if hov else EFFECT_COLS.get(notes[i][0], GOLD))
		sheet_end = draw_story_text(font_body, Vector2(x + 38.0, y + (big(17) + 4.0 + big(px) * 0.9 if touch else 19.0 + px)), tw, notes[i][2], px, px + 3.0, 1.0, TEXT_CREAM)
		y += tall[i] + gap
	grow = was

func _line_count(text: String, width: float, px: int) -> int:
	return story_lines(font_body, width, text, px)

func _move_blocks(dmg: int, mv: Dictionary, mad: int) -> Array:
	var out := []
	if dmg > 0:
		out.append(["sword", "%d урона" % dmg])
	if mv.has("ward"):
		out.append(["ward", "+%d щита" % int(mv.ward)])
	if mad != 0:
		out.append(["mirror", "%+d Морока" % mad])
	if mv.has("light"):
		out.append(["candle", "%+d Свет" % int(mv.light)])
	var curse := String(mv.get("phobia", "phobia_web" if mv.type == "atk_web" else ""))
	if mv.has("summon"):
		out.append(["skull", "зовёт: " + String(DataScript.ENEMIES[mv.summon].name)])
	if curse != "":
		out.append(["eye", "Фобия «%s» в сброс" % String(DataScript.CARDS[curse].face.name).trim_prefix("Фобия: ")])
	return out.map(func(p): return {"icon": p[0], "text": p[1], "sep": "  ·  "})

func _draw_foe_sheet() -> void:
	var foe: Dictionary = {} if s.battle.is_empty() else s.battle.zones[foe_slot]
	if foe.is_empty():
		overlay = ""
		return
	_page_back()
	var lore: Array = LoreScript.BESTIARY.get(String(foe.id), ["", ""])
	var look := _foe_look(foe, Vector2.ZERO)
	var boss: bool = look.boss
	var more := clampf((page_r.size.x - 1180.0) * 0.6, 0.0, 170.0) # what a long screen adds to the left column
	var lift := 44.0 if touch else 0.0 # a lower portrait leaves room for larger words
	var cx := 268.0 + more * 0.5
	draw_arched_painting(look.tex, look.src, Rect2(cx - 166.0, 78.0, 332.0, 216.0 - lift * 0.5) if boss else Rect2(cx - 128.0, 76.0, 256.0, 236.0 - lift), Color.WHITE, CRIMSON_BRIGHT if boss else GOLD, look.bend)
	var bar := Rect2(cx - 140.0, 322.0 - lift, 280.0, 34.0)
	draw_texture_rect(tex_stat_plate, bar, false)
	var fill := bar.grow(-5)
	fill.size.x *= float(foe.hp) / float(foe.maxHp)
	draw_rect(fill, Color("8c241b"))
	draw_on_plate(font_title, bar, "%d / %d ОЗ" % [int(foe.hp), int(foe.maxHp)], 18, TEXT_CREAM)

	# Where the foe stands and what clings to it
	var light := eng.get_zone_lighting(int(s.battle.candle), foe_slot)
	var need: int = [2, 4, 5][foe_slot]
	var rows := [["candle" if light == "lit" else "skull", {
		"lit": "На свету. Замысел открыт" + (", удар слабее на 2." if int(s.battle.candle) >= 4 else ". С 4 Света удар ослабнет на 2."),
		"dusk": "В полумраке. На свет выйдет при %d Света." % need,
		"dark": ("Во тьме. Удар сильнее на %d, замысел скрыт." % eng.dark_attack(s) if eng.dark_attack(s) > 0 else "Во тьме. Замысел скрыт, но вас тьма не выдаёт: удар обычный.") + " На свет выйдет при %d Света." % need
	}[light], "zones"]]
	for field in ["ward", "blight", "burn", "threaded", "daze"]:
		if foe[field]:
			var id: String = "thread" if field == "threaded" else field
			var said := tell(FOE_STATUS[id])
			if id != "thread": # "Яд 4 ранит..."
				said = said.insert(said.find(" "), " %d" % int(foe[field]))
			rows.append([id, said, id])
	var left := 92.0
	var ly := 370.0 - lift
	var lpx := 15 if rows.size() < 5 else 13
	var lw := 318.0 + more
	var was := grow
	var tall := func(words: String) -> float: return (lpx + 3.0) * big(lpx) / lpx * _line_count(words, lw, lpx) + 9.0
	while touch and grow > 0.0 and rows.reduce(func(sum, row): return sum + tall.call(row[1]) + 3.0, ly) > 612.0:
		grow = maxf(0.0, grow - 0.2)
	for row in rows:
		var h: float = tall.call(row[1])
		if register_btn("open_term", Rect2(left - 6.0, ly, lw + 50.0, h), row[2]):
			stain(cut(Rect2(left - 6.0, ly, lw + 50.0, h), 8.0), Color(GOLD, 0.12))
		draw_symbol(row[0], Vector2(left + 10.0, ly + h * 0.5), 10.0)
		draw_story_text(font_body, Vector2(left + 32.0, ly + big(lpx) + 2.0), lw, row[1], lpx, lpx + 3.0, 1.0, TEXT_CREAM)
		ly += h + 3.0
	grow = was
	_page_close(cx)

	var x := 508.0 + more
	var w := page_r.end.x - 46.0 - x
	draw_line(Vector2(x - 24.0, 72.0), Vector2(x - 24.0, 648.0), Color(GOLD_DIM, 0.5), 1.0)
	pen(font_title, Vector2(x, 98.0), String(foe.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, GOLD_BRIGHT)
	var rank := "Босс акта" if boss else ("Страж" if DataScript.ENEMIES[foe.id].get("elite", false) else "Нечисть")
	pen(font_body, Vector2(x, 98.0), rank, HORIZONTAL_ALIGNMENT_RIGHT, w, 16, GOLD)
	var y := draw_story_text(font_body, Vector2(x, 130.0), w, lore[0], 18, 24.0, 1.0, TEXT_MUTED)

	var it := eng.enemy_intent(s, foe_slot)
	y = _sheet_head(x, y, "Что сделает сейчас")
	if it.shrouded:
		y = draw_story_text(font_body, Vector2(x, y), w, "Замысел скрыт тьмой. Нажмите «Светить» под врагом или добавьте Света.", 16, 20.0, 1.0, FROST)
	else:
		var deeds := _move_blocks(int(it.dmg), eng.foe_move(s, foe_slot), int(it.mad))
		if not deeds.is_empty():
			deeds[0].sep = " "
		y = draw_blocks(Rect2(x, y, w, 0), [lead_block(String(it.label) + ":")] + deeds, 17, 22.0, TEXT_CREAM, false)
		if not it.why.is_empty():
			y = draw_story_text(font_body, Vector2(x, y + (30.0 if touch else 21.0)), w, "Обычный урон %d, поправки: %s." % [int(it.base), ", ".join(it.why)], 16, 19.0, 1.0, TEXT_MUTED)
	y = _sheet_head(x, y, "Как биться")
	sheet_end = maxf(draw_story_text(font_body, Vector2(x, y), w, lore[1], 17, 22.0, 1.0, Color("bde3ad")), ly + 28.0)

func _sheet_head(x: float, y: float, title: String) -> float:
	pen(font_title, Vector2(x, y + 36.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD)
	return y + (66.0 if touch else 60.0)

# What the word is worth right now
func _term_now(id: String) -> String:
	if s.is_empty():
		return ""
	if id == "omen":
		return "Сейчас: «%s»" % DataScript.OMENS[s.omen].name if s.get("omen", "") != "" else "Сейчас знамения нет"
	if id == "hp":
		return "Сейчас: %d из %d" % [int(s.hp), int(s.maxHp)]
	if id in ["madness", "sides"]:
		return "Сейчас: Морок %d, рука на %s" % [int(s.madness), "Изнанке" if eng.is_iznanka(s) else "Лике"]
	if s.get("battle", {}).is_empty():
		return ""
	var b: Dictionary = s.battle
	match id:
		"will": return "Сейчас: %d из %d" % [int(b.will), int(b.maxWill)] + ("" if int(b.nextWill) == 0 else ", в следующий ход %+d" % int(b.nextWill))
		"ward": return "Сейчас: %d" % int(b.ward)
		"candle", "zones": return "Сейчас: %d из 5" % int(b.candle) + ("" if eng.dark_attack(s) > 0 else ". Шептунью враги из тьмы сильнее не бьют")
		"turn": return "Сейчас: ход %d, сыграно карт: %d" % [int(b.turn), int(b.playedThisTurn)]
		"draw": return "Сейчас: в колоде %d, в сбросе %d" % [b.drawPile.size(), b.discardPile.size()]
		"phobia": return "Сейчас в бою: %d" % eng.count_phobias(s)
	return ""

func _draw_term_sheet() -> void:
	_page_back()
	var term: Dictionary = LoreScript.TERMS[term_id]
	var aside := 354.0 if touch else 318.0
	var topics := []
	for i in LoreScript.TERM_GROUPS.size():
		var group: Dictionary = LoreScript.TERM_GROUPS[i]
		var active: bool = term_id in group.ids
		if active:
			topics = group.ids
		var cell := (aside - 16.0) * 0.5
		var tab := Rect2(82.0 + (i % 2) * cell, 69.0 + (i / 2) * 54.0, cell - 6.0, 50.0)
		var over := register_btn("open_term", tab, term_id if active else group.ids[0])
		draw_clasp_button(tab, group.name, active, true, over, 18)
	for i in topics.size():
		var id: String = topics[i]
		if id == "hero" and s.is_empty():
			continue
		var r := Rect2(82.0, 190.0 + i * 64.0, aside - 20.0, 60.0)
		var hov := register_btn("open_term", r, id)
		var here := id == term_id
		if here or hov:
			stain(cut(r, 7.0), Color(CRIMSON_BRIGHT, 0.28) if here else Color(GOLD, 0.14))
		var item: Dictionary = LoreScript.TERMS[id]
		draw_symbol(item.icon, Vector2(r.position.x + 26.0, r.get_center().y), 13.0)
		pen(font_title, Vector2(r.position.x + 52.0, r.get_center().y + sit(19)), item.name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60.0, 19, GOLD_BRIGHT if here or hov else TEXT_CREAM)
	draw_line(Vector2(82.0 + aside, 72.0), Vector2(82.0 + aside, 648.0), Color(GOLD_DIM, 0.5), 1.0)

	var x := 82.0 + aside + (36.0 if touch else 48.0)
	var w := page_r.end.x - (40.0 if touch else 60.0) - x

	var title := String(term.name)
	var lead := String(term.short)
	var more: Array = term.more
	if term_id == "hero" and not s.is_empty():
		var cls := EngineScript.kit_class(s.classId, int(s.get("kit", 0)))
		title = cls.name
		lead = cls.desc
		more = [["oklad", String(cls.passive)], [DataScript.SUITS[cls.suit].icon, say("Приём «%s», клавиша R. %s") % [cls.relic_name, cls.relic_desc]]]
	elif term_id == "omen" and s.get("omen", "") != "":
		lead = "В этом походе: %s. Действует до самого конца." % DataScript.OMENS[s.omen].desc
	_draw_medallion(Vector2(x + 38.0, 118.0), 38.0, String(term.icon), "", true)
	pen(font_title, Vector2(x + 96.0, 114.0), title, HORIZONTAL_ALIGNMENT_LEFT, w - 96.0, 32, GOLD_BRIGHT)
	pen(font_body, Vector2(x + 96.0, 142.0), _term_now(term_id), HORIZONTAL_ALIGNMENT_LEFT, w - 96.0, 16, GOLD)
	var was := grow
	# Reserve the bottom of the sheet for the Back button, including multi-line examples.
	while touch and grow > 0.0:
		var bottom := 262.0 + (_line_count(lead, w, 19) - 1) * 26.0 * big(19) / 19.0
		for row in more:
			var lines := _line_count(row[1], w - 62.0, 17)
			bottom += (10.0 if lines < 2 else (lines - 1) * 22.0 * big(17) / 17.0) + 46.0
		if bottom - 46.0 <= 600.0:
			break
		grow = maxf(0.0, grow - 0.2)
	var y := draw_story_text(font_body, Vector2(x, 196.0), w, lead, 19, 26.0, 1.0, TEXT_CREAM) + 22.0
	draw_trim_divider(Vector2(x + w * 0.5, y), w * 0.8, GOLD_DIM)
	y += 44.0
	for row in more:
		_draw_medallion(Vector2(x + 24.0, y + 4.0), 21.0, String(row[0]))
		sheet_end = draw_story_text(font_body, Vector2(x + 62.0, y + (0.0 if _line_count(row[1], w - 62.0, 17) > 1 else 10.0)), w - 62.0, row[1], 17, 22.0, 1.0, TEXT_CREAM)
		y = maxf(sheet_end, y + 10.0) + 46.0
	grow = was
	_page_close(x + w * 0.5)

func _draw_deck_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.88))
	var sheet := Rect2(38.0, 36.0, size.x - 76.0, size.y - 72.0)
	plaque(sheet)
	var codex := overlay == "codex"
	pen(font_title, Vector2(76.0, 86.0), "%s (карт: %d)" % [deck_overlay_title, deck_overlay_cards.size()] + ("" if codex else " · Нажмите карту для осмотра"), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD_BRIGHT)
	if codex:
		var rf := Rect2(sheet.end.x - 440.0, 54.0, 244.0, 42.0)
		draw_clasp_button(rf, "Открытия  %d / %d" % [Discoveries.unlocked(meta).size(), Discoveries.LIST.size()], false, true, register_btn("open_finds", rf), 17, "oklad")
	var rc := Rect2(sheet.end.x - 185.0, 54.0, 154.0, 42.0)
	draw_clasp_button(rc, "Закрыть", true, true, register_btn("close_overlay", rc), 16)

	var stride := clampf((size.x - 130.0) / 7.0, 164.0, 204.0) if touch else 164.0
	var csize := Vector2(146.0, 216.0) if touch else Vector2(132.0, 196.0)
	var cols := 7
	var first := grid_start("deck", deck_overlay_cards.size(), cols, 2, Vector2(size.x * 0.5, 610.0))
	for i in range(first, mini(first + cols * 2, deck_overlay_cards.size())):
		var vi := i - first
		var cc := Vector2(138.0 + (vi % cols) * stride, 214.0 + (vi / cols) * (232.0 if touch else 224.0))
		var approx := Rect2(cc - csize * 0.5, csize)
		var hov := register_btn("inspect_card_obj", approx, deck_overlay_cards[i])
		draw_physical_card(deck_overlay_cards[i], cc - Vector2(0, 6 if hov else 0), csize, 0.0, Vector2.ONE, {"hovered": hov, "reveal": true, "no_bookmark": true})

func _pick_need() -> int:
	if pick_mode == "purge":
		return 1
	return mini(2, s.deck.filter(func(c): return not c.isPhobia).size())

func _open_pick(mode: String) -> void:
	pick_mode = mode
	pick_sel.clear()
	grid_rows["deck"] = 0
	overlay = "pick"
	snd.play("page")

func _draw_pick_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.88))
	var sheet := Rect2(38.0, 36.0, size.x - 76.0, size.y - 72.0)
	plaque(sheet)
	var forge := pick_mode == "forge"
	var need := _pick_need()
	var title := "Усилить карты на 3 · выбрано %d из %d" % [pick_sel.size(), need]
	if not forge:
		title = "Какую карту удалить из колоды? За Фобию +6 ОЗ"
	pen(font_title, Vector2(76.0, 86.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GOLD_BRIGHT)
	var rc := Rect2(sheet.end.x - 185.0, 54.0, 154.0, 42.0)
	draw_clasp_button(rc, "Отмена", false, true, register_btn("close_overlay", rc), 16)

	var pool: Array[int] = []
	for i in s.deck.size():
		if not (forge and s.deck[i].isPhobia):
			pool.append(i)
	var stride := clampf((size.x - 130.0) / 7.0, 164.0, 204.0) if touch else 164.0
	var csize := Vector2(146.0, 216.0) if touch else Vector2(132.0, 196.0)
	var first := grid_start("deck", pool.size(), 7, 2, Vector2(size.x * 0.5 - 180.0, 610.0))
	for pi in range(first, mini(first + 14, pool.size())):
		var vi := pi - first
		var cc := Vector2(138.0 + (vi % 7) * stride, 214.0 + (vi / 7) * (232.0 if touch else 224.0))
		var hov := register_btn("pick_toggle", Rect2(cc - csize * 0.5, csize), pool[pi])
		draw_physical_card(s.deck[pool[pi]], cc, csize, 0.0, Vector2.ONE, {
			"selected": pick_sel.has(pool[pi]), "hovered": hov, "reveal": true, "no_bookmark": true
		})

	var ready := pick_sel.size() == need
	var r_ok := Rect2(sheet.end.x - 330.0, 584.0, 290.0, 52.0)
	var ok_txt := "Усилить" if forge else "Удалить · %d сер." % int(s.shop.purgePrice)
	draw_clasp_button(r_ok, ok_txt, ready, ready, register_btn("pick_confirm", r_ok), 19, "burn")

func _open_codex() -> void:
	var all := []
	var known := Discoveries.unlocked(meta)
	for ch in meta.get("chimeras", []):
		all.append(ch)
	for k in DataScript.CARDS:
		if not DataScript.CARDS[k].get("isToken", false) and (not DataScript.CARDS[k].get("found", false) or k in known):
			all.append(eng.make_card(k))
	deck_overlay_cards = all
	deck_overlay_title = "Коллекция · Походов: %d, побед: %d" % [int(meta.get("runs", 0)), int(meta.get("wins", 0))]
	grid_rows["deck"] = 0
	overlay = "codex"

func _draw_finds_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.88))
	var sheet := Rect2(64.0, 36.0, size.x - 128.0, size.y - 72.0)
	plaque(sheet)
	pen(font_title, Vector2(104.0, 86.0), "Открытия", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, GOLD_BRIGHT)
	pen(font_body, Vector2(250.0, 85.0), "Копятся во всех походах, даже проигранных. Найденное встречается в наградах, лавках и на тропе.", HORIZONTAL_ALIGNMENT_LEFT, sheet.end.x - 450.0, 15, TEXT_MUTED)
	var rc := Rect2(sheet.end.x - 180.0, 52.0, 150.0, 42.0)
	draw_clasp_button(rc, "Закрыть", true, true, register_btn("close_overlay", rc), 16)
	var sums := Discoveries.totals(meta)
	var cw := (sheet.size.x - 76.0) * 0.5
	for i in Discoveries.LIST.size():
		var d: Dictionary = Discoveries.LIST[i]
		var have := mini(int(sums[d.stat]), int(d.need))
		var open: bool = have >= int(d.need)
		var r := Rect2(sheet.position.x + 32.0 + (i % 2) * (cw + 12.0), 106.0 + (i / 2) * 71.0, cw, 66.0)
		draw_board(r, false, false, open)
		var at := Vector2(r.position.x + 40.0, r.get_center().y)
		if open and d.kind == "card":
			var art := card_tex_and_rect(DataScript.CARDS[d.id].art)
			draw_circle_painting(art[0], art[1], at, 28.0, GOLD_BRIGHT)
			register_btn("inspect_card_obj", r, eng.make_card(d.id))
		elif open and d.kind == "event":
			var ev: Dictionary = DataScript.EVENTS.filter(func(e): return e.id == d.id)[0]
			draw_circle_painting(tex_events3, atlas_cell_rect(tex_events3, 2, 2, ev.art[1], ev.art[2], 0.05), at, 28.0, GOLD_BRIGHT)
		else:
			_draw_medallion(at, 27.0, String(d.id) if open and d.kind == "oklad" else "oklad", "" if open else "?", open)
		pen(font_title, Vector2(r.position.x + 82.0, r.position.y + 31.0), "%s «%s»" % [Discoveries.KINDS[d.kind], Discoveries.title(d, DataScript)] if open else "%s · ещё не найден%s" % [Discoveries.KINDS[d.kind], "" if d.kind == "oklad" else "а"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GOLD_BRIGHT if open else TEXT_CREAM)
		pen(font_body, Vector2(r.position.x + 82.0, r.position.y + 54.0), "%s: %d из %d" % [Discoveries.TASKS[d.stat], have, int(d.need)], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD if open else TEXT_MUTED)

func _draw_rulebook_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.88))
	var sheet := Rect2(64.0, 44.0, size.x - 128.0, size.y - 88.0)
	plaque(sheet)

	pen(font_title, Vector2(106.0, 96.0), say("Как играть [F1]"), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, GOLD_BRIGHT)
	var topics := Rect2(sheet.end.x - 432.0, 56.0, 226.0, 50.0)
	draw_clasp_button(topics, "Все значки", false, true, register_btn("open_term", topics, "turn"), 17, "eye")
	var rc := Rect2(sheet.end.x - 188.0, 60.0, 152.0, 42.0)
	draw_clasp_button(rc, "Закрыть", false, true, register_btn("close_overlay", rc), 16)

	var pages: Array = StoryScript.RULEBOOK_PAGES
	var tidx := clampi(rulebook_tab, 0, pages.size() - 1)
	var tab_h := 54.0 if touch else 42.0
	var tw := (sheet.size.x - 84.0 - (pages.size() - 1) * 10.0) / float(pages.size())
	for i in pages.size():
		var pg_tab: Dictionary = pages[i]
		var tr := Rect2(sheet.position.x + 42.0 + i * (tw + 10.0), 118.0 - (6.0 if touch else 0.0), tw, tab_h)
		var tab := String(pg_tab.tab)
		draw_clasp_button(tr, tell(tab).get_slice(". ", 1) if touch else tab, i == tidx, true, register_btn("pick_rule_tab", tr, i), 15, "" if touch else String(pg_tab.icon))

	var pg: Dictionary = pages[tidx]
	var leaf := Rect2(sheet.position.x + 30.0, 170.0, sheet.size.x - 60.0, 436.0 if touch else 424.0)
	draw_nine_slice(tex_parchment, leaf, 60.0, 26.0)
	var fig := Rect2(leaf.position.x + 26.0, leaf.position.y + 26.0, 290.0 if touch else 256.0, leaf.size.y - 52.0)
	_draw_rule_figure(tidx, fig)
	draw_line(Vector2(fig.end.x + 14.0, fig.position.y), Vector2(fig.end.x + 14.0, fig.end.y), Color(GOLD_DIM, 0.5), 1.0)

	var gx := fig.end.x + 34.0
	var cw := (leaf.end.x - 26.0 - gx) * 0.5
	pen(font_title, Vector2(gx, leaf.position.y + (42.0 if touch else 48.0)), String(pg.title), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, GOLD_BRIGHT)
	var rules: Array = pg.rules
	var top := 56.0 if touch else 70.0
	var step := (leaf.size.y - top - 22.0) / ceilf(rules.size() * 0.5)
	for i in rules.size():
		var at := Vector2(gx + (i % 2) * cw, leaf.position.y + top + (i / 2) * step)
		_draw_medallion(at + Vector2(24.0, 26.0), 21.0, String(rules[i][0]))
		pen(font_title, at + Vector2(56.0, 15.0 if touch else 17.0), String(rules[i][1]), HORIZONTAL_ALIGNMENT_LEFT, cw - 66.0, 19, GOLD)
		draw_story_text(font_body, at + Vector2(56.0, 40.0 if touch else 37.0), cw - (62.0 if touch else 70.0), String(rules[i][2]), 16, 18.0, 1.0, TEXT_CREAM, step - 56.0)

	# Bottom Tutorial Action Bar
	if menu_mode != "":
		var r_start_tut := Rect2(sheet.get_center().x - 210.0, sheet.end.y - 68.0, 420.0, 48.0)
		draw_clasp_button(r_start_tut, "Начать с подсказками →", true, true, register_btn("start_tutorial_run", r_start_tut), 18, "candle")
	elif not s.is_empty():
		var tut_active := bool(s.get("tutorial", false))
		var r_reenable := Rect2(sheet.get_center().x - 195.0, sheet.end.y - (64.0 if touch else 66.0), 390.0, 50.0 if touch else 44.0)
		draw_clasp_button(r_reenable, "Выключить подсказки" if tut_active else "Включить подсказки", tut_active, true, register_btn("toggle_run_tutorial", r_reenable), 16, "candle")

# A picture for each rulebook page, built from the real cards and rules
func _draw_rule_figure(page: int, r: Rect2) -> void:
	var cx := r.get_center().x
	var plain := {"reveal": true, "no_bookmark": true, "iznanka": false}
	var caption := func(y: float, text: String, col := TEXT_CREAM) -> void: draw_fit_text(font_body, Vector2(cx, y), text, 16, r.size.x, col)
	var air := 5.0 if touch else 0.0 # between the lines of a caption
	match page:
		0:
			var card := sample_engine.make_card("board_strike")
			var c := Vector2(cx, r.position.y + 140.0)
			draw_physical_card(card, c, Vector2(168.0, 248.0), 0.0, Vector2.ONE, plain)
			var cost := eng.card_cost(s, card)
			var damage := eng.card_damage(s, card, card.face.fx)
			caption.call(r.position.y + 300.0, "Цена в ромбе · %d" % cost, GOLD_BRIGHT)
			caption.call(r.position.y + 330.0 + air, "Меч · %d урона" % damage, Color("f39a8e"))
			caption.call(r.position.y + 360.0 + air * 2.0, "Через 5 щита пройдёт %d" % maxi(0, damage - 5), FROST)
		1:
			caption.call(r.position.y + 12.0, "Кого видно при разном Свете", GOLD)
			for row in 5:
				var light := 5 - row
				var y := r.position.y + 50.0 + row * 60.0
				draw_symbol("candle", Vector2(r.position.x + 20.0, y), 11.0)
				draw_centered_text(font_title, Vector2(r.position.x + 50.0, y + 8.0), str(light), 24, GOLD_BRIGHT)
				for slot in 3:
					var state := sample_engine.get_zone_lighting(light, slot)
					var c := Vector2(r.position.x + 104.0 + slot * 58.0, y)
					if state == "lit":
						draw_aureole(c, 23.0, Color(GOLD_BRIGHT, 0.5), 0.0)
					draw_circle_painting(tex_foes, atlas_cell_rect(tex_foes, 4, 3, slot, 0, 0.1), c, 21.0, GOLD_BRIGHT if state == "lit" else GOLD_DIM)
					if state != "lit":
						draw_circle(c, 21.0, Color(0.01, 0.01, 0.02, 0.5 if state == "dusk" else 0.9))
					if state == "dark":
						draw_centered_text(font_title, c + Vector2(0, 8), "?", 22, TEXT_MUTED)
			caption.call(r.position.y + 344.0, "яркий — на свету, тусклый —", TEXT_MUTED)
			caption.call(r.position.y + 364.0 + air, "в полумраке, знак ? — во тьме", TEXT_MUTED)
		2:
			var card := sample_engine.make_card("sin_gulp")
			var cs := Vector2(118.0, 172.0)
			draw_physical_card(card, Vector2(cx - 64.0, r.position.y + 116.0), cs, -0.03, Vector2.ONE, plain)
			draw_physical_card(card, Vector2(cx + 64.0, r.position.y + 116.0), cs, 0.03, Vector2.ONE, {"reveal": true, "no_bookmark": true, "iznanka": true})
			var bar := Rect2(r.position.x + 8.0, r.position.y + 256.0, r.size.x - 16.0, 16.0)
			draw_texture_rect(tex_stat_plate, bar.grow(4.0), false)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * 0.5, bar.size.y)), Color("4d7f94"))
			draw_rect(Rect2(bar.get_center().x, bar.position.y, bar.size.x * 0.5, bar.size.y), CRIMSON)
			for mark in [0, 50, 100]:
				draw_centered_text(font_title, Vector2(bar.position.x + 8.0 + (bar.size.x - 16.0) * mark / 100.0, bar.position.y - 9.0), str(mark), 17, GOLD_BRIGHT)
			draw_centered_text(font_body, Vector2(bar.position.x + bar.size.x * 0.25, bar.end.y + 22.0), "Лик", 15, Color("9ccfe0"))
			draw_centered_text(font_body, Vector2(bar.position.x + bar.size.x * 0.75, bar.end.y + 22.0), "Изнанка", 15, Color("ff9caa"))
			caption.call(r.position.y + 334.0, "Одна карта, две стороны.")
			caption.call(r.position.y + 354.0 + air, "Сторону выбирает Морок.")
		3:
			var one := sample_engine.make_card("board_strike")
			var two := sample_engine.make_card("linen_ward")
			var cs := Vector2(100.0, 146.0)
			draw_physical_card(one, Vector2(cx - 68.0, r.position.y + 78.0), cs, -0.03, Vector2.ONE, plain)
			draw_physical_card(two, Vector2(cx + 68.0, r.position.y + 78.0), cs, 0.03, Vector2.ONE, plain)
			draw_centered_text(font_title, Vector2(cx, r.position.y + 90.0), "+", 34, GOLD_BRIGHT)
			draw_symbol("thread", Vector2(cx, r.position.y + 170.0), 13.0)
			draw_physical_card(sample_engine.stitch_cards(one, two, "", false, true), Vector2(cx, r.position.y + 274.0), Vector2(124.0, 180.0), 0.0, Vector2.ONE, plain)
		4:
			caption.call(r.position.y + 12.0, "Один акт", GOLD)
			var last := Vector2.ZERO
			for i in 6:
				var c := Vector2(cx + (-46.0 if i % 2 == 0 else 46.0), r.position.y + 330.0 - i * 54.0)
				if i == 5:
					c.x = cx
				if i > 0:
					draw_dashed_line(last, c, GOLD_DIM, 2.0, 6.0)
				last = c
			for i in 6:
				var c := Vector2(cx + (-46.0 if i % 2 == 0 else 46.0), r.position.y + 330.0 - i * 54.0)
				if i == 5:
					c.x = cx
				_draw_medallion(c, 25.0 if i == 5 else 18.0, "skull" if i == 5 else "", "" if i == 5 else str(i + 1), i == 5)
			pen(font_body, Vector2(cx + 36.0, r.position.y + 66.0), "босс", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffb3a6"))

# The same community doors as in the other StillCraft apps; nothing is opened until a button is pressed
const STILLCRAFT := [
	["Сообщить о баге", "https://t.me/ArcaneWhisperBot?start=bug_blackicon"],
	["Предложить идею", "https://t.me/ArcaneWhisperBot?start=wish_blackicon"],
	["Подписаться на обновления", "https://t.me/ArcaneWhisperBot?start=f_blackicon"],
	["Чат StillCraft", "https://t.me/+Q4gFEDk8O842OGVi"],
	["Исходный код", "https://github.com/bigdevwhale/black-icon"]
]

func _draw_settings_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.015, 0.86))
	var sheet := Rect2(size.x * 0.5 - 540.0, size.y * 0.5 - 285.0, 1080.0, 570.0)
	plaque(sheet)
	var cx := sheet.get_center().x
	draw_centered_text(font_title, Vector2(cx, sheet.position.y + 58.0), "Настройки", 32, GOLD_BRIGHT)
	draw_trim_divider(Vector2(cx, sheet.position.y + 80.0), 320.0, GOLD_DIM)
	var left := sheet.position.x + 48.0
	var top := sheet.position.y + 112.0
	var tall := 56.0 if touch else 48.0

	var rows := [["music", "Музыка", snd.music_vol], ["sfx", "Звуки", snd.sfx_vol]]
	for i in rows.size():
		var y := top + 28.0 + i * 72.0
		pen(font_title, Vector2(left, y + 7.0), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, 112.0, 21, TEXT_CREAM)
		var minus := Rect2(left + (116.0 if touch else 122.0), y - (27.0 if touch else 21.0), 60.0 if touch else 52.0, 54.0 if touch else 42.0)
		draw_clasp_button(minus, "−", false, rows[i][2] > 0.0, register_btn("set_volume", minus, [rows[i][0], -0.1]), 38 if touch else 20)
		var bar := Rect2(left + 188.0, y - 9.0, 180.0, 18.0)
		register_btn("drag_volume", bar.grow(8.0), [rows[i][0], bar])
		draw_rect(bar, Color("0b0806"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(rows[i][2]), bar.size.y)), CRIMSON)
		draw_rect(bar, GOLD_DIM, false, 1.4)
		var plus := Rect2(left + 380.0, y - (27.0 if touch else 21.0), 60.0 if touch else 52.0, 54.0 if touch else 42.0)
		draw_clasp_button(plus, "+", false, rows[i][2] < 1.0, register_btn("set_volume", plus, [rows[i][0], 0.1]), 38 if touch else 20)
		draw_centered_text(font_body, Vector2(left + 472.0, y + 6.0), "%d%%" % roundi(float(rows[i][2]) * 100.0), 17, GOLD_BRIGHT)
	var r_mute := Rect2(left, top + 144.0, 244.0, tall)
	draw_clasp_button(r_mute, "Весь звук: Выкл" if snd.muted else "Весь звук: Вкл", snd.muted, true, register_btn("toggle_sound", r_mute), 17, "bell")
	var r_full := Rect2(left + 256.0, top + 144.0, 244.0, tall)
	if touch: # a phone game is always full screen
		draw_clasp_button(r_full, "Вибрация: Вкл" if haptics else "Вибрация: Выкл", haptics, true, register_btn("toggle_haptics", r_full), 17)
	else:
		draw_clasp_button(r_full, "В окне [F11]" if _is_fullscreen() else "Весь экран [F11]", false, true, register_btn("toggle_fullscreen", r_full), 17, "oklad")
	pen(font_title, Vector2(left, top + 246.0), "Язык игры", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, TEXT_CREAM)
	for i in 2:
		var code: String = ["ru", "en"][i]
		var r_lang := Rect2(left + i * 256.0, top + 262.0, 244.0, tall)
		draw_clasp_button(r_lang, ["Русский", "English"][i], lang == code, true, register_btn("set_lang", r_lang, code), 18)

	# StillCraft: where to write about the game
	draw_line(Vector2(cx + 30.0, top), Vector2(cx + 30.0, top + 330.0), Color(GOLD_DIM, 0.5), 1.0)
	var side := Rect2(cx + 58.0, top, sheet.end.x - cx - 106.0, 330.0)
	draw_centered_text(font_title, Vector2(side.get_center().x, top + 20.0), "StillCraft", 24, GOLD_BRIGHT)
	draw_fit_text(font_body, Vector2(side.get_center().x, top + 48.0), "Всё идёт через бота StillCraft в Telegram.", 15, side.size.x, TEXT_MUTED)
	var half := (side.size.x - 12.0) * 0.5
	for i in STILLCRAFT.size():
		var r_link := Rect2(side.position.x, top + 66.0 + i * 68.0, side.size.x, tall)
		if i > 2: # the last two share a row
			r_link = Rect2(side.position.x + (i - 3) * (half + 12.0), top + 66.0 + 3 * 68.0, half, tall)
		draw_clasp_button(r_link, STILLCRAFT[i][0], false, true, register_btn("open_link", r_link, STILLCRAFT[i][1]), 17)
	var r_close := Rect2(cx - 120.0, sheet.end.y - 86.0, 240.0, 54.0)
	draw_clasp_button(r_close, "Закрыть", true, true, register_btn("close_overlay", r_close), 19)

func _set_volume(kind: String, value: float) -> void:
	value = snappedf(clampf(value, 0.0, 1.0), 0.05)
	if kind == "music":
		snd.music_vol = value
	else:
		snd.sfx_vol = value
	snd.play("button")
	_save_settings()

# ==================== INPUT & GESTURES ====================
func _gui_input(event: InputEvent) -> void:
	if not replay.is_empty() and event is InputEventMouseButton:
		if event.pressed:
			_finish_replay()
		return
	if not sew_card.is_empty():
		if event is InputEventMouseButton and event.pressed:
			_skip_sewing()
		return
	if event is InputEventMouseMotion:
		var prev_mp := mouse_pos
		mouse_pos = event.position
		if touch:
			_finger_move()
		# Passing cursor near the tabletop candle gently fans the living flame!
		var candle_wick := Vector2(101, 135)
		if mouse_pos.distance_to(candle_wick) < 150.0:
			var dx := clampf((mouse_pos.x - prev_mp.x) * 0.012, -0.45, 0.45)
			add_flame_gust(dx)
		if selected_card_idx >= 0 and overlay == "":
			for k in enemy_rects:
				if enemy_rects[k].has_point(mouse_pos):
					target_enemy_slot = int(k)

	elif event is InputEventMouseButton:
		mouse_pos = event.position
		if touch and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_finger_down()
			else:
				_finger_up()
			return
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if dragging_card:
				dragging_card = false
				selected_card_idx = -1
				return
			if overlay != "":
				_close_overlay()
				return
			if menu_mode == "" and boss_page == "" and String(s.get("screen", "")) == "battle":
				for hb in hand_hitboxes:
					if hb.rect.has_point(mouse_pos):
						_open_inspect_for_hand(int(hb.idx))
						return
				for k in enemy_rects:
					if enemy_rects[k].has_point(mouse_pos):
						_open_foe(int(k))
						return
			selected_card_idx = -1
			dragging_card = false
			return

		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var key := "work" if overlay == "" else "deck"
			grid_rows[key] = int(grid_rows[key]) + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return

		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_on_left_press()
			else:
				_on_left_release()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if not replay.is_empty():
			_finish_replay()
			return
		if not sew_card.is_empty():
			_skip_sewing()
			return
		if event.keycode == KEY_F11:
			_trigger_action("toggle_fullscreen", null)
			return
		if event.keycode == KEY_F1:
			selected_card_idx = -1
			dragging_card = false
			overlay = "" if overlay == "rulebook" else "rulebook"
			snd.play("page")
			return
		if event.keycode == KEY_ESCAPE:
			if overlay != "":
				_close_overlay()
			elif preview_flip:
				preview_flip = false
			elif selected_card_idx >= 0:
				selected_card_idx = -1
				dragging_card = false
		elif overlay == "" and menu_mode == "pilgrim" and event.keycode in [KEY_LEFT, KEY_RIGHT]:
			_trigger_action("pick_class", posmod(chosen_class_idx + (1 if event.keycode == KEY_RIGHT else -1), DataScript.CLASSES.size()))
		elif overlay == "" and menu_mode == "pilgrim" and event.keycode == KEY_ENTER:
			_trigger_action("start_run", null)
		elif overlay == "" and menu_mode == "prologue" and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_trigger_action("prologue_next", null)
		elif overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "class_intro" and int(s.get("introStage", 0)) == 0 and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_trigger_action("advance_class_intro", null)
		elif overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "chapter" and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_trigger_action("leave_chapter", null)
		elif overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "fate" and event.keycode in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]:
			s.selectedLand = posmod(int(s.get("selectedLand", 0)) + (1 if event.keycode in [KEY_RIGHT, KEY_DOWN] else -1), s.landChoices.size())
			land_touched = true
			snd.play("button")
		elif overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "fate" and event.keycode == KEY_ENTER:
			_enter_chosen_land(int(s.get("selectedLand", 0)))
		elif overlay == "" and menu_mode == "" and boss_page != "":
			if event.keycode in [KEY_SPACE, KEY_ENTER]:
				_trigger_action("face_boss", null)
		elif overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "battle":
			if preview_flip and event.keycode != KEY_F:
				show_toast("Режим осмотра. Вернитесь клавишей F или Esc.")
			elif event.keycode in [KEY_SPACE, KEY_E]:
				_do_end_turn()
			elif event.keycode in [KEY_TAB, KEY_RIGHT]:
				_cycle_target(1)
			elif event.keycode == KEY_LEFT:
				_cycle_target(-1)
			elif event.keycode == KEY_F:
				_toggle_preview()
				add_flame_gust(0.55)
				snd.play("flip")
				_advance_tutorial("battle_iznanka")
			elif event.keycode == KEY_R:
				_trigger_action("use_relic", null)
			elif event.keycode >= KEY_1 and event.keycode <= KEY_8:
				var idx := int(event.keycode - KEY_1)
				if idx < s.battle.hand.size():
					_try_play_hand_card(idx, target_enemy_slot)

func _toggle_preview() -> void:
	selected_card_idx = -1
	dragging_card = false
	preview_flip = not preview_flip

func _close_overlay() -> void:
	if overlay == "term": # back to the card or the foe the word came from
		overlay = term_return
		term_return = ""
	else:
		overlay = inspect_return if overlay == "inspect" else ""
		inspect_return = ""
	snd.play("page")

func _open_inspect_for_hand(idx: int) -> void:
	if idx < 0 or idx >= s.battle.hand.size():
		return
	selected_card_idx = -1
	dragging_card = false
	inspect_return = ""
	var c: Dictionary = s.battle.hand[idx]
	if c.isMimic and not c.disguise.is_empty():
		c.disguise = {}
		save_state()
		show_toast("Пламя свечи разоблачило Фобию: Двойник!")
	inspect_card = c
	overlay = "inspect"
	add_flame_gust(0.45)
	snd.play("candle_up")
	_advance_tutorial("battle_iznanka")

# ==================== A FINGER INSTEAD OF A MOUSE ====================
# What a cursor learns by hovering, a finger learns by holding. So a tap acts when the finger is lifted,
# a hold only shows, and a finger that has moved away does nothing.
const HOLD_TIME := 0.45
const FINGER_SLIP := 26.0
const FINGER_REACH := 20.0 # a touch this close to a button still counts as a touch on it
const EXACT_IDS := ["end_turn", "kindle_blood", "ring_bell", "click_enemy"] # costly or large: only a touch right on them
const SWIPE_ROW := 110.0
const HELD_IDS := ["snuff_candle", "kindle_blood", "use_relic", "toggle_flip", "ring_bell", "peek_foe", "pick_stitch_card", "pick_seal_card", "buy_card", "buy_oklad", "claim_reward_card", "toast_oklad"]
const HELD_CARD_IDS := ["pick_stitch_card", "pick_seal_card", "claim_reward_card"]
const STAY_IDS := ["select_land", "map_peek"] # the land under the finger stays described
var finger_at := Vector2.INF
var finger_raw := Vector2.INF # where the finger really came down; finger_at may be drawn to a button
var finger_time := 0.0
var held_felt := false # the tick of a hold has been given
var finger_slid := false
var swipe_y := 0.0

func _button_at(at: Vector2) -> String:
	for i in range(hitboxes.size() - 1, -1, -1):
		if hitboxes[i].rect.has_point(at):
			return String(hitboxes[i].id)
	return ""

func _hand_at(at: Vector2) -> int:
	for i in range(hand_hitboxes.size() - 1, -1, -1):
		if hand_hitboxes[i].rect.has_point(at):
			return int(hand_hitboxes[i].idx)
	return -1

# A fingertip is wider than the painted buttons, so a near miss is drawn to the closest one
func _finger_spot(at: Vector2) -> Vector2:
	if _button_at(at) != "" or _hand_at(at) >= 0:
		return at
	var best := FINGER_REACH
	var out := at
	for hb in hand_hitboxes: # the slit between two cards belongs to the nearer one
		var c: Rect2 = hb.rect
		var beside := Vector2(clampf(at.x, c.position.x + 1.0, c.end.x - 1.0), at.y)
		if at.y > c.position.y and at.y < c.end.y and at.distance_to(beside) < best:
			best = at.distance_to(beside)
			out = beside
	for hb in hitboxes:
		if hb.id in EXACT_IDS:
			continue
		var r: Rect2 = hb.rect
		var near := at.clamp(r.position + Vector2.ONE, r.end - Vector2.ONE)
		if at.distance_to(near) < best:
			best = at.distance_to(near)
			out = near
	return out

# A short tick under the finger. The view asks for it, so Android needs no vibration permission.
func _buzz(kind := 1) -> void: # 1 a key press, 0 a long press
	if not touch or not haptics or not Engine.has_singleton("AndroidRuntime"):
		return
	var runtime = Engine.get_singleton("AndroidRuntime")
	var activity = runtime.getActivity()
	if activity == null:
		return
	activity.runOnUiThread(runtime.createRunnableFromGodotCallable(func():
		activity.getWindow().getDecorView().performHapticFeedback(kind)))

# On a phone the seal is easy to brush: with Will left and a card to spend it on, it asks once
func _turn_wasted() -> bool:
	if not touch or not replay.is_empty() or s.battle.is_empty() or int(s.battle.will) <= 0:
		return false
	var key := "%d:%d:%d" % [int(s.battle.turn), int(s.battle.will), s.battle.hand.size()]
	if key == end_asked and clock - end_asked_at < 6.0:
		return false
	for card in s.battle.hand:
		var disp: Dictionary = card.disguise if not card.get("disguise", {}).is_empty() else card
		if not disp.isPhobia and not bool(card.get("webbed", false)) and eng.blood_price(s, disp) == 0:
			end_asked = key
			end_asked_at = clock
			return true
	return false

func _finger_down() -> void:
	finger_raw = mouse_pos
	mouse_pos = _finger_spot(mouse_pos)
	finger_at = mouse_pos
	finger_time = clock
	held_felt = false
	finger_slid = false
	swipe_y = mouse_pos.y
	if _button_at(mouse_pos) == "drag_volume":
		_on_left_press()

func _finger_move() -> void:
	if finger_at == Vector2.INF:
		return
	if _button_at(finger_at) == "drag_volume":
		_on_left_press()
		return
	if not finger_slid and mouse_pos.distance_to(finger_raw) > FINGER_SLIP:
		finger_slid = true
		var idx := _hand_at(finger_at) if _button_at(finger_at) == "" else -1
		if idx >= 0 and idx < s.battle.hand.size() and not preview_flip and overlay == "": # the card follows the finger
			selected_card_idx = idx
			dragging_card = true
			snd.play("card")
			_buzz()
	if not finger_slid: # a trembling finger stays where it was put
		mouse_pos = finger_at
	if finger_slid and not dragging_card and absf(mouse_pos.y - swipe_y) >= SWIPE_ROW:
		grid_rows["work" if overlay == "" else "deck"] += 1 if mouse_pos.y < swipe_y else -1
		swipe_y = mouse_pos.y

func _finger_up() -> void:
	var down := finger_at
	finger_at = Vector2.INF
	if down == Vector2.INF:
		return
	var id := _button_at(down)
	var stays := id in STAY_IDS
	if finger_slid:
		if dragging_card:
			var idx := selected_card_idx
			if idx < s.battle.hand.size() and (s.battle.hand[idx].target == "self" or eng.living_slots(s.battle).size() <= 1) and mouse_pos.y < size.y - 265.0:
				dragging_card = false
				_try_play_hand_card(idx, target_enemy_slot)
			else:
				_on_left_release()
	elif clock - finger_time >= HOLD_TIME and id in HELD_CARD_IDS and not tip_card.is_empty():
		_trigger_action("inspect_card_obj", tip_card) # the whole page, with every word explained
	elif clock - finger_time < HOLD_TIME or not (id in HELD_IDS or (id == "" and _hand_at(down) >= 0)):
		mouse_pos = down
		if id != "drag_volume":
			_on_left_press()
			_on_left_release()
	if not stays:
		mouse_pos = Vector2(-100, -100)

# The system "back": closes what is open, then leads to the cover, then leaves the game
func _go_back() -> void:
	if not replay.is_empty():
		_finish_replay()
	elif not sew_card.is_empty():
		_skip_sewing()
	elif overlay != "":
		_close_overlay()
	elif preview_flip:
		preview_flip = false
	elif selected_card_idx >= 0:
		selected_card_idx = -1
		dragging_card = false
	elif menu_mode == "cover":
		get_tree().quit()
	else:
		_trigger_action("goto_cover", null)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	elif what == NOTIFICATION_RESIZED and touch and is_inside_tree():
		_fit_cutout.call_deferred()

# Keep the whole play area clear of camera cutouts and the navigation bar.
func _fit_cutout() -> void:
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area()).intersection(Rect2(Vector2.ZERO, win))
	if not safe.has_area():
		return
	var k := get_viewport_rect().size / win
	_fit_play_area(Rect2(safe.position * k, safe.size * k))

func _fit_play_area(area: Rect2) -> void:
	# The layout needs 1280 × 720 even after insets. Control also maps touches to this local space.
	var fit := minf(1.0, minf(area.size.x / 1280.0, area.size.y / 720.0))
	var frame := get_viewport_rect().size
	var end := area.position + area.size / fit
	offset_left = area.position.x - anchor_left * frame.x
	offset_top = area.position.y - anchor_top * frame.y
	offset_right = end.x - anchor_right * frame.x
	offset_bottom = end.y - anchor_bottom * frame.y
	scale = Vector2.ONE * fit

func _on_left_press() -> void:
	for i in range(hitboxes.size() - 1, -1, -1):
		var hb: Dictionary = hitboxes[i]
		if hb.rect.has_point(mouse_pos):
			_trigger_action(String(hb.id), hb.payload)
			return
	if overlay in ["foe", "term", "inspect"] and not page_r.has_point(mouse_pos):
		_close_overlay()
		return

	# Clicking text during story reveal completes reveal immediately
	if overlay == "" and (menu_mode == "prologue" or (menu_mode == "" and (boss_page != "" or String(s.get("screen", "")) in ["class_intro", "chapter", "crossroad"]))):
		if story_reveal < 0.98:
			story_reveal = 1.0
			return

	if overlay == "" and menu_mode == "" and String(s.get("screen", "")) == "battle" and not s.battle.is_empty():
		for i in range(hand_hitboxes.size() - 1, -1, -1):
			var chb: Dictionary = hand_hitboxes[i]
			if chb.bookmark.grow(14.0 if touch else 0.0).has_point(mouse_pos):
				_open_inspect_for_hand(int(chb.idx))
				return
			if chb.rect.has_point(mouse_pos):
				var idx := int(chb.idx)
				if idx >= s.battle.hand.size():
					return
				if preview_flip:
					_open_inspect_for_hand(idx)
					return
				var card: Dictionary = s.battle.hand[idx]
				var alive := eng.living_slots(s.battle)
				if card.target == "self":
					var again := selected_card_idx == idx # a second tap puts it back
					selected_card_idx = -1 if again else idx
					dragging_card = not again
					snd.play("card")
				elif alive.size() <= 1 or selected_card_idx == idx:
					_try_play_hand_card(idx, target_enemy_slot)
				else:
					selected_card_idx = idx
					dragging_card = true
					snd.play("card")
				return

func _on_left_release() -> void:
	if dragging_card and selected_card_idx >= 0 and menu_mode == "" and String(s.get("screen", "")) == "battle":
		if _self_chosen(): # carried off the hand it is played, let go over the hand it stays chosen
			dragging_card = false
			if mouse_pos.y < size.y - 265.0:
				_try_play_hand_card(selected_card_idx, target_enemy_slot)
			return
		for k in enemy_rects:
			if enemy_rects[k].has_point(mouse_pos):
				_try_play_hand_card(selected_card_idx, int(k))
				dragging_card = false
				return
		if mouse_pos.y < size.y - 265.0:
			selected_card_idx = -1
	dragging_card = false

func _try_play_hand_card(idx: int, slot: int) -> void:
	if preview_flip:
		show_toast("Режим осмотра. Вернитесь клавишей F или Esc.")
		return
	if s.battle.is_empty() or idx < 0 or idx >= s.battle.hand.size():
		return
	var card: Dictionary = s.battle.hand[idx]
	var was_iz := eng.is_iznanka(s)
	var snapshot := _attack_snapshot()
	var res := eng.play_card(s, idx, slot)
	if not bool(res.ok):
		show_toast(String(res.msg))
		selected_card_idx = -1
		return

	selected_card_idx = -1
	_buzz()
	add_flame_gust(0.85 if card.target == "enemy" else -0.45)
	snd.play("card_play")
	if card.target == "enemy":
		snd.play("hit")
		shake_t = 0.85
	else:
		snd.play("ward")

	_show_impacts(snapshot)
	_advance_tutorial("battle_play")

	if not s.battle.is_empty() and was_iz != eng.is_iznanka(s):
		add_flame_gust(1.35)
		snd.play("flip")
		snd.start_drone(eng.is_iznanka(s))
	if String(s.get("screen", "")) in ["victory", "defeat"]:
		_record_end_meta()
	save_state()

# The rules settle the foes' turn at once, and it is saved at once. What the player then sees
# is a replay of the tape: "s" is a copy that catches up blow by blow, the real run waits in replay.final.
func _start_replay(past: Dictionary, beats: Array) -> void:
	past.battle.hand = past.battle.hand.filter(func(c): return c.seal == "wax" or eng.has_oklad(past, "stopped_pendulum"))
	replay = {"final": s, "beats": beats, "at": 0, "t": 0.0, "landed": false, "done": {}, "note": "Нечисть отвечает."}
	s = past
	_show_beat(beats[0])

func _show_beat(beat: Dictionary) -> void:
	var snapshot := _attack_snapshot()
	var lost := int(s.hp) - int(beat.hp)
	var gloom := int(beat.madness) - int(s.madness)
	s.hp = beat.hp
	s.madness = beat.madness
	s.battle.ward = beat.ward
	s.battle.candle = beat.candle
	s.battle.zones = beat.zones
	for hit in snapshot: # a foe's own Ward running out is not a wound
		hit.ward = int(s.battle.zones[hit.slot].get("ward", 0))
	_show_impacts(snapshot)
	var me := Vector2(101.0, size.y - 262.0) # rises fast enough to clear the way for the next blow
	if lost > 0:
		motion.spawn_float(me, "−%d ОЗ" % lost, Color("ff7466"), 118.0)
		shake_t = 0.8
		add_flame_gust(1.25)
		snd.play("hit")
	if gloom != 0:
		motion.spawn_float(Vector2(size.x - 101.0, 150.0), "%+d Морока" % gloom, Color("ffa2af") if gloom > 0 else FROST)
	if beat.has("fell"):
		replay.note = "%s погибает до своего хода." % beat.fell
	if not beat.has("it"):
		return
	replay.done[int(beat.slot)] = beat.it
	var parts: Array[String] = []
	if int(beat.it.dmg) > 0:
		parts.append("удар %d" % int(beat.it.dmg))
	if int(beat.blocked) > 0:
		parts.append("Щит принял %d" % int(beat.blocked))
		if lost <= 0:
			motion.spawn_float(me, "Щит −%d" % int(beat.blocked), FROST, 118.0)
			snd.play("ward")
	if int(beat.hurt) > 0:
		parts.append("−%d ОЗ" % int(beat.hurt))
	if int(beat.it.ward) > 0:
		parts.append("+%d щита себе" % int(beat.it.ward))
	if gloom != 0:
		parts.append("%+d Морока" % gloom)
	if beat.it.phobia:
		parts.append("Фобия в сброс")
	replay.note = "%s · %s: %s" % [beat.who, beat.it.name, ", ".join(parts)] if not parts.is_empty() else "%s · %s" % [beat.who, beat.it.name]

func _step_replay(delta: float) -> void:
	if replay.is_empty() or overlay != "":
		return
	replay.t += delta
	var next := int(replay.at) + 1
	if next >= replay.beats.size():
		if replay.t >= BLOW_REST:
			_finish_replay()
		return
	if not replay.landed and replay.t >= BLOW_LANDS:
		replay.landed = true
		_show_beat(replay.beats[next])
	if replay.t >= BLOW_TIME:
		replay.at = next
		replay.t = 0.0
		replay.landed = false

# Also the way to skip: any click or key brings the run to where it really stands
func _finish_replay() -> void:
	if replay.is_empty():
		return
	var shown := int(s.hp)
	var skipped: bool = int(replay.at) + (1 if replay.landed else 0) < replay.beats.size() - 1
	var end_hp := int(replay.beats.back().hp)
	s = replay.final
	replay = {}
	prediction_key = ""
	if skipped and end_hp < shown:
		motion.spawn_float(Vector2(101.0, size.y - 228.0), "−%d ОЗ" % (shown - end_hp), CRIMSON_BRIGHT)
		shake_t = 0.8
		snd.play("hit")
	if String(s.screen) == "battle" and not s.battle.is_empty():
		motion.reset_hand(s.battle.hand, clock)
	elif String(s.screen) in ["victory", "defeat"]:
		snd.play(String(s.screen))

# Which foe is striking right now, and how far its icon has lunged
func _striker() -> int:
	if replay.is_empty() or int(replay.at) + 1 >= replay.beats.size():
		return -1
	return int(replay.beats[int(replay.at) + 1].slot)

func _do_end_turn() -> void:
	if not replay.is_empty():
		_finish_replay()
		return
	selected_card_idx = -1
	preview_flip = false
	snd.play("wax_seal")
	add_flame_gust(0.65)
	_advance_tutorial("battle_end")

	var past: Dictionary = s.duplicate(true)
	eng.tape = []
	eng.end_turn(s)
	var beats: Array = eng.tape
	eng.tape = null
	if String(s.get("screen", "")) in ["victory", "defeat"]:
		_record_end_meta(true)
	save_state()
	if not beats.is_empty():
		_start_replay(past, beats)

func _record_end_meta(quiet := false) -> void:
	if s.get("endRecorded", false):
		return
	s.endRecorded = true
	Mastery.collect(meta, s)
	if String(s.get("screen", "")) == "victory":
		if not s.get("winCounted", false):
			meta.wins = int(meta.get("wins", 0)) + 1
		if int(s.act) > eng.LAST_ACT:
			meta.trueWins = int(meta.get("trueWins", 0)) + 1
	if not quiet:
		snd.play(String(s.screen))
	_note_discoveries()
	toast_queue.clear() # the last page lists all of it
	toast_timer = 0.0
	var ec := eng.extract_echo(s)
	if not ec.is_empty():
		meta.echo = ec
		var arr: Array = meta.get("chimeras", [])
		arr.append(ec)
		if arr.size() > 8:
			arr.pop_front()
		meta.chimeras = arr
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run_path))
	eng.save_json(meta_path, meta)

func _trigger_action(id: String, payload) -> void:
	_finish_replay()
	if preview_flip and id in ["ring_bell", "snuff_candle", "kindle_blood", "use_relic", "end_turn", "peek_foe"]:
		show_toast("Режим осмотра. Вернитесь клавишей F или Esc.")
		return
	match id:
		"goto_pilgrim_or_prologue":
			if not bool(meta.get("seen_prologue", false)):
				prologue_idx = 0
				prologue_lead_to_pilgrim = true
				story_reveal = 0.0
				menu_mode = "prologue"
				snd.play("page")
			else:
				s = {} # saved on the way to the cover; its oklads must not change the cards shown here
				menu_mode = "pilgrim"
				snd.play("button")
		"open_prologue":
			prologue_idx = 0
			prologue_lead_to_pilgrim = false
			story_reveal = 0.0
			menu_mode = "prologue"
			snd.play("page")
		"prologue_prev":
			prologue_idx = maxi(0, prologue_idx - 1)
			story_reveal = 0.0
			snd.play("page")
		"prologue_next":
			if story_reveal < 0.96:
				story_reveal = 1.0
				return
			if prologue_idx < StoryScript.PROLOGUE_SLIDES.size() - 1:
				prologue_idx += 1
				story_reveal = 0.0
				add_flame_gust(0.55)
				snd.play("page")
			else:
				_trigger_action("finish_prologue", null)
		"finish_prologue":
			meta.seen_prologue = true
			eng.save_json(meta_path, meta)
			if prologue_lead_to_pilgrim:
				s = {}
			menu_mode = "pilgrim" if prologue_lead_to_pilgrim else "cover"
			snd.play("page")
		"goto_pilgrim":
			s = {}
			menu_mode = "pilgrim"
			snd.play("button")
		"goto_cover":
			_reset_combat_view()
			save_state()
			menu_mode = "cover"
			overlay = ""
			snd.play("button")
		"finish_to_pilgrim":
			for i in DataScript.CLASSES.size():
				if DataScript.CLASSES[i].id == s.classId:
					chosen_class_idx = i
			s = {}
			menu_mode = "pilgrim"
			snd.play("page")
		"finish_to_cover":
			s = {}
			menu_mode = "cover"
			snd.play("button")
		"choose_gift":
			var rec := Mastery.record(meta, DataScript.CLASSES[chosen_class_idx].id)
			rec.gift = clampi(int(payload), 0, Mastery.rank(int(rec.points)))
			eng.save_json(meta_path, meta)
			snd.play("button")
		"set_kit":
			var kit_rec := Mastery.record(meta, DataScript.CLASSES[chosen_class_idx].id)
			if int(payload) == 1 and not Mastery.kit_open(kit_rec):
				show_toast("Второй набор откроется после %d побед в боях этим путником. Сейчас: %d." % [Mastery.KIT_AT, int(kit_rec.points)])
				return
			kit_rec.kit = int(payload)
			eng.save_json(meta_path, meta)
			snd.play("page")
		"pick_class":
			chosen_class_idx = int(payload)
			add_flame_gust(0.35)
			snd.play("button")
		"set_vow":
			chosen_vow = clampi(int(payload), 0, 5)
			if chosen_vow > 0 and not touch: # on a phone the law stands between the buttons already
				show_toast(_vow_text(chosen_vow))
			snd.play("button")
		"toggle_tutorial_pref":
			tutorial_wanted = not tutorial_wanted
			meta.done_tutorial = not tutorial_wanted # the choice outlives the session
			eng.save_json(meta_path, meta)
			snd.play("button")
		"preview_starter":
			var cls := _chosen_class()
			var list := []
			for cid in cls.deck:
				list.append(eng.make_card(cid))
			if cls.stitch.size() == 2:
				list.append(eng.stitch_cards(eng.make_card(cls.stitch[0]), eng.make_card(cls.stitch[1])))
			deck_overlay_cards = list
			deck_overlay_title = "Стартовая колода · " + String(cls.name)
			grid_rows["deck"] = 0
			overlay = "deck"
			snd.play("page")
		"start_run", "start_tutorial_run":
			if has_saved_run():
				_ask_abandon(id == "start_tutorial_run")
			elif id == "start_run":
				start_new_run(false)
			else:
				_trigger_action("abandon_run", true)
		"abandon_run":
			if not bool(payload):
				overlay = ""
				start_new_run(false)
				return
			tutorial_wanted = true
			overlay = ""
			start_new_run(true)
		"resume_run":
			resume_saved_run()
		"advance_class_intro":
			if story_reveal < 0.96:
				story_reveal = 1.0
				return
			s.introStage = 1
			add_flame_gust(0.5)
			snd.play("page")
			save_state()
		"back_class_intro":
			s.introStage = 0
			story_reveal = 1.0
			snd.play("page")
		"pick_intro_choice":
			var cid := String(s.get("classId", "stitcher"))
			var intro: Dictionary = StoryScript.CLASS_INTROS.get(cid, StoryScript.CLASS_INTROS["stitcher"])
			var ch: Dictionary = intro.choices[clampi(int(payload), 0, intro.choices.size() - 1)]
			eng.apply_intro_choice(s, ch.fx)
			show_toast(String(ch.toast))
			add_flame_gust(0.75)
			snd.play("ward")
			save_state()
		"skip_class_intro":
			s.introStage = 1
			story_reveal = 1.0
			snd.play("page")
			save_state()
		"leave_chapter":
			if story_reveal < 0.96:
				story_reveal = 1.0
				return
			s.screen = "fate"
			snd.play("page")
			save_state()
		"toggle_sound":
			snd.toggle_mute()
			_save_settings()
			snd.play("button")
		"open_settings":
			overlay = "settings"
			snd.play("page")
		"set_volume":
			_set_volume(payload[0], float(snd.music_vol if payload[0] == "music" else snd.sfx_vol) + float(payload[1]))
		"drag_volume":
			_set_volume(payload[0], (mouse_pos.x - payload[1].position.x) / payload[1].size.x)
		"toggle_haptics":
			haptics = not haptics
			_buzz()
			snd.play("button")
			_save_settings()
		"set_lang":
			_set_lang(payload)
			snd.play("page")
			_save_settings()
		"open_link":
			snd.play("button")
			OS.shell_open(payload)
		"toggle_fullscreen":
			_set_fullscreen(not _is_fullscreen())
			_save_settings()
			snd.play("button")
		"open_rulebook":
			overlay = "rulebook"
			snd.play("page")
		"pick_rule_tab":
			rulebook_tab = int(payload)
			snd.play("page")
		"toggle_run_tutorial":
			if not s.is_empty():
				var new_val := not bool(s.get("tutorial", false))
				s.tutorial = new_val
				if not new_val:
					tutorial_wanted = false
					meta.done_tutorial = true
				if new_val and String(s.get("tutStep", "")) == "":
					var sc_now := String(s.get("screen", "fate"))
					s.tutSeen = {"lessons": 4 if sc_now == "battle" else 0}
					s.tutStep = "battle_play" if sc_now == "battle" else ("stitch_intro" if sc_now == "stitch" else "fate_intro")
				snd.play("button")
				save_state()
		"tutorial_next":
			_advance_tutorial()
			snd.play("button")
			save_state()
		"tutorial_dismiss":
			if not s.is_empty():
				s.tutorial = false
				s.tutStep = ""
				tutorial_wanted = false
				meta.done_tutorial = true
				snd.play("button")
				save_state()
		"open_codex":
			_open_codex()
			snd.play("page")
		"open_run_deck":
			deck_overlay_cards = s.deck
			deck_overlay_title = "Колода похода · " + String(s.className)
			grid_rows["deck"] = 0
			overlay = "deck"
			snd.play("page")
		"inspect_card_obj":
			inspect_card = payload
			inspect_return = overlay if overlay != "inspect" else ""
			overlay = "inspect"
			snd.play("candle_up")
		"notes_page":
			inspect_notes_page = int(payload)
			snd.play("page")
		"close_overlay":
			_close_overlay()
		"toast_oklad":
			show_toast(String(payload.name) + ": " + _description(payload))
			snd.play("button")
		"face_boss":
			if story_reveal < 0.96:
				story_reveal = 1.0
				return
			boss_page = ""
			motion.reset_hand(s.battle.hand, clock)
			snd.play("bell")
		"open_finds":
			overlay = "finds"
			snd.play("page")
		"select_land":
			# The first click only shows the land; a second one on the same land sets off
			if land_touched and int(s.get("selectedLand", 0)) == int(payload):
				_enter_chosen_land(int(payload))
			else:
				land_touched = true
				s.selectedLand = int(payload)
				snd.play("button")
		"enter_land":
			_enter_chosen_land(int(payload))
		"snuff_candle":
			if eng.snuff_candle(s):
				snd.play("candle_down")
				snd.start_drone(eng.is_iznanka(s))
				_advance_tutorial("battle_candle")
				save_state()
		"kindle_blood":
			if eng.kindle_blood(s):
				snd.play("candle_up")
				snd.start_drone(eng.is_iznanka(s))
				_advance_tutorial("battle_candle")
				save_state()
		"toggle_flip":
			_toggle_preview()
			add_flame_gust(0.5)
			snd.play("flip")
			_advance_tutorial("battle_iznanka")
		"peek_foe":
			if eng.peek_enemy(s, int(payload)):
				add_flame_gust(-0.6)
				snd.play("candle_up")
				show_toast("Свеча рассеяла мрак над киотом!")
				_advance_tutorial("battle_candle")
				save_state()
		"click_enemy":
			var slot := int(payload)
			target_enemy_slot = slot
			if selected_card_idx >= 0 and not _self_chosen():
				_try_play_hand_card(selected_card_idx, slot)
			else:
				_open_foe(slot)
		"play_chosen":
			if _self_chosen():
				_try_play_hand_card(selected_card_idx, target_enemy_slot)
		"open_term":
			_open_term(String(payload))
		"use_relic":
			var snapshot := _attack_snapshot()
			if eng.use_relic(s):
				_show_impacts(snapshot)
				selected_card_idx = -1
				if s.screen in ["victory", "defeat"]:
					_record_end_meta()
				add_flame_gust(-0.65)
				snd.play("relic")
				_advance_tutorial("battle_relic")
				save_state()
		"ring_bell":
			if eng.ring_bell(s):
				snd.play("bell")
				shake_t = 0.7
				add_flame_gust(1.2)
				show_toast("Ставка принята. Враги сильнее, за победу двойное серебро и печать.")
				_advance_tutorial("battle_relic")
				save_state()
		"end_turn":
			if _turn_wasted():
				show_toast("У вас ещё %d энергии. Нажмите «Конец хода» ещё раз, чтобы завершить ход." % int(s.battle.will))
				_buzz(0)
			else:
				_buzz()
				_do_end_turn()
		"grid_scroll":
			grid_rows[payload[0]] = int(grid_rows[payload[0]]) + int(payload[1])
			snd.play("page")
		"pick_toggle":
			var pi := int(payload)
			if pick_sel.has(pi):
				pick_sel.erase(pi)
			else:
				if pick_sel.size() >= _pick_need():
					pick_sel.pop_front()
				pick_sel.append(pi)
			snd.play("card")
		"pick_confirm":
			_confirm_pick()
		"pick_stitch_card":
			var idx := int(payload)
			if stitch_a == idx:
				stitch_a = -1
			elif stitch_b == idx:
				stitch_b = -1
			elif stitch_a < 0:
				stitch_a = idx
			else:
				stitch_b = idx
			snd.play("card")
		"confirm_stitch":
			var ch := eng.stitch_in_workshop(s, stitch_a, stitch_b)
			if not ch.is_empty():
				var arr: Array = meta.get("chimeras", [])
				arr.append(ch)
				meta.chimeras = arr
				sew_card = ch
				sew_time = clock
				snd.play("stitch")
				stitch_a = -1
				stitch_b = -1
				_advance_tutorial("stitch_intro")
				save_state()
		"stitch_skip_heal":
			if not s.has("seamPaid"):
				s.hp = mini(int(s.maxHp), int(s.hp) + 14)
			eng.leave_to_fate(s)
			snd.play("ward")
			save_state()
		"pick_seal_card":
			seal_card_idx = int(payload)
			snd.play("card")
		"pick_seal_type":
			seal_kind = String(payload)
			snd.play("button")
		"confirm_seal":
			if eng.apply_seal_workshop(s, seal_card_idx, seal_kind):
				snd.play("ward")
				show_toast("Печать легла на карту!")
				save_state()
		"purge_phobia_leave":
			if eng.remove_one_phobia(s):
				snd.play("candle_up")
				show_toast("Фобия смыта святой водой!")
				eng.leave_to_fate(s)
				save_state()
		"leave_node":
			eng.leave_to_fate(s)
			snd.play("page")
			save_state()
		"buy_card":
			var off: Dictionary = s.shop.cards[int(payload)]
			if not bool(off.sold) and int(s.silver) >= int(off.price):
				s.silver = int(s.silver) - int(off.price)
				off.sold = true
				s.deck.append(off.card)
				snd.play("coins")
				save_state()
		"buy_oklad":
			var oo: Dictionary = s.shop.okladOffer
			if not bool(oo.sold) and int(s.silver) >= int(oo.price):
				s.silver = int(s.silver) - int(oo.price)
				oo.sold = true
				eng.add_oklad(s, oo.oklad.id)
				snd.play("coins")
				snd.play("bell")
				save_state()
		"buy_purge":
			if int(s.silver) >= int(s.shop.purgePrice):
				_open_pick("purge")
		"buy_seam":
			if eng.buy_seam(s):
				grid_rows["work"] = 0
				stitch_a = -1
				stitch_b = -1
				snd.play("coins")
				save_state()
		"crossroad":
			if story_reveal < 0.96:
				story_reveal = 1.0
				return
			if String(payload) == "deep":
				eng.go_deeper(s)
				meta.wins = int(meta.get("wins", 0)) + 1
				snd.play("bell")
			else:
				s.screen = "victory"
				story_reveal = 0.0
				_record_end_meta()
			save_state()
		"restock_shop":
			if eng.restock_shop(s):
				snd.play("coins")
				save_state()
		"buy_potion":
			if eng.buy_potion(s):
				snd.play("coins")
				save_state()
		"reroll_reward":
			if eng.reroll_reward(s):
				snd.play("coins")
				save_state()
		"rest_choice":
			if String(payload) == "forge":
				_open_pick("forge")
				return
			match String(payload):
				"heal":
					var h := maxi(12, int(round(float(s.maxHp) * 0.35)))
					s.hp = mini(int(s.maxHp), int(s.hp) + h)
					s.madness = maxi(0, int(s.madness) - 15)
				"iznanka":
					s.madness = maxi(65, int(s.madness))
					eng.seal_random_card(s, "gold")
			eng.leave_to_fate(s)
			snd.play("candle_up")
			save_state()
		"event_choice":
			if not eng.can_choose(s, s.currentEvent.choices[int(payload)]):
				return
			var note := eng.resolve_event(s, int(payload))
			if note != "":
				show_toast(note)
			grid_rows["work"] = 0
			stitch_a = -1
			stitch_b = -1
			snd.play("flip")
			save_state()
		"toggle_reward_oklad":
			s.reward.takeOklad = not bool(s.reward.get("takeOklad", true))
			snd.play("button")
			save_state()
		"claim_reward_card":
			var was_adv: bool = bool(s.reward.get("advanceAct", false))
			eng.claim_reward(s, int(payload), bool(s.reward.get("takeOklad", true)), true)
			grid_rows["work"] = 0
			stitch_a = -1
			stitch_b = -1
			if was_adv and String(s.screen) != "reward":
				story_reveal = 0.0
				snd.play("bell")
			else:
				snd.play("coins")
			save_state()

func _confirm_pick() -> void:
	if pick_sel.size() != _pick_need():
		return
	if pick_mode == "forge":
		eng.forge_cards(s, pick_sel)
		eng.leave_to_fate(s)
		show_toast("Сила выбранных карт выросла на 3.")
	else:
		if not eng.buy_purge(s, pick_sel[0]):
			show_toast("В колоде должно остаться хотя бы 5 карт")
			return
		snd.play("coins")
	overlay = ""
	snd.play("candle_up")
	save_state()

func _cycle_target(dir: int) -> void:
	var alive := eng.living_slots(s.battle)
	if alive.is_empty():
		return
	target_enemy_slot = alive[posmod(alive.find(target_enemy_slot) + dir, alive.size())]
	snd.play("button")

func _enter_chosen_land(idx: int) -> void:
	_reset_combat_view()
	grid_rows["work"] = 0
	seal_card_idx = 0
	while seal_card_idx < s.deck.size() - 1 and s.deck[seal_card_idx].isPhobia:
		seal_card_idx += 1
	stitch_a = -1
	stitch_b = -1
	_advance_tutorial("fate_intro")
	eng.choose_land(s, idx)
	if String(s.get("pendingCombo", "")) != "":
		show_toast("✦ Дар алой тропы: %s" % String(s.trailGift))
	var scr := String(s.get("screen", ""))
	if scr == "battle" and not s.battle.is_empty():
		motion.reset_hand(s.battle.hand, clock)
		prev_candle_int = int(s.battle.candle)
		candle_vis_level = float(prev_candle_int)
		if String(s.battle.get("kind", "")) == "boss" and not s.battle.zones[0].is_empty():
			boss_page = String(s.battle.zones[0].id)
			story_reveal = 0.0
		if s.battle.has("omen"):
			queue_toast(String(s.battle.log))
		if bool(s.get("tutorial", false)):
			var seen_b: Dictionary = s.get("tutSeen", {})
			var lessons := ["battle_play", "battle_candle", "battle_iznanka"]
			var n := lessons.size() if seen_b.has("battle") else int(seen_b.get("lessons", 0))
			s.tutStep = lessons[n] if n < lessons.size() else ""
			seen_b["lessons"] = n + 1
			if n == lessons.size() and not seen_b.has("battle"):
				queue_toast("Теперь можно сделать ставку. Враги станут сильнее, а за победу вы получите вдвое больше серебра.")
			s.tutSeen = seen_b
	elif scr == "stitch" and bool(s.get("tutorial", false)):
		var seen_st: Dictionary = s.get("tutSeen", {})
		if not bool(seen_st.get("stitch", false)):
			s.tutStep = "stitch_intro"
	snd.play("card_play")
	save_state()
