extends RefCounted
# English for a game that thinks in Russian. Rules, saves and data keep their Russian words;
# a line is turned into English only when it is about to be drawn, so the language can change at any moment.
# english.gd holds the pairs. Lines built from pieces are matched by their %d / %s forms,
# then piece by piece, longest known piece first.

var words: Dictionary = load("res://game/english.gd").WORDS
var upper := {} # the same lines in capitals
var plain := {} # first letter -> known pieces, longest first
var forms := [] # {key, whole, head, specs, weight}
var stems := {} # first word of a card name -> its English word: chimeras are named after both halves
var missed := {} # what stayed Russian, for the tests
var cyr := RegEx.create_from_string("[А-Яа-яЁё]")
var spec := RegEx.create_from_string("%([+]?)([ds%])")

func _init() -> void:
	for key: String in words:
		if cyr.search(key) == null:
			continue
		if spec.search(key) == null:
			upper[key.to_upper()] = words[key].to_upper()
			var first := key.left(1)
			if not plain.has(first):
				plain[first] = []
			plain[first].append(key)
		else:
			_add_form(key)
	for first in plain:
		plain[first].sort_custom(func(a, b): return a.length() > b.length())
	forms.sort_custom(func(a, b): return a.weight > b.weight)
	var cards: Dictionary = load("res://game/data.gd").CARDS
	for id in cards:
		for side in ["face", "reverse"]:
			if cards[id].has(side):
				var title := String(cards[id][side].name)
				var stem := title.get_slice(" ", 0)
				if not stems.has(stem) and words.has(title):
					stems[stem] = String(words[title]).trim_prefix("The ").get_slice(" ", 0)

func _add_form(key: String) -> void:
	var rx := ""
	var specs := []
	var at := 0
	var weight := 0
	for hit in spec.search_all(key):
		rx += _escape(key.substr(at, hit.get_start() - at))
		weight += hit.get_start() - at
		at = hit.get_end()
		match hit.get_string(2):
			"d":
				rx += "([+-]\\d+)" if hit.get_string(1) == "+" else "([−-]?\\d+)"
				specs.append("d")
			"s":
				rx += "(.*?)"
				specs.append("s")
			"%":
				rx += "%"
	rx += _escape(key.substr(at))
	weight += key.length() - at
	var open := key.begins_with("%s") or key.ends_with("%s") # no telling where it stops inside a longer line
	forms.append({"key": key, "whole": RegEx.create_from_string("(?s)^" + rx + "$"), "head": null if open else RegEx.create_from_string("^" + rx), "specs": specs, "weight": weight})

func _escape(text: String) -> String:
	var out := ""
	for ch in text:
		out += "\\" + ch if ch in "\\^$.|?*+()[]{}-/" else ch
	return out

func of(text: String) -> String:
	if cyr.search(text) == null:
		return text
	var out := _turn(text, 0)
	if not words.has(text) and cyr.search(out) != null:
		missed[text] = out
	return out.replace("«", "“").replace("»", "”")

func _turn(text: String, depth: int) -> String:
	if cyr.search(text) == null:
		return text
	var known = _known(text)
	if known != null:
		return known
	if depth < 4:
		for form in forms:
			var hit: RegExMatch = form.whole.search(text)
			if hit != null:
				var out := _fill(form, hit, depth)
				if cyr.search(out) == null:
					return out
	return _pieces(text, depth)

# A known line, also with its first letter raised or lowered, or all in capitals
func _known(text: String):
	if words.has(text):
		return words[text]
	var flip := _flip(text)
	if words.has(flip):
		return _as_in(text, words[flip])
	if text.length() > 1 and text == text.to_upper() and upper.has(text):
		return upper[text]
	return null

func _flip(text: String) -> String:
	var first := text.left(1)
	return (first.to_upper() if first == first.to_lower() else first.to_lower()) + text.substr(1)

func _as_in(text: String, english: String) -> String:
	var first := text.left(1)
	if first == first.to_upper():
		return english.left(1).to_upper() + english.substr(1)
	if english.length() > 1 and english[1] == english[1].to_upper(): # HP stays HP
		return english
	return english.left(1).to_lower() + english.substr(1)

func _fill(form: Dictionary, hit: RegExMatch, depth: int) -> String:
	var english: String = words[form.key]
	var out := ""
	var at := 0
	var n := 1
	for gap in spec.search_all(english):
		out += english.substr(at, gap.get_start() - at)
		at = gap.get_end()
		if gap.get_string(2) == "%":
			out += "%"
			continue
		var got := hit.get_string(n)
		out += _turn(got, depth + 1) if form.specs[n - 1] == "s" else got
		n += 1
	return out + english.substr(at)

func _letter(ch: String) -> bool:
	return cyr.search(ch) != null

func _pieces(text: String, depth: int) -> String:
	var out := ""
	var i := 0
	while i < text.length():
		var rest := text.substr(i)
		var took := 0
		var said := ""
		var first := rest.left(1)
		for start: String in [first, first.to_upper() if first == first.to_lower() else first.to_lower()]:
			for key: String in plain.get(start, []):
				if key.length() <= took:
					break
				var same: bool = rest.begins_with(key) or (start != first and rest.substr(1).begins_with(key.substr(1)))
				if same and not (_letter(key.right(1)) and _letter(rest.substr(key.length(), 1))):
					took = key.length()
					said = words[key] if start == first else _as_in(rest, words[key])
					break
			if start == first and first.to_upper() == first.to_lower():
				break
		if depth < 4:
			for form in forms:
				if form.head == null or form.weight < 3:
					continue
				var hit: RegExMatch = form.head.search(rest)
				if hit != null and hit.get_end() > took and not (_letter(hit.get_string().right(1)) and _letter(rest.substr(hit.get_end(), 1))):
					var filled := _fill(form, hit, depth + 1)
					if cyr.search(filled) == null:
						took = hit.get_end()
						said = filled
		if took == 0: # an unknown word goes over whole, anything else sign by sign
			took = 1
			if _letter(first):
				while took < rest.length() and _letter(rest[took]):
					took += 1
			said = rest.left(took)
			said = stems.get(said, said)
		out += said
		i += took
	return out
