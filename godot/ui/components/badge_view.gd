## A Draft & Craft badge (MECHANICS.md "F2"): its station's hexagon frame
## with the badge's own picture in the middle, under its border (Rim) (assets/badges, cut by
## tools/art/badge_icons.py). The frame and the picture's place are
## ui/components/badge_view.tscn; any size, square.
class_name BadgeView
extends Control

const SCENE := "res://ui/components/badge_view.tscn"


static func make(id: String, px: float) -> BadgeView:
	var b: BadgeView = Tok.make(SCENE)
	b.size = Vector2(px, px)
	b.custom_minimum_size = b.size
	b.show_badge(id)
	return b


func show_badge(id: String) -> void:
	var row: Dictionary = Data.t("BADGE_BY_ID")[id]
	$Frame.texture = Data.icon("badge_frame:" + Catalog.station(row.station).suit)
	$Icon.texture = Data.icon("badge:" + id)
	$Rim.texture = Data.icon("badge_rim:" + Catalog.station(row.station).suit)  # the border over the picture, the frame's fill under it (the user, 2026-12-14)
	set_meta("cmp", "badge:" + id)
