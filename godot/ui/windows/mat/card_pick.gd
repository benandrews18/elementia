## Spending an element in a check with cards (card playing, 2026-11-23):
## an Unknown Element shows every card left in the deck (Hand.pick_draw),
## an element the deck's cards of its suit (Hand.suit_draw; the user,
## 2026-11-26: the player chooses). A tap takes the card into the hand.
## Opened from the mat's Elements tab. The layout is ui/windows/mat/card_pick.tscn.
class_name CardPick
extends ParchDialog

const SCENE := "res://ui/windows/mat/card_pick.tscn"
@export var card_w := 94.0


var sym := ""  # the element spent; "": an Unknown Element
var deck := ""  # or the deck's cards to change: "cosmic" (a galactic pack's, DraftGalactic.cosmic_card); "press": a capstone button's (DraftCaps.press_pick)


static func show_on(on: Control, element := "", deck_mode := "") -> CardPick:
	var d: CardPick = Tok.make(SCENE)
	d.sym = element
	d.deck = deck_mode
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	var h = Game.check_hand()
	var grid: GridContainer = $Window/Content/Scroll/Cards
	if deck != "":
		_say()
		_lock()
		tree_exiting.connect(func():  # fewer picked: on
			if deck == "cosmic":
				Game.draft_do(DraftGalactic.cosmic_done)
			elif deck == "press" and DraftCaps.box(Game.state).has("press"):
				Game.draft_do(DraftCaps.press_done))
	elif sym != "":
		var suit: String = Data.t("ELEMENT_SUIT").get(sym, "")
		$Window/Content/Message.text = "%s or tier 1 card for 1 %s." % [
			String(Data.t("ELEMENT_SUIT_LABEL").get(suit, suit)).capitalize(), Data.t("ELEMENT_NAMES").get(sym, sym) + (" element" if StationScreen.is_token(sym) else "")]
	var names := _names(h)
	var t1 := func(n): return Catalog.mat_card(n) != null and Mat.is_tier1(Catalog.mat_card(n))
	for n in names.filter(func(n): return not t1.call(n)):
		grid.add_child(_card(n))
	var small: Array = names.filter(t1)
	if not small.is_empty():  # under their own line and title (the user, 2026-11-28)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		grid.get_parent().remove_child(grid)
		box.add_child(grid)
		$Window/Content/Scroll.add_child(box)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		for k in 3:
			if k == 1:
				var l := Tok.label("TIER 1", 13, Color("#7a5a32"), 900)
				head.add_child(l)
				continue
			var line := ColorRect.new()
			line.color = Color("#c9a66b")
			line.custom_minimum_size = Vector2(0, 2)
			line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(line)
		head.set_meta("cmp", "pick:tier1")
		box.add_child(head)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var g2 := GridContainer.new()
		g2.columns = grid.columns
		for g in [grid, g2]:
			g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER  # a tablet's window is wider than its cards
		for k in ["h_separation", "v_separation"]:
			g2.add_theme_constant_override(k, grid.get_theme_constant(k))
		for n in small:
			g2.add_child(_card(n))
		box.add_child(g2)
		if grid.get_child_count() == 0:
			grid.visible = false
	var scroll: ScrollContainer = $Window/Content/Scroll  # as tall as its cards, scrolling past 400 (a Supply Drop's 3 left the window mostly empty)
	scroll.custom_minimum_size.y = minf(scroll.custom_minimum_size.y, scroll.get_child(0).get_combined_minimum_size().y)
	super()


## A capstone's button, paid, with nothing taken yet: no ✕, and the dim and Back don't close it.
func _lock() -> void:
	var x := find_child("Close", true, false)
	if x:
		x.visible = not (deck == "press" and DraftCaps.must_pick(Game.state))


func close() -> void:
	if deck == "press" and DraftCaps.must_pick(Game.state):
		return
	super()


## What picking does, and how many are left.
func _say() -> void:
	var msg: Label = $Window/Content/Message
	if deck == "press":
		var p: Dictionary = DraftCaps.box(Game.state).get("press", {})
		if p.get("id") == "Silver":  # the Core's Metal
			msg.text = "Choose a card to turn Silver-Plated."
			return
		var ab := DraftCaps.ability_now(Game.state, p.get("id", ""), "button")
		msg.text = "%s: %s%s" % [ab[0] if ab else "", ab[1] if ab else "", " (%d left)" % int(p.left) if int(p.get("left", 0)) > 1 else ""]
		return
	var c: Dictionary = Game.state.draft.get("cosmic", {})
	var g: Dictionary = Data.t("GALACTIC_BY_ID").get(c.get("id", ""), {})
	msg.text = "%s: %s (%d left)" % [g.get("name", ""), g.get("text", ""), int(c.get("left", 0))]


func _names(h: Variant) -> Array:
	if deck == "cosmic":
		return DraftGalactic.cosmic_cards(Game.state)
	if deck == "press":
		return DraftCaps.press_cards(Game.state)
	return [] if h == null else Hand.suit_cards(h, sym, Game.state) if sym != "" else h.deck


## A card's place in the grid: empty until it scrolls near the view, then
## its card is built in it (_process). A late deck holds 100+ cards of ~20
## nodes each: built all at once they froze the picker for seconds and
## crashed it on testers' phones (review 5, the user 2026-11-28).
func _card(n: String) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(card_w, card_w * 1.4)
	slot.mouse_filter = MOUSE_FILTER_PASS  # a tap takes it (Tap: never a drag; DragScroll scrolls the list)
	slot.set_meta("cmp", "pick:" + n)
	slot.set_meta("card", n)
	slot.gui_input.connect(func(ev): if Tap.tap(ev): _take(n))
	_empty.append(slot)
	return slot


var _empty: Array = []  # the places whose cards aren't built yet
const PER_FRAME := 6  # cards built a frame at most


## Builds the cards of the places in or near the view, a few a frame.
func _process(_d: float) -> void:
	if _empty.is_empty():
		set_process(false)
		return
	var view: Rect2 = $Window/Content/Scroll.get_global_rect().grow(card_w * 1.4)
	var built := 0
	for slot in _empty.duplicate():
		if built >= PER_FRAME:
			break
		if not slot.is_visible_in_tree() or not view.intersects(slot.get_global_rect()):
			continue
		var card := ItemCard.make(slot.get_meta("card"), {"size": true, "icon_px": 50.0})  # leaves the name room over the badges
		card.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		Juice._ignore_mouse(card)  # the place takes the tap
		slot.add_child(card)
		slot.move_child(card, 0)  # under its marks (DeckPick)
		_empty.erase(slot)
		built += 1


func _take(name: String) -> void:
	if deck != "":  # one changed: its place goes; done when there are no more to pick
		var reveal: GalacticReveal = null
		var had: Array = Game.state.items.duplicate()
		var run := DraftCaps.box(Game.state)
		var was = run.get("press", {}).get("id")
		if deck == "cosmic":  # the card as it was, then the change shown on it (the user, 2026-12-17)
			reveal = GalacticReveal.open(App.current, String(Game.state.draft.cosmic.id), name)
		if not Game.draft_do(DraftCaps.press_pick if deck == "press" else DraftGalactic.cosmic_card, [name]):
			if reveal:
				reveal.queue_free()
			return
		if reveal:
			reveal.play(Game.state.items.filter(func(n): return not had.has(n)))
			await reveal.done
			if not is_instance_valid(self):
				return
		for slot in find_children("*", "Control", true, false).filter(func(c): return c.get_meta("card", "") == name):
			slot.queue_free()
		if not run.has(deck):
			close()
		elif deck == "press" and run.press.id != was:  # its next choice, in a window of its own
			deck = ""
			close()
			show_on(App.current, "", "press")
		else:
			_say()
			_lock()
		return
	var h: Dictionary = Game.state.hand
	if (Hand.suit_draw(h, Game.state, sym, name) if sym != "" else Hand.pick_draw(h, Game.state, name)) != "":
		return
	close()
	Game._changed()
