extends Node

## What changes when the orchard is held in a hand instead of set on a desk.
## Desktop play is left alone. A phone keeps its screen lit, stays at a frame
## a thumb can trust, and keeps the lantern out of the notch and the home bar.

var on := false
var left := 0.0
var top := 0.0
var right := 0.0
var bottom := 0.0
var live_puffs := 0

func _ready() -> void:
	_sense()
	if on:
		DisplayServer.screen_set_keep_on(true)
		Engine.max_fps = 60
	get_tree().root.size_changed.connect(_on_resize)
	measure()

func _on_resize() -> void:
	_sense()
	measure()

## A phone in the browser does not always carry the mobile feature tag. A small touch glass does.
func _sense() -> void:
	var native := OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	var web_hand := false
	if OS.has_feature("web"):
		var short := _js("Math.min(window.innerWidth||0, window.innerHeight||0)")
		var touch := _js("(navigator.maxTouchPoints||0)>0?1:0")
		web_hand = touch > 0.5 and short > 0.0 and short < 1100.0
	if native or web_hand:
		on = true
		DisplayServer.screen_set_keep_on(true)
		Engine.max_fps = 60

func _js(code: String) -> float:
	if not OS.has_feature("web"):
		return 0.0
	var v: Variant = JavaScriptBridge.eval(code, true)
	if v == null or not (v is float or v is int):
		return 0.0
	return float(v)

func portrait() -> bool:
	var view := get_viewport().get_visible_rect().size
	return view.y > view.x * 1.05

## How many logical pixels sit in one point of the glass. The canvas is far larger than the screen, and a 3x phone packs several pixels into a point.
func glass_scale() -> float:
	var view := get_viewport().get_visible_rect().size
	var win := DisplayServer.window_get_size()
	var scale := 1.0
	if win.x > 2 and win.y > 2:
		scale = maxf(view.x / float(win.x), view.y / float(win.y))
	# A browser already reports its size in points. A native phone reports device pixels, so the density brings those back to points.
	if not OS.has_feature("web"):
		var density := DisplayServer.screen_get_scale()
		if density > 1.01:
			scale *= density
	if OS.has_feature("web"):
		var iw := _js("window.innerWidth||0")
		var ih := _js("window.innerHeight||0")
		if iw > 2.0 and ih > 2.0:
			scale = maxf(scale, maxf(view.x / iw, view.y / ih))
	return maxf(1.0, scale)

func dip(screen_px: float) -> float:
	return screen_px * glass_scale()

func dip_v(screen_px: Vector2) -> Vector2:
	var s := glass_scale()
	return screen_px * s

func measure() -> void:
	left = 0.0
	top = 0.0
	right = 0.0
	bottom = 0.0
	if not on:
		return
	var win := DisplayServer.window_get_size()
	if win.x < 2 or win.y < 2:
		_thumb_air()
		return
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.screen_get_size()
	# A small window on a desk must not treat the rest of the monitor as a notch.
	var same := absi(screen.x - win.x) < 96 and absi(screen.y - win.y) < 96
	if same and safe.size.x > 2 and safe.size.y > 2:
		var view := get_viewport().get_visible_rect().size
		var sx := view.x / float(win.x)
		var sy := view.y / float(win.y)
		left = maxf(0.0, float(safe.position.x)) * sx
		top = maxf(0.0, float(safe.position.y)) * sy
		right = maxf(0.0, float(screen.x - safe.end.x)) * sx
		bottom = maxf(0.0, float(screen.y - safe.end.y)) * sy
	_thumb_air()

func _thumb_air() -> void:
	left = maxf(left, dip(22.0))
	right = maxf(right, dip(22.0))
	bottom = maxf(bottom, dip(28.0))
	top = maxf(top, dip(12.0))

## The same rectangle, in the world, so a line spoken beside a cage can be kept on the glass.
func world_view() -> Rect2:
	var box := content()
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var a := inv * box.position
	var b := inv * box.end
	return Rect2(a, b - a).abs()

## Pull a world-space line back inside the glass and let it wrap to the width that remains.
func hold_on_screen(node: Node2D, label: Label, cap: float, tall: float) -> void:
	var world := world_view()
	if world.size.x < 8.0 or world.size.y < 8.0:
		return
	var margin := 40.0
	var wide := clampf(world.size.x - margin * 2.0, 220.0, cap)
	label.size = Vector2(wide, tall)
	label.position = Vector2(-wide * 0.5, -tall + 36.0)
	var half := wide * 0.5
	var x := clampf(node.global_position.x, world.position.x + half, world.end.x - half)
	var top := world.position.y + tall * 0.35
	var bot := world.end.y - 32.0
	var y := clampf(node.global_position.y, top, maxf(top, bot))
	node.global_position = Vector2(x, y)

## The rectangle the words and the thumbs are allowed to use.
func content() -> Rect2:
	var view := get_viewport().get_visible_rect().size
	var wide := maxf(120.0, view.x - left - right)
	var tall := maxf(120.0, view.y - top - bottom)
	return Rect2(left, top, wide, tall)

func note_puff(node: Node) -> void:
	live_puffs += 1
	node.tree_exited.connect(_puff_gone)

func _puff_gone() -> void:
	live_puffs = maxi(0, live_puffs - 1)
