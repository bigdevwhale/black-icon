extends RefCounted

# 60 FPS Curved Fan, Deal Flip, Spring Hover & Drag Kinematics for Cards («Чёрная Икона»)

var lift := {}        # card uid -> float (0..1 hover elevation)
var arrivals := {}    # slot idx -> {start, dur}
var floats := []      # floating combat damage/status popups

func reset_hand(hand: Array, now: float) -> void:
	arrivals.clear()
	for i in hand.size():
		arrivals[i] = {"start": now + i * 0.065, "dur": 0.36}

func step(delta: float, now: float, hovered_uid: String) -> void:
	for k in lift.keys():
		var target := 1.0 if k == hovered_uid else 0.0
		lift[k] = lerpf(lift[k], target, minf(1.0, delta * 15.0))
		if target == 0.0 and lift[k] < 0.005:
			lift.erase(k)
	if hovered_uid != "" and not lift.has(hovered_uid):
		lift[hovered_uid] = minf(1.0, delta * 15.0)

	for slot in arrivals.keys():
		var f: Dictionary = arrivals[slot]
		if now >= float(f.start) + float(f.dur):
			arrivals.erase(slot)

	for i in range(floats.size() - 1, -1, -1):
		floats[i].t += delta
		floats[i].pos += floats[i].vel * delta
		floats[i].vel.y += 65.0 * delta
		if floats[i].t >= floats[i].dur:
			floats.remove_at(i)

func spawn_float(pos: Vector2, text: String, col: Color, rise := 62.0) -> void:
	floats.append({
		"pos": pos,
		"vel": Vector2(randf_range(-18.0, 18.0), -rise),
		"text": text,
		"col": col,
		"t": 0.0,
		"dur": 0.95
	})

func compute_fan_pose(idx: int, count: int, uid: String, screen_size: Vector2, card_size: Vector2, now: float) -> Dictionary:
	var mid := (count - 1) * 0.5
	var rel := float(idx) - mid
	# Reserve the side rails for the hero and the end-turn seal.
	var spread := minf(card_size.x + 9.0, (screen_size.x - 366.0) / maxf(1, count))
	var base_x := screen_size.x * 0.5 + rel * spread
	var arch_drop := absf(rel) * 2.0
	var base_y := screen_size.y - card_size.y * 0.5 - 16.0 + arch_drop
	var base_ang := clampf(rel * 0.009, -0.024, 0.024)
	var h: float = lift.get(uid, 0.0)
	var center := Vector2(base_x, base_y - h * (6.0 + arch_drop))
	var ang := lerpf(base_ang, 0.0, h)
	var sc := Vector2(lerpf(1.0, 187.0 / card_size.x, h), 1.0 + h * 0.04)
	var show_back := false

	if arrivals.has(idx):
		var f: Dictionary = arrivals[idx]
		var raw_t := clampf((now - float(f.start)) / float(f.dur), 0.0, 1.0)
		var p := 1.0 - pow(1.0 - raw_t, 3.0)
		var deck_origin := Vector2(96.0, screen_size.y - 72.0)
		var arc := sin(raw_t * PI) * 54.0
		center = deck_origin.lerp(center, p) + Vector2(0, -arc)
		ang = lerpf(-0.45, ang, p)
		var turn := cos(PI * smoothstep(0.08, 0.74, raw_t))
		show_back = turn > 0.0
		sc *= Vector2(maxf(0.04, absf(turn)), 1.0) * lerpf(0.45, 1.0, p)

	return {
		"center": center,
		"angle": ang,
		"scale": sc,
		"back": show_back,
		"lift": h
	}
