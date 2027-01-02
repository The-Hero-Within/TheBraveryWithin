extends SceneTree

## Verifies BMFont ↔ Aseprite sheet mapping and that Godot draws the right advances.
## Godot --path . --headless -s res://Scripts/Dev/aseprite_font_verify.gd

const FONT_PATH := "res://Assets/UI/aseprite_font.fnt"
const FONT_SIZE := 8
const TEST_WORDS: Array[String] = ["NAME", "ITEMS", "ATTACK"]

# LAF SpriteSheetTypeface rects (glyph index = codepoint - 32 + 2)
const _LAF_WIDTHS: Dictionary = {
	65: 5, 67: 5, 69: 5, 73: 2, 75: 5, 77: 6, 78: 5, 83: 5, 84: 6,
}


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors: PackedStringArray = []
	var font: Font = load(FONT_PATH) as Font
	if font == null:
		push_error("ASEPRITE_FONT_VERIFY: failed to load font")
		quit(1)
		return

	# The sheet's letters are black, which no tint can change. The .fnt must import them as white.
	var bitmap: FontFile = font as FontFile
	var sheet: Image = bitmap.get_texture_image(0, bitmap.get_size_cache_list(0)[0], 0)
	var letter: Color = sheet.get_pixel(13, 23)
	if letter != Color.WHITE:
		errors.append("Letters must import as solid white so label colors show, got %s" % letter)

	var fnt_rects: Dictionary = _parse_fnt_rects()
	for word: String in TEST_WORDS:
		var expected_width: int = 0
		for i: int in word.length():
			var cp: int = word.unicode_at(i)
			if not fnt_rects.has(cp):
				errors.append("%s: .fnt missing char U+%04X" % [word, cp])
				continue
			var fr: Dictionary = fnt_rects[cp]
			var laf: Rect2i = _laf_rect(cp)
			if fr["x"] != laf.position.x or fr["y"] != laf.position.y or fr["w"] != laf.size.x:
				errors.append(
					"%s: U+%04X .fnt=%s LAF=%s"
					% [word, cp, str(fr), str(laf)]
				)
			expected_width += int(fr["w"])
			var gid: int = font.get_glyph_index(FONT_SIZE, cp, 0)
			if gid == 0:
				errors.append("%s: Godot missing glyph U+%04X" % [word, cp])

		var ascii: String = _render_word_ascii(fnt_rects, word)
		var size: Vector2 = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		if size.x < float(expected_width) - 0.5:
			errors.append(
				'%s: string width %.1f narrower than glyph sum %d (ascii=%s)'
				% [word, size.x, expected_width, ascii]
			)
		else:
			print(
				'ASEPRITE_FONT_VERIFY: "%s" OK godot_width=%.0f glyph_sum=%d ascii=%s'
				% [word, size.x, expected_width, ascii]
			)

	if errors.is_empty():
		print("ASEPRITE_FONT_VERIFY: OK")
		quit(0)
	else:
		for e: String in errors:
			push_error("ASEPRITE_FONT_VERIFY: " + e)
		quit(1)


func _parse_fnt_rects() -> Dictionary:
	var out: Dictionary = {}
	var text: String = FileAccess.get_file_as_string(FONT_PATH)
	for line: String in text.split("\n"):
		if not line.begins_with("char "):
			continue
		var id: int = -1
		var x: int = 0
		var y: int = 0
		var w: int = 0
		var h: int = 0
		for token: String in line.split(" ", false):
			if token.begins_with("id="):
				id = int(token.substr(3))
			elif token.begins_with("x="):
				x = int(token.substr(2))
			elif token.begins_with("y="):
				y = int(token.substr(2))
			elif token.begins_with("width="):
				w = int(token.substr(6))
			elif token.begins_with("height="):
				h = int(token.substr(7))
		if id >= 0:
			out[id] = {"x": x, "y": y, "w": w, "h": h}
	return out


func _laf_rect(cp: int) -> Rect2i:
	var gi: int = cp - 32 + 2
	# Mirror Python LAF scan (single source: regenerate script in CI later)
	const LAFA: Dictionary = {
		65: Rect2i(12, 23, 5, 7), 67: Rect2i(34, 23, 5, 7), 69: Rect2i(56, 23, 5, 7),
		73: Rect2i(100, 23, 2, 7), 75: Rect2i(122, 23, 5, 7), 77: Rect2i(144, 23, 6, 7),
		78: Rect2i(155, 23, 5, 7), 83: Rect2i(34, 34, 5, 7), 84: Rect2i(45, 34, 6, 7),
	}
	return LAFA.get(cp, Rect2i()) as Rect2i


func _render_word_ascii(fnt: Dictionary, word: String) -> String:
	var atlas := Image.new()
	if atlas.load(ProjectSettings.globalize_path("res://Assets/UI/aseprite_font.png")) != OK:
		return "?"
	var rows: Array[String] = []
	for _r in 7:
		rows.append("")
	for i: int in word.length():
		var cp: int = word.unicode_at(i)
		if not fnt.has(cp):
			for r in 7:
				rows[r] += "?"
			continue
		var r: Dictionary = fnt[cp]
		var glyph := atlas.get_region(Rect2i(r["x"], r["y"], r["w"], r["h"]))
		for y: int in glyph.get_height():
			var row: String = ""
			for x: int in glyph.get_width():
				row += "#" if glyph.get_pixel(x, y).a8 > 128 else "."
			rows[y] += row
	return "|".join(rows)