## More cards than a deck holds (Hand.must_choose): the player picks its DECK_MAX, before the hand is
## dealt. The last deck is picked already, the cards made since are marked. Stays till it's full and
## Start is tapped. The layout is ui/windows/mat/deck_pick.tscn.
class_name DeckPick
extends CardPick

const DECK_SCENE := "res://ui/windows/mat/deck_pick.tscn"
const OUT := 0.4  # a card left out

var _in: Array = []
var _new: Array = []


static func ask(on: Control) -> DeckPick:
	var d: DeckPick = Tok.make(DECK_SCENE)
	d.deck = "twenty"
	d._in = Hand.deck_of(Game.state)
	d._new = Hand.fresh_cards(Game.state)
	d.size = on.size
	on.add_child(d)
	return d


static func most() -> int:
	return int(Data.t("DECK_MAX"))


func _ready() -> void:
	$Window.title = "Choose %d Cards" % most()
	super()
	pressed.connect(func(b): if b == "Start" and _in.size() == most():
		Game.state.deckPick = _in.duplicate()
		super.close())


## Back, or anything but Start: it stays.
func close() -> void:
	pass


func _lock() -> void:
	pass


func _say() -> void:
	$Window/Content/Message.text = "%d / %d" % [_in.size(), most()]
	$Window/Content/Start.modulate.a = 1.0 if _in.size() == most() else 0.4


## The new ones first, then the most points.
func _names(_h: Variant) -> Array:
	var s := Game.state
	return Util.stable_sort(Hand.cards_owned(s), func(a, b):
		if _new.has(a) != _new.has(b):
			return -1 if _new.has(a) else 1
		return int(Mat.card(s, b).points - Mat.card(s, a).points))


func _card(n: String) -> Control:
	var slot := super(n)
	if _new.has(n):
		var l := Tok.label("New", 12, Color.WHITE, 900)
		l.add_theme_stylebox_override("normal", Tok.box(Tok.BAD, 8, 1.5, Color.WHITE, 0, 0))
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.position = Vector2(card_w / 2 - 17, -2)
		l.size = Vector2(34, 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_meta("cmp", "deck:new")
		slot.add_child(l)
	_mark(slot, _in.has(n))
	return slot


func _mark(slot: Control, on: bool) -> void:
	slot.self_modulate.a = 1.0
	slot.modulate.a = 1.0 if on else OUT
	if on and not slot.has_node("Tick"):
		var t := Tok.tick(Color.WHITE, 24, Tok.OK)
		t.name = "Tick"
		t.position = Vector2((card_w - 24) / 2, card_w * 1.4 - 20)
		slot.add_child(t)
	elif not on and slot.has_node("Tick"):
		slot.get_node("Tick").free()


func _take(name: String) -> void:
	if _in.has(name):
		_in.erase(name)
		Sfx.play("unpick")
	elif _in.size() < most():
		_in.append(name)
		Sfx.play("pick")
	else:  # full: one out first
		Juice.pop($Window/Content/Message, 0.0, 1.4)
		return
	for slot in find_children("*", "Control", true, false).filter(func(c): return c.get_meta("card", "") == name):
		_mark(slot, _in.has(name))
	_say()
