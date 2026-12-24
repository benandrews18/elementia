## The Display Mat's combo chips: the round icons over the mat, what each
## counts, and the ones a play would add. Built here, placed by the mat.
class_name MatChips
extends RefCounted

## How chips fit on one row w wide: the gap closes up as they pile on, down
## to MIN_GAP (a circle just clear of the last one's number); past that they
## shrink. {gap, k}
const MIN_GAP := -5.0


## Each combo's count as its chip shows it (combo_chips()).
static func _combo_counts(sc: Dictionary) -> Dictionary:
	var n := {}
	for kind in ["station", "suit", "component"]:
		for g in sc.combos[kind]:
			n[kind + ":" + g.name] = int(g.k)
	for t in sc.together.combos:
		n[t.kind + ":" + t.name] = n.get(t.kind + ":" + t.name, 0) + int(t.k)
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	n.collection = sc.cols.filter(func(c): return found.has(c.id)).size()
	n.new = sc.cols.size() - n.collection
	return n


## The chips a play would add or grow (before -> after), and a chip for
## each item it would complete (with its recipe: x2, x3 made in one play).
static func _preview_chips(before: Dictionary, after: Dictionary) -> Array:
	var was := _combo_counts(before)
	var now := _combo_counts(after)
	var out := []
	for c in combo_chips(after, false):
		var k: String = c.get_meta("combo", "")
		if k != "" and now.get(k, 0) != was.get(k, 0):
			out.append(c)
		else:
			c.free()
	var homestead: bool = after.sigs.any(func(g): return g.name == "Homestead")
	for nm in after.completeNames:
		if not before.completeNames.has(nm):
			var x: int = (3 if homestead else 2) + (1 if after.together.complete.has(nm) else 0)
			out.append(_chip(_icon_circle(Data.t("ITEM_EMOJI").get(nm, ""), Tok.PARCHMENT, Tok.GOLD, 2), "×%d" % x))
	return out


## A capstone chip's effect, popped (Ability.pop): Draft & Craft's own text, else Classic's rule.
static func _sig_pop(nm: String) -> void:
	var t: String = Data.t("DRAFT_SIGNATURES").get(nm, "") if Draft.on(Game.state) else ""
	if Draft.on(Game.state) and Data.t("DRAFT_CAPS").has(nm):
		Ability.pop_kind(nm, "always")
		return
	Ability.pop(Data.t("ITEM_EMOJI")[nm], t if t != "" else String(Data.t("CAPSTONE_SIGNATURES").get(nm, nm)))


## The mat's combo chips, in order: the challenge (live:
## only on the mat itself), the signature cards, station, suit and component
## combos, the collections star, and "!" for an undiscovered collection.
static func combo_chips(sc: Dictionary, live := true) -> Array:
	var chips := []
	var o = Orders.current(Game.state) if live else null
	if o != null:
		chips.append(_order_chip(o, sc))
		chips[-1].set_meta("combo", "order")
		chips[-1].set_meta("tip", "order")  # the challenge hint's 💡
		chips[-1].gui_input.connect(func(ev): if Tap.tap(ev) and App.current: OrderInfo.open(App.current))
	for g in sc.sigs:  # the picked capstones and a Cruise Ship on the mat: a tap shows its effect (the user, 2026-12-16; its card before)
		var cap := _chip(_icon_circle(Data.t("ITEM_EMOJI")[g.name], Tok.PARCHMENT, Tok.GOLD, 2), "" if live else g.label, 0.45 if not g.on else 1.0)  # the mat's own: no number (the user, 2026-11-29)
		cap.set_meta("cap", g.name)
		Juice._ignore_mouse(cap)
		cap.mouse_filter = Control.MOUSE_FILTER_STOP
		var nm: String = g.name
		cap.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: _sig_pop(nm))
		chips.append(cap)
	var twice := {}  # a combo made inside a play counts again: its count too (3 played together: 6)
	for t in sc.get("together", {}).get("combos", []):
		twice[t.kind + ":" + t.name] = twice.get(t.kind + ":" + t.name, 0) + int(t.k)
	for g in sc.combos.station:
		chips.append(_counted(_icon_circle(Catalog.station(g.name).emoji, Tok.station_color(g.name), Color.TRANSPARENT, 0, true), g.k + twice.get("station:" + g.name, 0)))
		chips[-1].set_meta("combo", "station:" + g.name)
	for g in sc.combos.suit:
		chips.append(_counted(_icon_circle("suit:" + g.name, Tok.suit_color(g.name)), g.k + twice.get("suit:" + g.name, 0)))
		chips[-1].set_meta("combo", "suit:" + g.name)
	for g in sc.combos.component:
		var em = Data.t("ITEM_EMOJI").get(g.name)
		chips.append(_counted(_icon_circle(em if em else "", Tok.PARCHMENT, Color.TRANSPARENT, 0, true), g.k + twice.get("component:" + g.name, 0)))
		chips[-1].set_meta("combo", "component:" + g.name)
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	var known: Array = sc.cols.filter(func(c): return found.has(c.id))
	if not known.is_empty():
		var star := _icon_circle("", Color("#241c3a"), Color("#8a5ce0"), 1.5)
		var st_ic := Tok.star(Tok.STAR_GOLD, 15)
		st_ic.position = Vector2(6, 5.5)
		star.add_child(st_ic)
		chips.append(_counted(star, known.size(), Color("#8a5ce0"), Color.WHITE))
		chips[-1].set_meta("combo", "collection")
	if sc.cols.any(func(c): return not found.has(c.id)):
		chips.append(_chip(_text_circle("!", 18, Color.WHITE, Tok.BAD, Color.WHITE, 2), ""))
		chips[-1].set_meta("combo", "new")
	return chips


## c inside a holder k times its size (the challenge chip), the holder
## taking over what the row reads (combo, tip).
static func _bigger(c: Control, k: float) -> Control:
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_PASS
	hold.custom_minimum_size = c.custom_minimum_size * k
	for m in ["combo", "tip", "cap"]:
		if c.has_meta(m):
			hold.set_meta(m, c.get_meta(m))
	c.scale = Vector2(k, k)
	hold.add_child(c)
	return hold


## A row drawn k times its size: the counts still at least MIN_TEXT on screen, their bubbles grown to fit.
static func floor_counts(n: Node, k: float) -> void:
	for c in n.get_children():
		if not c is Control:
			continue
		var s: float = k * c.scale.y
		var l := c as Label
		if l and l.has_theme_stylebox_override("normal") and l.get_theme_font_size("font_size") * s < Tok.MIN_TEXT:
			var px := ceili(Tok.MIN_TEXT / s)
			var mid := l.position + l.size / 2
			var tw := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			l.add_theme_font_size_override("font_size", px)
			l.size = Vector2(maxf(tw + 8, px + 5), px + 5)
			l.position = mid - l.size / 2
		floor_counts(c, s)


static func row_fit(chips: Array, w: float, most: float) -> Dictionary:
	var sum := 0.0
	for c: Control in chips:
		sum += c.custom_minimum_size.x
	var n := chips.size() - 1
	var gap := most if n < 1 else clampf((w - sum) / n, MIN_GAP, most)
	return {"gap": gap, "k": minf(1.0, w / maxf(1.0, sum + gap * n))}


## .mm-combo: an icon circle, padding 6px 7px 2px 3px; its label (a count,
## "+8", "×2") a bubble on the circle's top-right corner, never a line under
## it (the user, 2026-11-27: the chip rows stay compact).
static func _chip(circle: Control, label: String, alpha := 1.0, color := Tok.GOLD, ink := Color.TRANSPARENT) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	circle.position = Vector2(3, 6)
	c.add_child(circle)
	c.custom_minimum_size = Vector2(37, 6.0 + 27.0 + 2.0)
	var num: Label = circle.get_node("Count")
	num.visible = label != ""
	if num.visible:
		num.text = label
		num.add_theme_color_override("font_color", ink if ink.a > 0 else (Color.WHITE if color == Tok.BAD else Tok.CARD_INK))
		num.remove_theme_stylebox_override("normal")  # measured without it
		var w := maxf(17, num.get_minimum_size().x + 6 + 3)
		num.add_theme_stylebox_override("normal", Tok.box(color, 9, 1.5))
		num.size = Vector2(w, 17)
		num.position = Vector2(maxf(27 + 8 - w, 13), -6)  # a count overhangs the corner; a wider label (+55, ×0.75) runs on right, clear of the icon
		circle.move_child(num, -1)
		c.custom_minimum_size.x = maxf(37, 3 + num.position.x + w + 2)
	c.modulate.a = alpha
	c.set_meta("alpha", alpha)
	return c


## The multiplier an icon over the mat adds now, a bubble on its top-right corner as a
## combo's count; 0: none. The icon stays between redraws, so its bubble is changed, not added.
static func mult_on(c: Control, n: int) -> void:
	var num: Label = c.get_node_or_null("Mult")
	if num == null:
		if n == 0:
			return
		num = Tok.label("", 11, Tok.CARD_INK, 900)
		num.name = "Mult"
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.add_theme_stylebox_override("normal", Tok.box(Tok.GOLD, 9, 1.5))
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(num)
	num.visible = n != 0
	num.text = "+%d" % n
	num.size = Vector2(maxf(17, Tok.font(900).get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 7), 17)
	num.position = Vector2(c.size.x + 3 - num.size.x, -4)


## A chip whose icon carries a count badge on its top-right corner.
static func _counted(circle: Control, n: int, bg := Tok.GOLD, ink := Tok.CARD_INK) -> Control:
	return _chip(circle, str(n), 1.0, bg, ink)


static func _order_chip(o: Dictionary, sc: Dictionary) -> Control:
	var grand: bool = o.id == "grand"
	var kind = null if grand else Orders.KINDS[o.id][0]
	var ok := Orders.met(o, Mat.on_mat(Game.state), sc.total, Game.state)
	var lc = Orders.frozen(Game.state)
	if lc != null and not grand:  # between checks: as the check scored it
		ok = float(lc.mult) > 1.0 if kind == "request" else float(lc.mult) >= 1.0
	var circle: Control
	match "chal" if Data.icons.has("chal:" + o.id) else o.id:  # its own badge (the user, 2026-12-19)
		"chal":
			circle = _icon_circle("chal:" + o.id, Color.TRANSPARENT, Tok.GOLD, 0)
		"stationWeek", "closedStation", "trendShift":
			circle = _icon_circle(Catalog.station(o.p).emoji, Tok.CREAM, Tok.GOLD, 2)
		"suitSet", "drought":
			circle = _icon_circle("suit:" + o.p, Tok.CREAM, Tok.GOLD, 2)
		"doubleDrought":  # both banned suits, side by side
			circle = _icon_circle("", Tok.CREAM, Tok.GOLD, 2)
			var two: PackedStringArray = o.p.split("|")
			for i in 2:
				var ic := Tok.icon("suitdisc:" + two[i], 11)
				ic.position = Vector2(2.5 + i * 11, 8)
				circle.add_child(ic)
		_:
			var glyph := glyph_of(o)
			if kind == "rule":  # a station's rule: the station
				circle = _icon_circle(Catalog.station(o.p).emoji, Tok.CREAM, Tok.GOLD, 2)
			elif o.id == "collector":  # ★: drawn (not in Nunito)
				circle = _icon_circle("", Tok.CREAM, Tok.GOLD, 2)
				var st := Tok.star(Tok.GOLD, 15)
				st.position = Vector2(6, 5.5)
				circle.add_child(st)
			else:  # an emoji: its Noto image
				circle = _icon_circle(glyph, Tok.CREAM, Tok.GOLD, 2)
	if o.id in ["closedStation", "trendShift", "drought", "doubleDrought", "spreadOut"] and not Data.icons.has("chal:" + o.id):  # crossed out, as in its window (OrderInfo._rule)
		circle.add_child(Tok.icon("🚫", 27))
	var bad: bool = kind == "restriction" and not ok
	if bad:
		circle.get_meta("box").border_color = Tok.BAD
		circle.get_meta("box").set_border_width_all(2)
		circle.get_meta("box").bg_color = Color("#371913")
	var chip := _chip(circle, "", 1.0 if bad or kind == "rule" or (kind == "request" and ok) else 0.55, Tok.BAD if bad else Tok.GOLD)
	return chip


## A challenge's own icon (a station's or a suit's: by its kind).
static func glyph_of(o: Dictionary) -> String:
	if o.id in ["stationWeek", "closedStation", "trendShift"] or Orders.is_rule(o):
		return Catalog.station(o.p).emoji
	if o.id in ["suitSet", "drought"]:
		return "suit:" + o.p
	return {"grand": "🏛️", "collector": "★", "fullRecipe": "🧩", "commonThread": "🧵", "freshFaces": "🆕",
		"rainbow": Data.t("ITEM_EMOJI")["Rainbow"], "grandTour": "🗺️",
		"shortTable": "🪑", "thinStock": "📦", "spreadOut": "🏠"}.get(o.id, "?")


static func _num(x: float) -> String:
	return str(int(x)) if x == int(x) else str(x)


## A 27px circle holding an icon. outline: the dark icon edge
## used on station and item icons.
static func _icon_circle(key: String, bg: Color, border := Color.TRANSPARENT, bw := 0.0, outline := false) -> Panel:
	var p: Panel = Tok.make("res://ui/screens/mat/combo_chip.tscn")
	p.get_node("Count").visible = false
	var ic: TextureRect = p.get_node("Icon")
	var sb := Tok.box(bg, 13.5, bw, border)
	p.add_theme_stylebox_override("panel", sb)
	p.set_meta("box", sb)
	if key.begins_with("suit:") or key.begins_with("chal:"):  # the suit disc, or a challenge's own badge, fills the circle (the user, 2026-11-28; 2026-12-19)
		sb.bg_color = Color.TRANSPARENT
		ic.texture = Data.icon("suitdisc:" + key.substr(5) if key.begins_with("suit:") else key)
		ic.position = Vector2.ZERO
		ic.size = p.size
	else:
		ic.texture = Data.icon(key) if key != "" else null
		if outline or Tok._is_item(key):
			ic.material = Tok.outline(18)
	return p


static func _text_circle(text: String, px: float, ink: Color, bg: Color, border: Color, bw: float) -> Panel:
	var p := _icon_circle("", bg, border, bw)
	var l := Tok.label(text, px, ink, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.add_child(l)
	return p


## The cards in a live station, suit or component combo (a solid gold
## border: the user, 2026-11-26).
static func combo_members(cards: Array, sc: Dictionary) -> Dictionary:
	var out := {}
	for c in cards:
		if sc.combos.station.any(func(g): return c.stations.has(g.name)) or sc.combos.suit.any(func(g): return c.pips.has(g.name)) 				or sc.combos.component.any(func(g): return c.name == g.name or Mat.direct_items(c).has(g.name)):
			out[c.name] = true
	return out


## The cards that get a ⭐ (name -> the collection's id; the user,
## 2026-11-26): each known collection
## whose cards are all on screen (the hand and the mat) with at least one
## still in the hand (not when all are on the mat).
static func starred(h: Dictionary) -> Dictionary:
	var out := {}
	var found: Array = Util.get_or(Progress.prefs, "everUnlockedMatCollections", [])
	var on_mat: Array = Game.state.get("mat", [])
	for col in Mat.collections():
		if found.has(col.id) and col.items.all(func(n): return h.hand.has(n) or on_mat.has(n)) and col.items.any(func(n): return h.hand.has(n)):
			for n in col.items:
				if not out.has(n):  # in two: its first collection's
					out[n] = col.id
	return out
