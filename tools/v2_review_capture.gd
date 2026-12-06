extends SceneTree
## Review captures of the version 2 components (round 1): the reward lane at
## each level while dragging and in its second beat, the new icons at three
## sizes, a long target in the challenge HUD, and the map's first and last
## stops. Needs a window, so run it without --headless:
##   godot --path . --script res://tools/v2_review_capture.gd
## The PNGs go to docs/design/v2/ (a documentation folder, never imported).

## Options after a lone "--": --out <absolute folder> and --prefix <file name start>
## send the PNGs elsewhere, for a spot check that must not overwrite these.
const OUT_DIR: String = "res://docs/design/v2"
const PREFIX: String = "review1_"
var _vp: SubViewport = null
var _out_dir: String = ""
var _prefix: String = PREFIX


func _initialize() -> void:
	_out_dir = ProjectSettings.globalize_path(OUT_DIR)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i: int in range(0, args.size() - 1):
		if args[i] == "--out":
			_out_dir = args[i + 1]
		elif args[i] == "--prefix":
			_prefix = args[i + 1]
	_vp = SubViewport.new()
	_vp.size = Vector2i(1080, 1400)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_2d = Viewport.MSAA_DISABLED
	root.add_child(_vp)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _stage(skin: SkinData, height: int) -> void:
	for child: Node in _vp.get_children():
		child.queue_free()
	await _frames(2)
	_vp.size = Vector2i(1080, height)
	var bg: ColorRect = ColorRect.new()
	bg.color = skin.color(&"bg")
	bg.size = Vector2(_vp.size)
	_vp.add_child(bg)
	var backdrop: SkinBackdrop = UiKit.make_backdrop(skin)
	backdrop.size = Vector2(_vp.size)
	_vp.add_child(backdrop)


func _save(name: String) -> void:
	await _frames(4)
	_vp.get_texture().get_image().save_png("%s/%s%s.png" % [_out_dir, _prefix, name])


func _run() -> void:
	await _frames(3)
	for skin_id: StringName in SkinCatalog.IDS:
		var skin: SkinData = SkinCatalog.get_skin(skin_id)
		await _lanes(skin)
		await _icons(skin)
		await _hud_long(skin)
		await _map_ends(skin)
	quit(0)


func _reward(level: int, step: int, mix: int, star: bool, free: bool, bonus: int) -> ChainReward:
	var r: ChainReward = ChainReward.new()
	r.level = level
	r.step = step
	r.mix = mix
	r.star = star
	r.free_booster = free
	r.bonus = BigNum.from_int(bonus)
	return r


func _lanes(skin: SkinData) -> void:
	await _stage(skin, 2400)
	var margin: float = skin.num(&"board_margin")
	var lanes: Array[SkinReward] = []
	var lanes_pitch: float = UiKit.make_hud(skin).preferred_height()
	for k: int in 5:
		var top: float = 20.0 + float(k) * (lanes_pitch + 40.0)
		var hud: SkinHud = UiKit.make_hud(skin)
		hud.position = Vector2(margin, top)
		hud.size = Vector2(1080.0 - margin * 2.0, hud.preferred_height())
		_vp.add_child(hud)
		hud.set_scores(BigNum.from_int(12345), BigNum.from_int(99999))
		var lane: SkinReward = UiKit.make_reward(skin)
		lane.size = Vector2(_vp.size)
		_vp.add_child(lane)
		lane.set_areas(Rect2(margin, top + hud.size.y, 1080.0 - margin * 2.0, 80.0), Rect2(hud.position, hud.size))
		var level: int = k + 1
		var r: ChainReward = _reward(level, 4 * level if level < 5 else 10, 0 if level < 3 else level + 1, level == 5, level == 5, 5 * level * level * 11 if level < 5 else 220496237)
		lane.show_progress(r)
		lanes.append(lane)
	await _frames(40)
	await _save("%s_lanes_drag" % skin.id)
	# Play, level 5 step 10 with beats.
	for lane: SkinReward in lanes:
		lane.show_progress(null)
	await _frames(40)
	var lane5: SkinReward = lanes[4]
	var r5: ChainReward = _reward(5, 10, 5, true, true, 220496237)
	var total: float = lane5.play(r5)
	lane5.seek_play(total - 0.6)
	await _save("%s_lane_beat2" % skin.id)
	print("%s play length %.2f s" % [skin.id, total])


func _icons(skin: SkinData) -> void:
	await _stage(skin, 360)
	var names: Array[StringName] = [&"lock", &"tick", &"map", &"trophy", &"retry", &"home", &"next", &"star"]
	for i: int in names.size():
		for s: int in 3:
			var icon: SkinIcon = UiKit.make_icon(skin)
			icon.set_icon(names[i])
			var side: float = [36.0, 56.0, 96.0][s]
			icon.size = Vector2(side, side)
			icon.position = Vector2(40.0 + float(i) * 125.0, 20.0 + [0.0, 70.0, 150.0][s])
			_vp.add_child(icon)
	await _save("%s_icons" % skin.id)


func _hud_long(skin: SkinData) -> void:
	await _stage(skin, 600)
	var margin: float = skin.num(&"board_margin")
	var hud: SkinChallengeHud = UiKit.make_challenge_hud(skin)
	hud.position = Vector2(margin, 20)
	hud.size = Vector2(1080.0 - margin * 2.0, hud.preferred_height())
	_vp.add_child(hud)
	hud.set_challenge(30, 30, 10, BigNum.from_int(9223372036854775807))
	hud.set_progress(BigNum.from_int(1234567890123), 3)
	await _save("%s_hud_long" % skin.id)


func _map_ends(skin: SkinData) -> void:
	for pass_i: int in 2:
		await _stage(skin, 1800)
		var map: SkinMapView = UiKit.make_map_view(skin)
		var moves: PackedInt32Array = PackedInt32Array()
		for i: int in 30:
			moves.append([3, 5, 10][i % 3])
		map.setup(skin, moves)
		var states: PackedInt32Array = PackedInt32Array()
		for i: int in 30:
			if pass_i == 0:
				states.append(1 if i == 0 else 3)
			else:
				states.append(0 if i < 29 else 1)
		map.set_states(states)
		map.size = Vector2(1080, map.preferred_height(1080.0))
		var focus: Vector2 = map.stop_center(1 if pass_i == 0 else 30)
		map.position = Vector2(0, (1500.0 if pass_i == 0 else 300.0) - focus.y)
		_vp.add_child(map)
		await _save("%s_map_%s" % [skin.id, "first" if pass_i == 0 else "last"])
