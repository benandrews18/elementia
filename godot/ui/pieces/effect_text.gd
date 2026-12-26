## An effect's text (a badge's, a galactic card's, a capstone ability's) with its
## keywords styled the same everywhere (the user, 2026-12-16): the 4 colours with
## their icon, points green, multiplier purple/gold, plating gold/silver, the
## actions bold, Plays with the card icon, Collection with the star.
class_name EffectText

const SUITS := ["metal", "earth", "reactive", "organic"]
const ITEMS := ["Water", "Sugar", "Furnace"]  # Fruit Cake's and Coral Reef's, by their picture
const STATIONS := {"Power Plant": "The Power Plant", "Greenhouse": "Greenhouse", "Forest": "Old Growth Forest",
	"Ocean": "The Ocean", "Deep Mine": "Deep Mine", "Bakery": "The Bakery", "City": "The City", "Observatory": "The Observatory"}

static var _re: RegEx


## text as BBCode, its icons px tall; `dark`: on a dark background (lighter colours).
static func bb(text: String, px: int, dark: bool) -> String:
	if _re == null:
		_re = RegEx.create_from_string("(?:[+x×]\\d+ multiplier)|(?:[+x×]?\\d+ points?)|(?:Gold|Silver)-Plated|Tier \\d"
			+ "|\\b(?:Metal|Earth|Reactive|Organic|Water|Sugar|Furnace|Power Plant|Greenhouse|Forest|Ocean|Deep Mine|Bakery|City|Observatory)\\b"
			+ "|(?i:\\bdiscard pile\\b|\\b(?:upgrade|convert|draw|discard)(?:s|ed|n)?\\b|\\bplays?\\b|\\bcollections?\\b)")
	var pts := Color("#7ee08a") if dark else Color("#23803a")
	var mult := Color("#c7a4ff") if dark else Color("#6a3fc0")
	var out := ""
	var at := 0
	for m in _re.search_all(text):
		var w := m.get_string()
		var low := w.to_lower()
		var s := ""
		if w.ends_with("multiplier"):
			s = _b(w, mult)
		elif low.ends_with("point") or low.ends_with("points"):
			s = _b(w, pts)
		elif w.ends_with("-Plated"):
			s = _b(w, (Tok.GOLD_BRIGHT if dark else Color("#a8740a")) if w.begins_with("Gold") else Color("#c9d3dc") if dark else Color("#6f7d89"))
		elif SUITS.has(low):
			s = _img("suitdisc:" + low, px) + _b(w, Color(Data.t("SUIT_COLOR")[low]).lightened(0.25 if dark else 0.0))
		elif ITEMS.has(w):
			s = _img(Data.t("ITEM_EMOJI").get(w, ""), px) + "[b]%s[/b]" % w
		elif STATIONS.has(w):
			s = _img(Catalog.station(STATIONS[w]).emoji, px) + "[b]%s[/b]" % w
		elif low.begins_with("play"):
			s = _img("ui:play", px) + "[b]%s[/b]" % w
		elif low.begins_with("collection"):
			s = _img("⭐", px) + "[b]%s[/b]" % w
		else:
			s = "[b]%s[/b]" % w
		out += text.substr(at, m.get_start() - at) + s
		at = m.get_end()
	return out + text.substr(at)


## The one size badges' and galactic effects' texts share in a w x h box: the largest at
## which 9 in 10 of them fit (the user, 2026-12-16). Cached per box.
static var _common := {}
const MOST := 18
const LEAST := 7

static func common_px(w: float, h: float) -> int:
	var key := Vector2i(roundi(w), roundi(h))
	if not _common.has(key):
		var best := []
		for row in Data.t("BADGES") + Data.t("GALACTIC"):
			best.append(fit_px(str(row.text), w, h, MOST))
		best.sort()
		_common[key] = best[int(best.size() * 0.1)]  # 90% fit at this or bigger
	return _common[key]


## How tall this text is at px, w wide (measured as fit_px does).
static func text_h(text: String, w: float, px: int, gap := LINE) -> float:
	bb("", 1, true)
	var font := Tok.font(900)
	var lines := roundi(font.get_multiline_string_size(_re.sub(text, "MM$0", true), HORIZONTAL_ALIGNMENT_CENTER, w, px).y / font.get_height(px))
	return lines * font.get_height(px) + (lines - 1) * gap


## The biggest size, at most `most`, this text fits a w x h box at: measured all bold,
## each keyword with an icon's room before it, so the real one surely fits.
static func fit_px(text: String, w: float, h: float, most: int) -> int:
	bb("", 1, true)  # the keywords' pattern
	var plain := _re.sub(text, "MM$0", true)
	var font := Tok.font(900)
	var px := most
	while px > LEAST:
		var lines := roundi(font.get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_CENTER, w, px).y / font.get_height(px))
		if lines * font.get_height(px) + (lines - 1) * LINE <= h:
			break
		px -= 1
	return px


const LINE := -4  # the texts' line spacing


static func _b(w: String, c: Color) -> String:
	return "[b][color=#%s]%s[/color][/b]" % [c.to_html(false), w]


static func _img(key: String, px: int) -> String:
	var tex := Data.icon(key) if key != "" else null
	return "[img=%dx%d]%s[/img] " % [px, px, tex.resource_path] if tex else ""


## A label made for an effect's text, as rich text: the same place, size, font,
## colour and alignment. In a parent already: put in its place.
static func of(l: Label, extra := "") -> RichTextLabel:
	var r := RichTextLabel.new()
	var px := l.get_theme_font_size("font_size")
	var ink := l.get_theme_color("font_color")
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = l.autowrap_mode if l.autowrap_mode != TextServer.AUTOWRAP_OFF else TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_override("normal_font", l.get_theme_font("font"))
	r.add_theme_font_override("bold_font", Tok.font(900))
	r.add_theme_font_size_override("normal_font_size", px)
	r.add_theme_font_size_override("bold_font_size", px)
	r.add_theme_color_override("default_color", ink)
	r.add_theme_constant_override("line_separation", l.get_theme_constant("line_spacing") if l.has_theme_constant_override("line_spacing") else 0)
	var body := bb(l.text, px + 2, ink.get_luminance() > 0.5) + extra
	r.text = "[center]%s[/center]" % body if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else body
	r.position = l.position
	r.size = l.size
	r.custom_minimum_size = l.custom_minimum_size
	r.size_flags_horizontal = l.size_flags_horizontal
	r.size_flags_vertical = l.size_flags_vertical
	if l.has_meta("cmp"):
		r.set_meta("cmp", l.get_meta("cmp"))
	if l.get_parent():
		l.replace_by(r)
	l.free()
	return r


## Metropolis' Rent: its buildings' pictures, a line under its text (the user, 2026-12-16).
static func extra(cap: String, kind: String, px: int) -> String:
	if cap != "Metropolis" or kind != "always":
		return ""
	return "\n" + "".join(Data.t("DRAFT_BUILDINGS").map(func(n): return _img(Data.t("ITEM_EMOJI").get(n, ""), px)))
