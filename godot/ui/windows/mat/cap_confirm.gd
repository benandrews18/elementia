## The capstone button's window (the user, 2026-12-24): small, just over the button, so the
## viewer's row under it shows the capstone. Its button's name, what it does, the elements it
## costs (those you're short of faded) and Activate (faded too: it does nothing then).
## Activate's press is the opener's (MatButtons).
class_name CapConfirm
extends ParchDialog

const SCENE := "res://ui/windows/mat/cap_confirm.tscn"
const LAND_TIME := 0.4
var cap := ""
var over := 0.0  # the button's top on the screen
var short: Array = []  # the suits it costs that you're short of


static func show_for(on: Control, nm: String, y: float) -> CapConfirm:
	var d: CapConfirm = Tok.make(SCENE)
	d.cap = nm
	d.over = y
	d.size = on.size
	on.add_child(d)
	return d


func _ready() -> void:
	var ab := DraftCaps.ability(cap, "button")
	$Window.title = ab[0]
	$Window/Content/Text.text = ab[1]
	EffectText.of($Window/Content/Text)
	short = DraftPay.lacks(Game.state, DraftPay.cap_price(cap))
	$Window/Content/ActRow/Activate.modulate.a = 1.0 if short.is_empty() else 0.4
	$Window/Content/ActRow/Activate.set_meta("cmp", "cap:activate")
	for su in Data.t("ITEM_SUIT_COST_TABLE").get(cap, []):
		var ic := Tok.icon("suitdisc:" + su, 30)
		ic.custom_minimum_size = Vector2(30, 30)
		ic.modulate.a = 0.35 if short.has(su) else 1.0
		$Window/Content/ActRow/Suits.add_child(ic)
	super()


func _layout() -> void:
	super()
	$Window.position.y = maxf(20, over - $Window.size.y - 6)


## Activated: it shrinks and flies onto `to`, the capstone's icon on the mat, hidden till then.
func land_on(to: Control) -> void:
	if not Juice.on() or to == null:
		queue_free()
		return
	Juice._ignore_mouse(self)
	var ref: WeakRef = weakref(to)  # a redraw may free it
	to.modulate.a = 0.0
	to.set_meta("alpha", 0.0)  # through the mat's redraws too (DisplayMatScreen.keep)
	tree_exiting.connect(func():  # however it goes, the icon shows
		var t: Control = ref.get_ref()
		if t:
			t.remove_meta("alpha")
			t.modulate.a = 1.0)
	var win: Control = $Window
	$Window/Close.visible = false
	var dest := App.current.local_rect(to.get_global_rect())
	var k := dest.size.y / win.size.y
	win.pivot_offset = Vector2.ZERO
	var fly := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(win, "position", dest.get_center() - win.size * k / 2, LAND_TIME)
	fly.tween_property(win, "scale", Vector2.ONE * k, LAND_TIME)
	fly.chain().tween_callback(func():
		Juice.buzz()
		Sfx.play("stamp")
		var at: Control = ref.get_ref()
		if at:  # it lands with a bounce
			Juice.pop(at, 0.0, 1.5)
		queue_free())
