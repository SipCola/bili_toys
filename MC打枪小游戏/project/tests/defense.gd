extends SceneTree
## Run with --headless --path ./project --script res://tests/defense.gd.
## Drive the same input handlers and per-frame simulation as a local match.

const Game = preload("res://main.gd")
const STEP := 1.0 / 60.0
var game: Game
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func _verify(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	game._input(event)


func _click(slot: int, button := MOUSE_BUTTON_LEFT) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = game.camera.unproject_position(game.slot_pos(slot))
	mouse.button_index = button
	mouse.pressed = true
	game._input(mouse)


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.muted = true
	game.best = 9999999 # Never change the player's high score.
	_key(KEY_ENTER)
	_verify(game.mode == Game.Mode.BUILD, "start match")
	for i in 15:
		var point := game.camera.unproject_position(game.slot_pos(i))
		_verify(game._slot_under(point) == i, "plot %d" % i)
	_key(KEY_2)
	_click(12)
	_click(12)
	_verify(game.sun == 250 and game.plants.size() == 1, "buy exactly one flower")
	_click(12, MOUSE_BUTTON_RIGHT)
	_verify(game.sun == 275 and game.plants.is_empty(), "half refund")
	# Exercise the actual planting path, independently of the menu's display poses.
	for kind in 3:
		game.selected = kind
		var slot := 1 + 3 * kind
		_click(slot)
		var skin := game.plants[slot].skin
		var spawn := Vector3(skin.position.x, skin.position.y, Game.Farm.SPAWN)
		_verify(skin.basis.z.dot(skin.position.direction_to(spawn)) > 0.999, "plant %d faces horde" % kind)
	_key(KEY_ENTER)
	game._spawn()
	game._update_plants(0.2)
	_verify(game.shards.size() == 1, "crystal fires in its lane")
	if not game.shards.is_empty():
		var shot := game.shards[0]
		var flower := game.plants[1].skin
		var origin := shot.mesh.position
		_verify(shot.target.lane == 1 and (origin - flower.position).dot(flower.basis.z) > 0,
			"shard starts in front of crystal face")
		game._update_shards(STEP)
		_verify((shot.mesh.position - origin).dot(flower.basis.z) > 0, "shard flies forward")
	game._reset()
	_key(KEY_3)
	_click(0)
	_key(KEY_2)
	_click(13)
	_key(KEY_SPACE)
	game._process(STEP)
	_key(KEY_ESCAPE)
	var z := game.enemies[0].skin.position.z
	game._process(STEP)
	_verify(game.enemies[0].skin.position.z == z, "pause")
	_key(KEY_ESCAPE)
	_key(KEY_TAB)
	game._process(STEP)
	_verify(is_equal_approx(game.enemies[0].skin.position.z - z, Game.SPEED[0] * STEP * 0.3), "planning speed")
	_key(KEY_TAB)
	_key(KEY_SPACE)
	game._process(STEP)
	_verify(game.player.y > 0, "jump")
	game._shoot()
	_key(KEY_R)
	_verify(game.reload_time > 0, "reload started")
	for i in 365:
		game._process(STEP)
	_verify(game.ammo == Game.MAG and game.sun >= 175, "reload and sunlight production")
	for i in 3600:
		if game.mode == Game.Mode.END:
			break
		game._process(STEP)
	_verify(game.hp == 0 and not game.won and game.mode == Game.Mode.END, "undefended lanes lose")
	_key(KEY_ENTER)
	_verify(game.hp == 10 and game.sun == 300 and game.enemies.is_empty() and game.plants.is_empty(), "restart")
	for wave in 3:
		_verify(game.wave == wave and game.mode == Game.Mode.BUILD, "build phase %d" % wave)
		_key(KEY_1)
		for i in [12,13,14,9,10,11]:
			if not game.plants.has(i) and game.sun >= Game.COST[0]:
				_click(i)
		_key(KEY_ENTER)
		for frame in 5400:
			if not game.live:
				break
			game.firing = not game.enemies.is_empty()
			if game.firing:
				var e := game.enemies[0]
				var aim := e.skin.position + Vector3.UP * e.size * 1.35 - game.camera.position
				game.yaw = atan2(-aim.x, -aim.z)
				game.pitch = atan2(aim.y, Vector2(aim.x, aim.z).length())
			game._process(STEP)
			if frame % 120 == 0:
				await process_frame
		print("Wave %d, defeated %d, health %d, score %d" % [wave+1,game.kills,game.hp,game.score])
	_verify(game.mode == Game.Mode.END and game.won and game.kills == 66 and game.heads > 0, "victory")
	game.queue_free()
	await process_frame
	print("Defense checks: %d failures" % errors)
	quit(1 if errors else 0)
