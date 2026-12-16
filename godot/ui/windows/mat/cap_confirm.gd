## The capstone button's window (the user, 2026-12-15): the capstone's picture
## big, its button's name (the banner) and what it does, then Activate, and the
## elements it costs under it, those you're short of faded (Activate faded too:
## it does nothing then). Already active: the picture and the text only.
## Activate's press is the opener's (MatButtons).
class_name CapConfirm
extends ParchDialog

const SCENE := "res://ui/windows/mat/cap_confirm.tscn"
var cap := ""
var short: Array = []  # the suits it costs that you're short of


static func show_for(on: Control, nm: String) -> CapConfirm:
	var d: CapConfirm = Tok.make(SCENE)
	d.cap = nm
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	var ab := DraftCaps.ability(cap, "button")
	$Window.title = ab[0]
	$Window/Content/Pic.texture = Data.icon(Data.t("ITEM_EMOJI")[cap])
	$Window/Content/Text.text = ab[1]
	EffectText.of($Window/Content/Text)
	var on := Mat.caps_on(Game.state).has(cap)
	short = DraftPay.lacks(Game.state, DraftPay.cap_price(cap))
	$Window/Content/ActRow.visible = not on
	$Window/Content/Suits.visible = not on
	$Window/Content/ActRow/Activate.modulate.a = 1.0 if short.is_empty() else 0.4
	$Window/Content/ActRow/Activate.set_meta("cmp", "cap:activate")
	for su in [] if on else Data.t("ITEM_SUIT_COST_TABLE").get(cap, []):
		var ic := Tok.icon("suitdisc:" + su, 34)
		ic.custom_minimum_size = Vector2(34, 34)
		ic.modulate.a = 0.35 if short.has(su) else 1.0
		$Window/Content/Suits.add_child(ic)
	super()
