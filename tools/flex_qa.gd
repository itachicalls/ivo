extends Node2D
## Run with --fixed-fps 30 --disable-vsync res://tools/flex_qa.tscn -- --tour
## Exercise the real scripts and materials without touching the player's save.

func _ready() -> void:
	if not "--tour" in OS.get_cmdline_user_args():
		push_error("Use -- --tour for isolated test state.")
		get_tree().quit(1)
		return
	DisplayServer.window_set_size(Vector2i(1280, 720))
	RenderingServer.set_default_clear_color(Color("322641"))
	Game.flags.pendulum = true
	var vine := SwingVine.new()
	vine.position = Vector2(370, 32)
	vine.length = 534
	add_child(vine)
	var chime := ChimeFruit.new()
	chime.stem = 420
	chime.position = Vector2(899, 32)
	add_child(chime)
	var seal := WaxSeal.new()
	seal.position = Vector2(1200, 242)
	add_child(seal)
	var ring := PerchRing.new()
	ring.position = Vector2(1495, 32)
	ring.length = 355
	ring.reach = 0.48
	add_child(ring)
	var cage := HangingCage.new()
	cage.position = Vector2(1760, 32)
	cage.drop = 264
	cage.surface = 680
	add_child(cage)
	vine.phase = -0.45
	ring.phase = PI - 0.58
	var samples := [0, 7, 18, 30, 65, 117]
	var sheet := Image.create(960, 330 * samples.size(), false, Image.FORMAT_RGB8)
	var max_error := 0.0
	var peak := 0.0
	var frozen := Vector2.ZERO
	for frame in 121:
		if frame == 2:
			chime.receive_hit(Vector2.ZERO)
			seal.receive_hit(Vector2.ZERO)
		if frame == 24:
			cage.receive_beam(0.5)
			frozen = cage.foot()
		await RenderingServer.frame_post_draw
		var end := vine.stem.to_global(Vector2(0, vine.length * 0.5))
		max_error = maxf(max_error, end.distance_to(vine.grip_point()))
		max_error = maxf(max_error, vine.fruit.global_position.distance_to(vine.grip_point()))
		max_error = maxf(max_error, ring.fruit.global_position.distance_to(ring.chain.to_global(Vector2(0, ring.length))))
		max_error = maxf(max_error, ring.chain.to_global(Vector2(0, ring.length + 56)).distance_to(ring.grip_point()))
		max_error = maxf(max_error, chime.pivot.to_global(Vector2(0, chime.stem + 22)).distance_to(chime.hit_center()))
		max_error = maxf(max_error, cage.body.global_position.distance_to(cage.foot() + Vector2(0, -4)))
		if frame >= 24:
			max_error = maxf(max_error, cage.foot().distance_to(frozen))
		peak = maxf(peak, absf(chime.flex.bow) * chime.stem)
		if frame in samples:
			print("FLEX frame=%d chime_angle=%.3f bow_px=%.2f tilt=%.3f cage_held=%s" % [
				frame, chime.angle, chime.flex.bow * chime.stem, chime.flex.tilt, cage.is_held()])
			var image := get_viewport().get_texture().get_image()
			image.resize(960, 540, Image.INTERPOLATE_BILINEAR)
			image.convert(Image.FORMAT_RGB8)
			if get_viewport().use_hdr_2d:
				image.linear_to_srgb()
			sheet.blit_rect(image, Rect2i(0, 0, 960, 330), Vector2i(0, samples.find(frame) * 330))
	var path := ProjectSettings.globalize_path("res://tour_shots/flex_motion.png")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var ok := sheet.save_png(path) == OK and max_error < 0.01 and peak > 5.0 and peak < 55.0 and absf(chime.flex.bow) < 0.01
	print("FLEX_%s max_anchor_error=%.5f peak_chime_bow=%.2fpx" % ["OK" if ok else "FAIL", max_error, peak])
	# The fixed clock finishes before the real-time sound effects.
	process_mode = Node.PROCESS_MODE_DISABLED
	AudioBed.set_process(false)
	for voice in AudioBed.get_children():
		if voice is AudioStreamPlayer or voice is AudioStreamPlayer2D:
			voice.stop()
	var until := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
	get_tree().quit(0 if ok else 1)
