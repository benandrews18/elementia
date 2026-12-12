## What an Unknown Element is (showEmptyElTip(), #emptyElTip): the "?"
## square over its title, what it does, where to use it and how to earn one.
## The layout is ui/windows/station/unknown_tip.tscn.
class_name UnknownTip
extends ParchDialog

const SCENE := "res://ui/windows/station/unknown_tip.tscn"


func _ready() -> void:
	if Draft.on(Game.state):
		$Window/Content/P1.text = "[center]An Unknown Element pays for [b]any suit[/b] you're short of when you play a card or activate a capstone.[/center]"
		$Window/Content/P2.text = "[center]Or spend one to take [b]any card[/b] from your deck.[/center]"
		$Window/Content/P3.text = "[center]Reach a challenge's top breakpoint to earn one.[/center]"
	super()
	var sq := LockInReward.unknown_square(56)  # drawn: its banner overlaps its foot
	var holder: Control = $Window/Content/Square
	holder.add_child(sq)
	holder.resized.connect(func(): sq.position = Vector2((holder.size.x - 56) / 2, 0))
