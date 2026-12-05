## Draft & Craft's own screen (MECHANICS.md "F2"), in place of the map: the
## starting capstone, its station's first two packs; after them only what's
## behind the Display Mat, which has the challenges and the choices (packs,
## cards, stations), one straight after the other (the user, 2026-12-04).
## The hub's middle button does each step (DraftFlow._draft_home()).
## The titles, the wood and the background are ui/screens/draft.tscn.
class_name DraftScreen
extends Control

const SCENE := "res://ui/screens/draft.tscn"

const PAD := 14.0  # the tiles' gap to the screen's sides

var stale := false  # a redraw skipped under an open panel (App._sync)


static func make() -> DraftScreen:
	return Tok.make(SCENE)


func _ready() -> void:
	Game.state_changed.connect(_redraw)
	resized.connect(_redraw)
	_redraw()


func _redraw() -> void:
	if is_queued_for_deletion() or not Draft.on(Game.state):
		return
	if App.current and App.current.screen_covered():
		stale = true
		return
	stale = false
	for holder in [$Stations/Tiles, $Packs/Wood, $Corners]:
		for c in holder.get_children():
			c.queue_free()
	var phase := Draft.phase(Game.state)
	$Stations.visible = phase == "start"
	$Packs.visible = phase == "packs"
	if phase == "start":
		_capstones()
	elif phase == "packs":
		_packs()
	StationScreen.corner_buttons($Corners, true, phase != "start")


static func _pic(tex: Texture2D, px: float, at: Vector2) -> TextureRect:
	var p := TextureRect.new()
	p.texture = tex
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p.size = Vector2(px, px)
	p.position = at
	p.mouse_filter = MOUSE_FILTER_IGNORE
	return p


var choice := ""  # the starting capstone picked


## The starting capstone (the user, 2026-12-04): 1 of 3, each on its
## station's colour with its power; built later from the mat's Capstones tab.
func _capstones() -> void:
	const TOP := 66.0
	var opts: Array = Game.state.draft.opts
	var cell := Vector2(size.x - 2 * PAD, (size.y - HubBar.H - 34 - TOP) / opts.size())  # 34: the hub's middle button stands over its bar
	for i in opts.size():
		var n: String = opts[i]
		var st: String = Catalog.entry(n).station
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Tok.box(Tok.station_color(st).darkened(0.25), 14, 4, Tok.READY if n == choice else Tok.GOLD, 5, 3))
		p.size = cell - Vector2(0, 12)
		p.position = Vector2(PAD, TOP + i * cell.y)
		p.set_meta("cmp", "start:" + n)
		p.gui_input.connect(func(ev): if Tap.tap(ev):
			choice = n
			_redraw()
			if App.current:
				App.current.sync_hub())
		$Stations/Tiles.add_child(p)
		var px := minf(p.size.y - 20, p.size.x * 0.32)
		p.add_child(_pic(Data.icon(Data.t("ITEM_EMOJI")[n]), px, Vector2(12, (p.size.y - px) / 2)))
		var x := px + 24
		var name_l := Tok.label(n, 20, Color.WHITE, 900)
		name_l.position = Vector2(x, 8)
		name_l.size = Vector2(p.size.x - x - 10, 26)
		p.add_child(name_l)
		var from := Tok.label(st, 13, Color(1, 1, 1, 0.75), 800)
		from.position = Vector2(x, 34)
		from.size = Vector2(p.size.x - x - 10, 18)
		p.add_child(from)
		var sig := Tok.label(Data.t("CAPSTONE_SIGNATURES")[n], 14, Tok.GLOW, 800)
		sig.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sig.position = Vector2(x, 56)
		sig.size = Vector2(p.size.x - x - 10, p.size.y - 62)
		sig.clip_text = true
		p.add_child(sig)


## The picked capstone's station's two packs (the hub's Go).
func begin() -> void:
	if choice != "":
		Juice.buzz()
		Game.draft_do(Draft.begin, [choice])


## The first two packs, on the mat as every later choice of packs is.
func _packs() -> void:
	var left: Array = Game.state.draft.opts
	var sz := Vector2(130, 182)
	var page: Panel = $Packs/Wood
	for i in left.size():
		var p := MatChoice.choice_tile(left[i], sz, 1)
		p.size = sz
		p.position = Vector2((page.size.x - left.size() * sz.x - (left.size() - 1) * 24) / 2 + i * (sz.x + 24), 18)
		Juice._ignore_mouse(p)
		p.mouse_filter = MOUSE_FILTER_STOP
		p.set_meta("cmp", "draft:pack")
		p.gui_input.connect(func(ev): if Tap.tap(ev) and App.current: App.current.draft_flow.draft_pack(i))
		page.add_child(p)


const BUY := 26.0  # Add's height, on the mat
const OVER := 14.0  # how far that stands over the card's top edge
