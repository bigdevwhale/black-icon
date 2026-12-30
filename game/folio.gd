extends Control

# On a phone there is neither a cursor nor a keyboard: the same rules are told in the words of a finger
var touch := OS.has_feature("mobile")
var said := {}
const TOUCH_WORDS := [
	["Наведите карту на врага", "Потяните карту на врага"],
	["Клавиша F покажет другую сторону всей руки, правая кнопка — обе стороны одной карты.", "«Подсмотреть» покажет другую сторону всей руки, глаз на карте — обе стороны одной карты."],
	["F покажет другую сторону руки. Правая кнопка — обе", "«Подсмотреть» покажет другую сторону руки. Глаз на карте — обе"],
	["Клавиша F покажет", "«Подсмотреть» покажет"],
	["Правая кнопка его разоблачит", "Глаз на карте его разоблачит"],
	["Правая кнопка или глаз на карте", "Удерживайте карту"],
	["проверяйте руку правой кнопкой", "проверяйте карты через значок глаза"],
	["проверяйте правой кнопкой", "проверяйте через значок глаза"],
	["Щелчок или Пробел", "Коснитесь"],
	[" или Пробел", ""],
	["Наведите на знак", "Нажмите на знак"],
	["Наведите на врага", "Тяните к врагу"],
	["Наведите на карту", "Удерживайте карту"],
	[" Или клавиши 1–8, а цель меняет Tab.", ""],
	["клавишей F или Esc", "кнопкой «Вернуться»"],
	["F или Esc — вернуться", "«Вернуться» — слева"],
	[", клавиша R.", "."],
	[" [R]", ""], [" [F]", ""], [" [Esc]", ""], [" [F1]", ""], [" [F11]", ""]
]

# Small print grows on a phone: 14 -> 23, 17 -> 25, 20 -> 26, from 32 on nothing changes.
# "grow" is how much of that growth there is room for; 0 keeps the size (card faces measure their own).
var grow := 1.0

func big(px: int) -> int:
	return px if not touch or px >= 32 else roundi(lerpf(px, px * 0.5 + 16.0, grow))

func wide(font: Font, text: String, px: int) -> Vector2:
	text = tell(text)
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big(px))

func pen(font: Font, pos: Vector2, text: String, align: HorizontalAlignment, width: float, px: int, col: Color) -> void:
	text = tell(text)
	var full := big(px)
	while width > 0.0 and full > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, full).x > width:
		full -= 1
	draw_string(font, pos, text, align, width, full, col)

# The language of the screen: "ru" or "en". The game itself always thinks in Russian, see tongue.gd.
var lang := "ru":
	set(value):
		lang = value
		said.clear()
		if lang == "en" and tongue == null:
			tongue = load("res://game/tongue.gd").new()
var tongue = null
const TOUCH_WORDS_EN := [
	["Hover the card over an enemy", "Drag the card onto an enemy"],
	["Press F to see the other side of the whole hand, right-click for both sides of one card", "“Peek” shows the other side of the whole hand, the eye on a card shows both sides of one card"],
	["A right-click exposes it", "The eye on the card exposes it"],
	["Right-click or the eye on a card", "Hold a card"],
	["check your hand with a right-click", "tap the eye on each card to check it"],
	["check it with a right-click", "tap its eye icon to check it"],
	["Right-click shows both sides of a card", "The eye on a card shows both its sides"],
	["Press F to see the other side", "“Peek” shows the other side"],
	["Hover over a token", "Tap a token"],
	["Hover over an enemy", "Drag to an enemy"],
	["Hover over a card", "Hold a card"],
	[" Or use keys 1–8, and Tab to change the target.", ""],
	["F or Esc to return", "“Return” is on the left"],
	["return with F or Esc", "press “Return”"],
	["Return with F or Esc", "Press “Return”"],
	["Click or Space", "Tap"],
	[" or press Space", ""],
	[", R key.", "."],
	["Click", "Tap"], ["click", "tap"],
	[" [R]", ""], [" [F]", ""], [" [Esc]", ""], [" [F1]", ""], [" [F11]", ""]
]

# Every line on its way to the screen: in English when the player reads English, untouched otherwise
func tell(text: String) -> String:
	return say(text) if lang == "en" else text

func _say_english(text: String) -> String:
	if said.has(text):
		return said[text]
	if said.size() > 4000:
		said.clear()
	var words: String = tongue.of(text)
	if touch and words != text:
		words = "" if words == "Space" else words
		for pair in TOUCH_WORDS_EN:
			words = words.replace(pair[0], pair[1])
	said[text] = words
	return words

func say(text: String) -> String:
	if lang == "en":
		return _say_english(text)
	if not touch:
		return text
	if not said.has(text):
		if said.size() > 600:
			said.clear()
		var words := "" if text == "Пробел" else text
		for pair in TOUCH_WORDS:
			words = words.replace(pair[0], pair[1])
		said[text] = words
	return said[text]

# Textured Northern Folk-Horror Rendering Primitives («Чёрная Икона»)
# Replaces sterile vector lines and stick icons with hand-painted tempera icon atlases,
# 9-sliced carved wood/brass boards, crimson-lacquered wood clasps, torn birch-bark scrolls,
# and 3D embossed sealing wax.

const GOLD := Color("e8ca88")
const GOLD_BRIGHT := Color("fff0c4")
const GOLD_DIM := Color("8d7143")
const WOOD_DARK := Color("140f0c")
const WOOD_PANEL := Color("1d1510")
const WOOD_DEEP := Color("0b0806")
const CRIMSON := Color("9e251f")
const CRIMSON_BRIGHT := Color("df473d")
const IZNANKA_BG := Color("240d14")
const IZNANKA_RIM := Color("df526d")
const FROST := Color("95becf")
const MOSS := Color("86b87c")
const TEXT_CREAM := Color("f6ebd6")
const TEXT_MUTED := Color("dccfbd")

const ICON_CELLS := {
	"heart": Vector2i(0, 0),
	"ward": Vector2i(1, 0),
	"sword": Vector2i(2, 0),
	"will": Vector2i(3, 0),
	"candle": Vector2i(0, 1),
	"mirror": Vector2i(1, 1),
	"bell": Vector2i(2, 1),
	"thread": Vector2i(3, 1),
	"blight": Vector2i(0, 2),
	"burn": Vector2i(1, 2),
	"daze": Vector2i(2, 2),
	"silver": Vector2i(3, 2),
	"deck": Vector2i(0, 3),
	"eye": Vector2i(1, 3),
	"oklad": Vector2i(2, 3),
	"skull": Vector2i(3, 3)
}

# Cells of ui_signs.png: which side of a card lies up, and what kind of card it is
const SIGN_CELLS := {"side_face": 0, "side_reverse": 1, "sign_chimera": 2, "sign_phobia": 3}

# Cells of ui_oklads.png (4x6), one painted sign per oklad
const OKLAD_CELLS := {
	"seven_eyes": Vector2i(0, 0),
	"paraskeva_needle": Vector2i(1, 0),
	"black_ice_mirror": Vector2i(2, 0),
	"beeswax_heart": Vector2i(3, 0),
	"old_believer_crown": Vector2i(0, 1),
	"birch_seraph": Vector2i(1, 1),
	"mourner_belt": Vector2i(2, 1),
	"swamp_censer": Vector2i(3, 1),
	"sunken_bell_rim": Vector2i(0, 2),
	"skete_ember": Vector2i(1, 2),
	"hermit_lamp": Vector2i(2, 2),
	"raven_coin": Vector2i(3, 2),
	"wolf_frame": Vector2i(0, 3),
	"hollow_needle": Vector2i(1, 3),
	"two_faced_case": Vector2i(2, 3),
	"stopped_pendulum": Vector2i(3, 3),
	"blood_candle": Vector2i(0, 4),
	"iron_tongue": Vector2i(1, 4),
	"torn_purse": Vector2i(2, 4),
	"rot_flame": Vector2i(3, 4),
	"toothed_frame": Vector2i(0, 5)
}

var paper: ImageTexture
var font_title: FontFile
var font_body: FontFile

var tex_ui_icons: Texture2D
var tex_oklads: Texture2D
var tex_signs: Texture2D
var tex_btn_crimson: Texture2D
var tex_btn_wood: Texture2D
var tex_banner_intent: Texture2D
var tex_panel_wood: Texture2D
var tex_wax_seal: Texture2D
var tex_seam_stitch: Texture2D
var tex_frame_lik: Texture2D
var tex_frame_iznanka: Texture2D
var tex_frame_phobia: Texture2D
var tex_cost_medallion: Texture2D
var tex_stat_plate: Texture2D
var tex_tile: Texture2D
var tex_thread: Texture2D
var tex_needle: Texture2D
var tex_tile_red: Texture2D
var tex_slot: Texture2D
var tex_parchment: Texture2D
var tex_prop_candle: Texture2D
var tex_prop_bowl: Texture2D

func init_folio() -> void:
	font_title = load("res://art/CormorantGaramond700.ttf")
	font_body = load("res://art/Kurale-Regular.ttf")
	tex_ui_icons = load("res://art/ui_icons.png")
	tex_oklads = load("res://art/ui_oklads.png")
	tex_signs = load("res://art/ui_signs.png")
	tex_btn_crimson = load("res://art/ui_btn_crimson.png")
	tex_btn_wood = load("res://art/ui_btn_wood.png")
	tex_banner_intent = load("res://art/ui_banner_intent.png")
	tex_panel_wood = load("res://art/ui_panel_wood.png")
	tex_wax_seal = load("res://art/ui_wax_seal.png")
	tex_seam_stitch = load("res://art/ui_seam_stitch.png")
	tex_frame_lik = load("res://art/ui_frame_lik.png")
	tex_frame_iznanka = load("res://art/ui_frame_iznanka.png")
	tex_frame_phobia = load("res://art/ui_frame_phobia.png")
	tex_cost_medallion = load("res://art/ui_cost_medallion.png")
	tex_stat_plate = load("res://art/ui_stat_plate.png")
	tex_thread = load("res://art/ui_thread.png")
	tex_needle = load("res://art/ui_needle.png")
	tex_tile = load("res://art/ui_tile.jpg")
	tex_tile_red = load("res://art/ui_tile_red.jpg")
	tex_slot = load("res://art/ui_slot.jpg")
	tex_parchment = load("res://art/ui_parchment.jpg")
	tex_prop_candle = load("res://art/ui_prop_candle.png")
	tex_prop_bowl = load("res://art/ui_prop_bowl.png")

	var grain := Image.create(256, 256, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for y in 256:
		for x in 256:
			var n := rng.randf_range(0.74, 1.0)
			grain.set_pixel(x, y, Color(n, n, n, 1.0))
	paper = ImageTexture.create_from_image(grain)

# 9-slice (NinePatch) draw helper so wooden boards & brass borders never stretch or distort!
func draw_nine_slice(tex: Texture2D, dst: Rect2, margin_src: float, margin_dst: float, modulate_col := Color.WHITE) -> void:
	if tex == null:
		draw_rect(dst, WOOD_PANEL)
		return
	var tw := tex.get_width()
	var th := tex.get_height()
	var ms := minf(margin_src, minf(tw, th) * 0.45)
	var md := minf(margin_dst, minf(dst.size.x, dst.size.y) * 0.45)

	var sx := [0.0, ms, tw - ms, float(tw)]
	var sy := [0.0, ms, th - ms, float(th)]
	var dx := [dst.position.x, dst.position.x + md, dst.end.x - md, dst.end.x]
	var dy := [dst.position.y, dst.position.y + md, dst.end.y - md, dst.end.y]

	for ry in 3:
		for rx in 3:
			var dw := float(dx[rx + 1] - dx[rx])
			var dh := float(dy[ry + 1] - dy[ry])
			if dw <= 0.5 or dh <= 0.5:
				continue
			var s_rect := Rect2(sx[rx], sy[ry], sx[rx + 1] - sx[rx], sy[ry + 1] - sy[ry])
			var d_rect := Rect2(dx[rx], dy[ry], dw, dh)
			draw_texture_rect_region(tex, d_rect, s_rect, modulate_col)

func rim(points: PackedVector2Array, col: Color, width := 1.4) -> void:
	if points.size() < 2:
		return
	var loop := PackedVector2Array(points)
	loop.append(loop[0])
	draw_polyline(loop, col, width, true)

func stain(points: PackedVector2Array, pigment: Color) -> void:
	var uv := PackedVector2Array()
	uv.resize(points.size())
	for i in points.size():
		uv[i] = points[i] / 256.0
	draw_colored_polygon(points, pigment, uv, paper)

func cut(r: Rect2, d: float) -> PackedVector2Array:
	var c := minf(d, minf(r.size.x, r.size.y) * 0.35)
	var a := r.position
	var b := r.end
	return PackedVector2Array([
		a + Vector2(c, 0),
		Vector2(b.x - c, a.y),
		Vector2(b.x, a.y + c),
		b - Vector2(0, c),
		b - Vector2(c, 0),
		Vector2(a.x + c, b.y),
		Vector2(a.x, b.y - c),
		a + Vector2(0, c)
	])

func gem(pos: Vector2, r: float, col := GOLD) -> void:
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(0, -r),
		pos + Vector2(r, 0),
		pos + Vector2(0, r),
		pos + Vector2(-r, 0)
	]), col)

func star8(c: Vector2, radius: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 16:
		var l := radius * (1.0 if i % 4 == 0 else (0.54 if i % 2 == 0 else 0.22))
		pts.append(c + Vector2.from_angle(i * PI / 8.0) * l)
	draw_colored_polygon(pts, col)

# Textured Carved Wooden Panel (NinePatch) — replaces flat vector octagonal boxes!
func plaque(r: Rect2, tint := Color.WHITE, _edge := GOLD_DIM, _bevel := 14.0, shadow_alpha := 0.72) -> void:
	var sh_r := Rect2(r.position + Vector2(3, 8), r.size)
	draw_colored_polygon(cut(sh_r, 12.0), Color(0.01, 0.008, 0.006, shadow_alpha))
	var mod := Color(1.0, 1.0, 1.0, tint.a)
	if tint != Color.WHITE and (tint.r < 0.5 and tint.g < 0.5 and tint.b < 0.5):
		# Allow subtle warm/dark tint modulation while keeping full wood & brass detail!
		mod = Color(
			clampf(0.75 + tint.r * 2.2, 0.65, 1.18),
			clampf(0.75 + tint.g * 2.2, 0.65, 1.15),
			clampf(0.75 + tint.b * 2.2, 0.65, 1.15),
			clampf(tint.a + 0.06, 0.0, 1.0)
		)
	draw_nine_slice(tex_panel_wood, r, 58.0, minf(34.0, minf(r.size.x, r.size.y) * 0.35), mod)

# Brass-edged oak board behind anything that can be picked; crimson lacquer once chosen
func draw_board(r: Rect2, chosen := false, hovered := false, enabled := true) -> void:
	draw_rect(Rect2(r.position + Vector2(2, 5), r.size), Color(0, 0, 0, 0.6))
	var mod := Color(1.3, 1.2, 1.1) if hovered else Color.WHITE
	if not enabled:
		mod = Color(0.5, 0.47, 0.45)
	draw_nine_slice(tex_tile_red if chosen else tex_tile, r, 46.0, clampf(r.size.y * 0.24, 9.0, 24.0), mod)

func _fit_clasp(r: Rect2, text: String, fsize: int, icon_span: float, md: float) -> int:
	var room := r.size.x - md * 2.0 - (4.0 if r.size.x < 90.0 else (16.0 if icon_span > 0.0 else 12.0)) - icon_span
	fsize = mini(big(fsize), maxi(12, floori(r.size.y * 0.6)))
	grow = 0.0
	while fsize > 12 and wide(font_title, text, fsize).x > room:
		fsize -= 1
	return fsize

# Textured Carved Crimson-Lacquer or Charred-Oak Button (9-slice preserving brass ends & rivets!)
func draw_clasp_button(r: Rect2, text: String, primary: bool, enabled: bool, hovered: bool, fsize := 18, icon_name := "") -> void:
	text = say(text)
	var tex := tex_btn_crimson if (primary and enabled) else tex_btn_wood
	var mod := Color.WHITE
	var tcol := TEXT_CREAM
	if not enabled:
		mod = Color(0.52, 0.48, 0.45, 0.86)
		tcol = Color("7b7064")
	elif hovered:
		mod = Color(1.20, 1.15, 1.08, 1.0)
		tcol = GOLD_BRIGHT

	var sh_r := Rect2(r.position + Vector2(2, 5), r.size)
	draw_colored_polygon(cut(sh_r, r.size.y * 0.32), Color(0, 0, 0, 0.72))
	var md := minf(minf(r.size.y * 0.55, r.size.x * 0.24), 22.0 if touch else 999.0)
	draw_nine_slice(tex, r, 56.0, md, mod)

	var isz := clampf(r.size.y * 0.48, 14.0, 22.0) if icon_name != "" else 0.0
	var icon_span := isz + 6.0 if icon_name != "" else 0.0
	var was := grow
	fsize = _fit_clasp(r, text, fsize, icon_span, md)
	if icon_name != "":
		var tw := wide(font_title, text, fsize).x
		var total := tw + icon_span
		var start_x := r.get_center().x - total * 0.5 + 2.0
		draw_symbol(icon_name, Vector2(start_x + isz * 0.5, r.get_center().y), isz * 0.5, Color.WHITE)
		pen(font_title, Vector2(start_x + isz + 6.0 + 1.0, r.get_center().y + sit(fsize) + 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, 0.9))
		pen(font_title, Vector2(start_x + isz + 6.0, r.get_center().y + sit(fsize)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol)
	else:
		draw_centered_text(font_title, r.get_center() + Vector2(0, sit(fsize)), text, fsize, tcol)
	grow = was

# Torn Deckle-Edge Birch-Bark / Blood-Stained Scroll EXCLUSIVELY for Enemy Intents & Non-Button Banners!
func draw_intent_scroll(r: Rect2, text: String, icon_name := "", icon_val := "", shrouded := false, fsize := 15) -> void:
	var mod := Color(0.68, 0.85, 0.96, 0.96) if shrouded else Color(1.08, 0.92, 0.88, 0.98)
	draw_texture_rect(tex_banner_intent, Rect2(r.position + Vector2(2, 4), r.size), false, Color(0, 0, 0, 0.65))
	draw_nine_slice(tex_banner_intent, r, 46.0, minf(26.0, r.size.x * 0.18), mod)

	var tcol := FROST if shrouded else Color("ffe8dc")
	var was := grow
	fsize = mini(big(fsize), floori(r.size.y * 0.66))
	grow = 0.0
	while fsize > 12 and wide(font_body, text, fsize).x + (wide(font_title, icon_val, fsize + 3).x + 34.0 if icon_name != "" else 0.0) > r.size.x - 20.0:
		fsize -= 1
	if icon_name != "" and not shrouded:
		var tw := wide(font_body, text, fsize).x
		var vw := wide(font_title, icon_val, fsize + 3).x if icon_val != "" else 0.0
		var isz := 20.0
		var total := isz + (vw + 6.0 if vw > 0 else 0.0) + 8.0 + tw
		var sx := r.get_center().x - total * 0.5
		var cy := r.get_center().y
		draw_symbol(icon_name, Vector2(sx + isz * 0.5, cy), isz * 0.52, Color.WHITE)
		sx += isz + 3.0
		if icon_val != "":
			pen(font_title, Vector2(sx + 1, cy + sit(fsize) + 1), icon_val, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize + 3, Color(0, 0, 0, 0.9))
			pen(font_title, Vector2(sx, cy + sit(fsize)), icon_val, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize + 3, Color("ff9e92"))
			sx += vw + 8.0
		pen(font_body, Vector2(sx + 1, cy + sit(fsize) + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(0, 0, 0, 0.9))
		pen(font_body, Vector2(sx, cy + sit(fsize)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, tcol)
	else:
		draw_centered_text(font_body, r.get_center() + Vector2(0, sit(fsize)), text, fsize, tcol)
	grow = was

# 3D Normal-Lit Embossed Crimson Beeswax Seal («Конец хода»)
func draw_wax_seal(center: Vector2, radius: float, line1: String, line2: String, enabled: bool, hovered: bool) -> void:
	var sc := 1.06 if (hovered and enabled) else 1.0
	var rr := radius * 1.18 * sc
	var dst := Rect2(center - Vector2(rr, rr), Vector2(rr * 2.0, rr * 2.0))
	draw_circle(center + Vector2(3, 7), radius * 0.96, Color(0, 0, 0, 0.72))
	var mod := Color(1.14, 1.08, 1.04, 1.0) if (hovered and enabled) else (Color.WHITE if enabled else Color(0.5, 0.45, 0.45, 0.85))
	draw_texture_rect(tex_wax_seal, dst, false, mod)
	var tcol := GOLD_BRIGHT if hovered else Color("f7e2c1")
	draw_fit_text(font_title, center + Vector2(0, (-5 if touch else -3) if line2 != "" else 6), line1, 18, radius * 1.53, tcol)
	if line2 != "":
		draw_fit_text(font_body, center + Vector2(0, 19 if touch else 15), line2, 14, radius * 1.4, Color("efd0aa"))

func arch_poly(r: Rect2, roundness := 0.36) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array()
	var rise := minf(r.size.y * 0.42, r.size.x * roundness)
	for i in 33:
		var ang := PI + i * PI / 32.0
		pts.append(Vector2(r.get_center().x + r.size.x * 0.5 * cos(ang), a.y + rise * (1.0 + sin(ang))))
	var d := minf(12.0, r.size.x * 0.08)
	pts.append_array(PackedVector2Array([
		b - Vector2(0, d),
		b - Vector2(d, 0),
		Vector2(a.x + d, b.y),
		Vector2(a.x, b.y - d)
	]))
	return pts

func atlas_cell_rect(tex: Texture2D, cols: int, rows: int, col: int, row: int, trim := 0.045) -> Rect2:
	var sz := tex.get_size()
	var cw := sz.x / float(cols)
	var ch := sz.y / float(rows)
	var tx := cw * trim
	var ty := ch * trim
	return Rect2(col * cw + tx, row * ch + ty, cw - tx * 2.0, ch - ty * 2.0)

func cover_uv_for_point(pt: Vector2, dst: Rect2, src: Rect2, tex_size: Vector2) -> Vector2:
	var dst_aspect := dst.size.x / maxf(1.0, dst.size.y)
	var src_aspect := src.size.x / maxf(1.0, src.size.y)
	var crop := src
	if dst_aspect > src_aspect:
		var nh := src.size.x / dst_aspect
		crop.position.y += (src.size.y - nh) * 0.36
		crop.size.y = nh
	else:
		var nw := src.size.y * dst_aspect
		crop.position.x += (src.size.x - nw) * 0.5
		crop.size.x = nw
	var rel := (pt - dst.position) / dst.size
	return (crop.position + rel * crop.size) / tex_size

func draw_arched_painting(tex: Texture2D, src: Rect2, r: Rect2, tint := Color.WHITE, rim_col := GOLD, roundness := 0.36) -> void:
	var sh := arch_poly(Rect2(r.position + Vector2(3, 8), r.size), roundness)
	draw_colored_polygon(sh, Color(0, 0, 0, 0.78))
	# Outer carved wooden kiote backing rim
	var outer_wood := arch_poly(r.grow(4.5), roundness)
	stain(outer_wood, Color("291d13"))
	rim(outer_wood, Color("0d0906"), 2.4)
	rim(arch_poly(r.grow(2.5), roundness), Color(rim_col, 0.72), 2.2)

	var pts := arch_poly(r, roundness)
	var uv := PackedVector2Array()
	uv.resize(pts.size())
	var tsz := tex.get_size()
	for i in pts.size():
		uv[i] = cover_uv_for_point(pts[i], r, src, tsz)
	draw_colored_polygon(pts, tint, uv, tex)
	rim(pts, Color("0b0806"), 2.2)
	rim(arch_poly(r.grow(-2.0), roundness), Color(rim_col, 0.48), 1.2)

func draw_circle_painting(tex: Texture2D, src: Rect2, center: Vector2, radius: float, rim_col := GOLD, tint := Color.WHITE) -> void:
	draw_circle(center + Vector2(2, 6), radius + 4.0, Color(0, 0, 0, 0.78))
	draw_circle(center, radius + 3.5, Color("2a1e14"))
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var dst := Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
	var tsz := tex.get_size()
	for i in 36:
		var p := center + Vector2.from_angle(i * TAU / 36.0) * radius
		pts.append(p)
		uv.append(cover_uv_for_point(p, dst, src, tsz))
	draw_colored_polygon(pts, tint, uv, tex)
	draw_arc(center, radius + 2.2, 0, TAU, 48, Color(rim_col, 0.78), 2.6, true)
	draw_arc(center, radius, 0, TAU, 48, WOOD_DEEP, 1.8, true)

func draw_aureole(center: Vector2, radius: float, col := Color("e6b86566"), spin := 0.0) -> void:
	for i in 36:
		var ang := spin + i * TAU / 36.0
		var u := Vector2.from_angle(ang)
		var l := 1.12 if i % 3 == 0 else 1.04
		draw_line(center + u * radius * 0.80, center + u * radius * l, col, 1.5, true)
	draw_arc(center, radius * 0.94, 0, TAU, 56, Color(col, 0.65), 1.2, true)

func draw_trim_divider(center: Vector2, width: float, col := GOLD_DIM) -> void:
	for s in [-1.0, 1.0]:
		draw_line(center + Vector2(s * 22.0, 0), center + Vector2(s * width * 0.5, 0), Color(col, 0.65), 1.2, true)
	draw_symbol("oklad", center, 10.0, Color.WHITE)

func draw_centered_text(font: Font, pos: Vector2, text: String, size: int, col: Color, shadow := true) -> void:
	text = say(text)
	var w := wide(font, text, size).x
	var p := Vector2(pos.x - w * 0.5, pos.y)
	if shadow:
		pen(font, p + Vector2(1, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.92 * col.a))
	pen(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

# How far below the middle of a plate the baseline sits, so that the words look centred at any size
func sit(px: int) -> float:
	return big(px) * 0.31

# One line in the middle of a plate, shrunk to its width
func draw_on_plate(font: Font, plate: Rect2, text: String, size: int, col: Color) -> void:
	text = say(text)
	var was := grow
	while touch and grow > 0.0 and wide(font, text, size).x > plate.size.x - 24.0:
		grow = maxf(0.0, grow - 0.2)
	while size > 12 and wide(font, text, size).x > plate.size.x - 14.0:
		size -= 1
	draw_centered_text(font, plate.get_center() + Vector2(0, sit(size)), text, size, col)
	grow = was

# One line that shrinks only when it would not grow
func draw_fit_text(font: Font, pos: Vector2, text: String, size: int, room: float, col: Color) -> void:
	text = say(text)
	var was := grow
	while touch and grow > 0.0 and wide(font, text, size).x > room:
		grow = maxf(0.0, grow - 0.2)
	while size > 12 and wide(font, text, size).x > room:
		size -= 1
	draw_centered_text(font, pos, text, size, col)
	grow = was

# Lays the whole page out first, then lets words surface one after another where they stand.
# Returns the baseline of the last line. "tall" is the room from the first baseline to the last, 0 when free.
func draw_story_text(font: Font, pos: Vector2, width: float, text: String, size: int, line_h: float, progress: float, col: Color, tall := 0.0) -> float:
	text = say(text)
	var was := grow
	var paras := text.split("\n", false)
	var leading := line_h / size
	size = big(size)
	grow = 0.0
	if tall > 0.0:
		var breaks := 0.45 * maxi(0, paras.size() - 1)
		while size > 12 and (story_lines(font, width, text, size) - 1 + breaks) * leading * size > tall:
			size -= 1
	var space := wide(font, " ", size).x
	var soft := 7.0 # words that are fading in at the same time
	var head := clampf(progress, 0.0, 1.0) * (text.split(" ").size() + soft)
	line_h = leading * size
	var y := pos.y
	var n := 0
	for pi in paras.size():
		if pi > 0:
			y += line_h * 1.45
		var x := 0.0
		for w in paras[pi].split(" ", false):
			var ww := wide(font, w, size).x
			if x > 0.0 and x + ww > width:
				x = 0.0
				y += line_h
			var a := smoothstep(0.0, 1.0, (head - n) / soft)
			if a > 0.0:
				var at := Vector2(pos.x + x, y + 5.0 * (1.0 - a))
				pen(font, at + Vector2(1, 2), w, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.9 * a))
				pen(font, at, w, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, col.a * a))
			x += ww + space
			n += 1
	grow = was
	return y

# How many lines draw_story_text takes: it sets word by word, which runs a little wider than a whole line
func story_lines(font: Font, width: float, text: String, size: int) -> int:
	text = say(text)
	var space := wide(font, " ", size).x
	var lines := 0
	for para in text.split("\n", false):
		lines += 1
		var x := 0.0
		for w in para.split(" ", false):
			var ww := wide(font, w, size).x
			if x > 0.0 and x + ww > width:
				x = 0.0
				lines += 1
			x += ww + space
	return lines

func wrapped_lines(font: Font, width: float, text: String, size: int) -> Array[String]:
	var lines: Array[String] = []
	text = say(text)
	for para in text.split("\n"):
		var words := para.split(" ")
		var cur := ""
		for w in words:
			var probe := w if cur == "" else cur + " " + w
			if wide(font, probe, size).x <= width:
				cur = probe
			else:
				if cur != "":
					lines.append(cur)
				cur = w
		if cur != "":
			lines.append(cur)
	return lines

func draw_wrapped_centered(font: Font, rect: Rect2, text: String, size: int, col: Color, line_h := 18.0) -> void:
	text = say(text)
	var was := grow
	var leading := line_h / size
	size = big(size)
	grow = 0.0
	var lines := wrapped_lines(font, rect.size.x, text, size)
	while size > 12 and ((lines.size() - 1) * leading + 1.0) * size > rect.size.y:
		size -= 1
		lines = wrapped_lines(font, rect.size.x, text, size)
	line_h = leading * size
	var start_y := rect.position.y + (rect.size.y - (lines.size() - 1) * line_h) * 0.5 + big(size) * 0.34
	for i in lines.size():
		draw_fit_text(font, Vector2(rect.get_center().x, start_y + i * line_h), lines[i], size, rect.size.x, col)
	grow = was

# ==================== RULES IN WORDS: an icon before each effect, its number in the colour of the card chip ====================
const EFFECT_COLS := {
	"sword": Color("f39a8e"), "ward": Color("9ccfe0"), "heart": Color("f2a49e"), "blight": Color("9ad48f"),
	"burn": Color("f5b267"), "daze": Color("d5b3f2"), "thread": Color("f58b84"), "will": Color("ffe29a"),
	"deck": Color("e8ca88"), "candle": Color("ffd27a"), "mirror": Color("c6b4ea"), "silver": Color("dfe3e6")
}
var amount_rx := RegEx.create_from_string("[+\\-−]?\\d+ (макс\\. )?(Морока|серебра|ОЗ|Света|энергии|энергия|щита|яда|огня)")
var amount_rx_en := RegEx.create_from_string("[+\\-−]?\\d+ (max )?(Murk|silver|HP|Light|energy|shield|poison|fire)\\b")

# Blocks are laid out whole: {icon, text, sep}. "sep" is what stands before the block on the same line.
func lead_block(text: String) -> Dictionary:
	return {"icon": "", "text": say(text), "sep": "", "lead": true}

# A plain sentence: only its amounts get icons
func sentence_blocks(text: String) -> Array:
	text = say(text)
	var icons := {"Морока": "mirror", "серебра": "silver", "ОЗ": "heart", "Света": "candle", "энергии": "will", "энергия": "will", "щита": "ward", "яда": "blight", "огня": "burn", "silver": "silver",
		"Murk": "mirror", "HP": "heart", "Light": "candle", "energy": "will", "shield": "ward", "poison": "blight", "fire": "burn"}
	var out := []
	var at := 0
	for hit in (amount_rx_en if lang == "en" else amount_rx).search_all(text):
		if hit.get_start() > 0 and text[hit.get_start() - 1] == "(": # an aside stays plain
			continue
		for w in text.substr(at, hit.get_start() - at).split(" ", false):
			out.append({"icon": "", "text": w, "sep": " "})
		at = hit.get_end()
		var amount := hit.get_string()
		while at < text.length() and text[at] in [",", ".", ";", ":", ")"]: # punctuation stays with its word
			amount += text[at]
			at += 1
		out.append({"icon": icons[hit.get_string(2)], "text": amount, "sep": " "})
	for w in text.substr(at).split(" ", false):
		out.append({"icon": "", "text": w, "sep": " "})
	return out

# Centred in the rect, or from its top-left corner (first baseline at r.position.y). Returns the last baseline.
func draw_blocks(r: Rect2, blocks: Array, size: int, line_h: float, col: Color, centered := true, plain := false) -> float:
	var was := grow
	var leading := line_h / size
	size = big(size)
	grow = 0.0
	# A left-aligned list starts on its first baseline. A centered one owns the full rectangle.
	if r.size.y > 0.0:
		while size > 12 and _lay_blocks(r, blocks, size, leading * size, col, centered, plain, true) + (size if centered else 0) > r.size.y:
			size -= 1
	var last := _lay_blocks(r, blocks, size, leading * size, col, centered, plain, false)
	grow = was
	return last

func _lay_blocks(r: Rect2, blocks: Array, size: int, line_h: float, col: Color, centered: bool, plain: bool, measure: bool) -> float:
	var width := func(t: String) -> float: return wide(font_body, t, size).x
	var isz := big(size) * 0.52
	var pad := isz * 2.0 + 5.0
	var lines := [[]]
	var ends := [0.0]
	for b in blocks:
		var words := say(String(b.text))
		var icon: String = "" if plain else String(b.icon)
		var colour: Color = GOLD_BRIGHT if b.get("lead", false) else (EFFECT_COLS.get(icon, col) if icon != "" else col)
		var has_num := false
		for ch in words:
			has_num = has_num or ch.is_valid_int()
		var bits := [] # [x offset, word, colour]
		var x := pad if icon != "" else 0.0
		for w in words.split(" ", false):
			var strong: bool = b.get("lead", false) or not has_num or w.lstrip("+-−×").is_valid_int()
			bits.append([x, w, colour if strong else col])
			x += width.call(w + " ")
		var bw: float = x - float(width.call(" "))
		var gap: float = width.call(String(b.sep)) if ends.back() > 0.0 else 0.0
		if ends.back() > 0.0 and (b.get("newline", false) or ends.back() + gap + bw > r.size.x):
			lines.append([])
			ends.append(0.0)
			gap = 0.0
		if gap > 0.0 and String(b.sep) != " ":
			lines.back().append([ends.back(), String(b.sep), Color(GOLD_DIM, 0.9), ""])
		var from: float = ends.back() + gap
		if icon != "":
			lines.back().append([from + isz, "", col, icon])
		for bit in bits:
			var bx: float = from + bit[0]
			if bx > 0.0 and bx + width.call(bit[1]) > r.size.x: # a block longer than the whole line still wraps by words
				lines.append([])
				ends.append(0.0)
				from = -bit[0]
				bx = 0.0
			lines.back().append([bx, bit[1], bit[2], ""])
			ends[-1] = bx + width.call(bit[1])
	if measure:
		return (lines.size() - 1) * line_h
	var y := r.position.y
	if centered:
		y += (r.size.y - (lines.size() - 1) * line_h) * 0.5 + big(size) * 0.34
	for i in lines.size():
		var x0: float = r.get_center().x - ends[i] * 0.5 if centered else r.position.x
		for it in lines[i]:
			var at := Vector2(x0 + it[0], y + i * line_h)
			if it[3] != "":
				draw_symbol(it[3], at - Vector2(0, big(size) * 0.34), isz)
			else:
				pen(font_body, at + Vector2(1, 2), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.9))
				pen(font_body, at, it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, size, it[2])
	return y + (lines.size() - 1) * line_h

# Draws a genuine hand-painted tempera artifact icon from ui_icons.png!
func draw_symbol(kind: String, c: Vector2, r: float, _col := Color.WHITE) -> void:
	if tex_ui_icons == null:
		return
	if SIGN_CELLS.has(kind):
		draw_texture_rect_region(tex_signs, Rect2(c - Vector2(r, r) * 1.38, Vector2(r, r) * 2.76), Rect2(SIGN_CELLS[kind] * 128.0, 0.0, 128.0, 128.0) if r > 14.0 else Rect2(SIGN_CELLS[kind] * 32.0, 128.0, 32.0, 32.0))
		return
	if OKLAD_CELLS.has(kind):
		draw_texture_rect_region(tex_oklads, Rect2(c - Vector2(r, r) * 1.38, Vector2(r, r) * 2.76), Rect2(Vector2(OKLAD_CELLS[kind]) * 128.0, Vector2(128, 128)))
		return
	var cell: Vector2i = ICON_CELLS.get(kind, Vector2i(2, 3))
	var src := Rect2(cell.x * 128.0, cell.y * 128.0, 128.0, 128.0)
	var rr := r * 1.38
	var dst := Rect2(c - Vector2(rr, rr), Vector2(rr * 2.0, rr * 2.0))
	draw_texture_rect_region(tex_ui_icons, dst, src, Color.WHITE)

# ==================== 60 FPS LIVING BEESWAX FLAME, EMBER & VOTIVE CANDLE RENDERER ====================
var flame_view: SubViewport
var flame_mat: ShaderMaterial
var tex_glow: GradientTexture2D
var flame_breath := 1.0 # shared slow brightness of every candle and of the light on the walls

# The flame shader runs in a small viewport; its picture can then be drawn in any order with the rest
func make_flames() -> void:
	flame_view = SubViewport.new()
	flame_view.size = Vector2i(640, 240)
	flame_view.transparent_bg = true
	flame_view.disable_3d = true
	flame_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	flame_mat = ShaderMaterial.new()
	flame_mat.shader = load("res://art/candle_flame.gdshader")
	var sheet := ColorRect.new()
	sheet.size = Vector2(640, 240)
	sheet.material = flame_mat
	flame_view.add_child(sheet)
	add_child(flame_view)

	var fall := Gradient.new()
	fall.offsets = PackedFloat32Array([0.0, 0.12, 0.28, 0.5, 0.75, 1.0])
	fall.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.66), Color(1, 1, 1, 0.33), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0)])
	tex_glow = GradientTexture2D.new()
	tex_glow.gradient = fall
	tex_glow.width = 256
	tex_glow.height = 256
	tex_glow.fill = GradientTexture2D.FILL_RADIAL
	tex_glow.fill_from = Vector2(0.5, 0.5)
	tex_glow.fill_to = Vector2(1.0, 0.5)

func step_flames(t_sec: float, lean: float, iznanka_mix: float) -> void:
	flame_mat.set_shader_parameter("time_sec", t_sec)
	flame_mat.set_shader_parameter("lean", lean)
	flame_mat.set_shader_parameter("iznanka_mix", iznanka_mix)
	flame_breath = 1.0 + 0.035 * sin(t_sec * 1.7) + 0.022 * sin(t_sec * 2.9 + 1.3) + 0.012 * sin(t_sec * 6.1)

# Twisted red wool laid along a path, with its shadow
func draw_thread(path: PackedVector2Array, width := 9.0) -> void:
	if path.size() < 2:
		return
	var sides := PackedVector2Array()
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		sides.append(along.orthogonal() * width * 0.5)
	draw_polyline(_shifted(path, Vector2(2, 4)), Color(0, 0, 0, 0.5), width * 0.6, true)
	# The picture of the twist is laid end to end; a piece never runs past its edge
	var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var u := 0.0
	for i in path.size() - 1:
		var span := path[i].distance_to(path[i + 1]) / (width * 2.667)
		var done := 0.0
		while span - done > 0.001:
			var part := minf(span - done, 1.0 - u)
			var k0 := done / span
			var k1 := (done + part) / span
			var a := path[i].lerp(path[i + 1], k0)
			var b := path[i].lerp(path[i + 1], k1)
			var na := sides[i].lerp(sides[i + 1], k0)
			var nb := sides[i].lerp(sides[i + 1], k1)
			draw_primitive(PackedVector2Array([a + na, b + nb, b - nb, a - na]), white,
				PackedVector2Array([Vector2(u, 1), Vector2(u + part, 1), Vector2(u + part, 0), Vector2(u, 0)]), tex_thread)
			done += part
			u = 0.0 if u + part > 0.999 else u + part

func _shifted(path: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * path

# Bone needle whose tip rests on a point
func draw_needle(tip: Vector2, dir: Vector2, length := 104.0) -> void:
	var across := dir.orthogonal() * length * 0.085
	var back := tip - dir * length
	for pass_i in 2:
		var o := Vector2(3, 6) if pass_i == 0 else Vector2.ZERO
		var col := Color(0, 0, 0, 0.6) if pass_i == 0 else Color.WHITE
		draw_primitive(PackedVector2Array([back + across + o, tip + across + o, tip - across + o, back - across + o]),
			PackedColorArray([col, col, col, col]), PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]), tex_needle)

# Slanted red stitches over the edge of a card; "sewn" 0..1 is how far the needle has gone round
func draw_edge_stitches(r: Rect2, sewn := 1.0) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var total := 2.0 * (r.size.x + r.size.y)
	var done := 0.0
	for side in 4:
		var a: Vector2 = corners[side]
		var b: Vector2 = corners[(side + 1) % 4]
		var along := (b - a).normalized()
		var inward := along.orthogonal() * -1.0
		var length := a.distance_to(b)
		var n := maxi(2, int(length / 12.0))
		for i in n:
			var at := (i + 0.5) / n * length
			if (done + at) / total > sewn:
				return
			var c := a + along * at
			var wob := sin(at * 1.7 + side * 2.0) * 0.8 # hand-made: no two stitches alike
			draw_thread(PackedVector2Array([c - inward * 2.5 - along * (3.0 + wob), c + inward * 3.0, c + inward * (8.0 + wob) + along * 3.0]), 6.5)
		done += length

# Soft round light (or shadow) without a visible edge
func draw_glow(c: Vector2, radius: float, col: Color) -> void:
	draw_texture_rect(tex_glow, Rect2(c - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, col)

func draw_living_flame(wick_tip: Vector2, intensity: float, _lean: float, t_sec: float, iznanka_mix := 0.0, phase := 0.0) -> void:
	if intensity <= 0.02:
		# A snuffed wick keeps a slowly breathing ember
		var emb := 0.6 + 0.4 * sin(t_sec * 1.8 + phase)
		draw_glow(wick_tip, 9.0, Color(1.0, 0.28, 0.06, 0.55 * emb))
		draw_circle(wick_tip, 1.4, Color(1.0, 0.46, 0.14, 0.9 * emb), true, -1.0, true)
		return
	var h := 38.0 * clampf(intensity, 0.15, 1.45)
	var warm := Color(1.0, 0.60, 0.22).lerp(Color(0.95, 0.20, 0.26), iznanka_mix * 0.8)
	var heart := wick_tip + Vector2(0, -h * 0.45)
	draw_glow(heart, h * 3.6, Color(warm, 0.20 * flame_breath))
	draw_glow(heart, h * 1.5, Color(warm.lightened(0.25), 0.42 * flame_breath))
	# The wick sits a little inside the flame
	var cell := Vector2(h / 0.78 * 0.667, h / 0.78)
	var idx := posmod(int(round(phase * 2.0)), 4)
	draw_texture_rect_region(flame_view.get_texture(), Rect2(wick_tip + Vector2(-cell.x * 0.5, 2.5 - cell.y * 0.92), cell), Rect2(idx * 160.0, 0, 160, 240))

func draw_living_candle_prop(candle_pos: Vector2, level_float: float, candle_int: int, lean: float, t_sec: float, iznanka_mix: float, particles: Array) -> void:
	# Soft shadow under iron candlestick dish
	draw_glow(candle_pos + Vector2(0, 40.0), 74.0, Color(0, 0, 0, 0.8))

	# Draw clean painted dripping beeswax candle body + charred wick (116x116)
	var prop_size := Vector2(118.0, 118.0)
	var prop_tl := candle_pos - Vector2(59.0, 56.0)
	var body_lit := clampf(0.50 + level_float * 0.14, 0.46, 1.14)
	var body_mod := Color(body_lit, body_lit * (0.96 - 0.10 * iznanka_mix), body_lit * (0.92 - 0.08 * iznanka_mix), 1.0)
	draw_texture_rect(tex_prop_candle, Rect2(prop_tl, prop_size), false, body_mod)

	# Wick tip & molten wax crater coordinates mapped to 180x180 -> 118x118 prop
	var wick_tip := prop_tl + Vector2(89.5 / 180.0, 57.5 / 180.0) * prop_size
	var wax_pool := prop_tl + Vector2(90.0 / 180.0, 70.0 / 180.0) * prop_size

	# Shimmering liquid molten wax glow inside top crater when lit!
	if level_float > 0.04:
		var pool_col := Color(1.0, 0.72, 0.30, 0.55 * clampf(level_float / 3.0, 0.2, 1.0) * flame_breath)
		draw_glow(wax_pool, 24.0, pool_col.lerp(Color(1.0, 0.28, 0.38, pool_col.a), iznanka_mix * 0.6))

	# Rising Smoke Wisps & Floating Golden Sparks behind/around main flame
	for p in particles:
		var life_u := clampf(float(p.age) / maxf(0.01, float(p.max_age)), 0.0, 1.0)
		if String(p.kind) == "smoke":
			draw_glow(p.pos, lerpf(6.0, 26.0, life_u), Color(0.68, 0.72, 0.78, sin(life_u * PI) * 0.30))
		else:
			var a := (1.0 - life_u) * 0.92
			var sc_col := Color(1.0, 0.78, 0.28, a).lerp(Color(1.0, 0.32, 0.44, a), iznanka_mix * 0.7)
			draw_glow(p.pos, lerpf(6.0, 2.5, life_u), sc_col)

	# Main Living Beeswax Flame scaling smoothly with candle power (0..5)
	var main_int := 0.0 if candle_int <= 0 and level_float < 0.08 else (0.52 + level_float * 0.17)
	draw_living_flame(wick_tip, main_int, lean, t_sec, iznanka_mix, 0.0)

	# 5 Miniature Brass Votive Tapers arced around the saucer rim showing exact 0..5 Candle pips!
	for i in 5:
		var ang := lerpf(PI * 0.80, PI * 0.20, float(i) / 4.0)
		var base_p := candle_pos + Vector2(cos(ang) * 42.0, 29.0 + sin(ang) * 12.0)
		# Tiny brass cup & beeswax stub
		draw_circle(base_p + Vector2(0, 3.0), 4.8, Color(0, 0, 0, 0.72))
		draw_circle(base_p + Vector2(0, 2.0), 4.0, Color("5a4324") if i < candle_int else Color("2a2016"))
		draw_line(base_p + Vector2(0, 1.0), base_p + Vector2(0, -4.0), Color("e6c37a") if i < candle_int else Color("5e5042"), 2.6, true)
		if i < candle_int:
			draw_living_flame(base_p + Vector2(0, -4.5), 0.30, lean * 0.8, t_sec, iznanka_mix, float(i) * 1.37 + 0.6)
		else:
			draw_circle(base_p + Vector2(0, -4.5), 1.3, Color(0.32, 0.26, 0.22, 0.8))
