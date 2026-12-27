extends Node3D

const Farm = preload("res://farm.gd")
const Zombie = preload("res://bot_skin.gd")
const Bloom = preload("res://plant_skin.gd")
const Gun = preload("res://weapon.gd")
const Sounds = preload("res://sfx.gd")
const Overlay = preload("res://hud.gd")

enum Mode { TITLE, HELP, BUILD, FPS, PAUSE, END }
const COST := [100, 50, 75]
const PLANT_HP := [105, 80, 420]
const ZOMBIE_HP := [110, 82, 310]
const SPEED := [1.48, 2.62, 1.1]
const WAVES := [12, 21, 33]
const RELOAD := 0.89
const MAG := 24
const LIFE := 10
const GOLD := Color("ffdc54")
const ICE := Color("67faff")

class Enemy:
	var skin: Zombie
	var lane: int
	var kind: int
	var health: int
	var maximum: int
	var speed: float
	var attack := 0.0
	var hurt := 0.0
	var size := 1.0
	var boss := false

class Plant:
	var skin: Bloom
	var kind: int
	var slot: int
	var health: int
	var cooldown := 0.2
	var hurt := 0.0
	var action := 0.0

class Shard:
	var mesh: MeshInstance3D
	var target: Enemy

var farm := Farm.new()
var camera := Camera3D.new()
var gun := Gun.new()
var sounds := Sounds.new()
var ui := Overlay.new()
var display_set := Node3D.new()
var mode := Mode.TITLE
var previous := Mode.BUILD
var live := false
var won := false
var muted := false
var wave := 0
var spawned := 0
var spawn_time := 0.0
var passive_time := 0.0
var hp := LIFE
var sun := 300
var kills := 0
var heads := 0
var score := 0
var best := 0
var selected := 0
var hovered := -1
var plants: Dictionary[int, Plant] = {}
var enemies: Array[Enemy] = []
var shards: Array[Shard] = []
var effects: Array[Dictionary] = []
var blocks: Dictionary[Color, BoxMesh] = {}
var notices: Array[Dictionary] = []
var message := ""
var message_time := 0.0
var hit := 0.0
var critical := false
var hurt := 0.0
var ammo := MAG
var reload_time := 0.0
var shot_time := 0.0
var player := Vector3(0, 0, 11.65)
var lift := 0.0
var yaw := 0.0
var pitch := -0.046
var kick := 0.0
var firing := false
var aiming := false
var time := 0.0
var mobile := DisplayServer.is_touchscreen_available()
var host
var equipped := 0
var multiplier := 1
var shovel := false
var stick := Vector2.ZERO
var fingers := {}
var last_touch := {}
var sensitivity_scale := 1.0
var assist := true
const PAD := Vector2(174, 524)
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	var save := ConfigFile.new()
	if save.load("user://farm.cfg") == OK:
		best = save.get_value("score", "best", 0)
		muted = save.get_value("sound", "muted", false)
	if OS.has_feature("web"):
		host = JavaScriptBridge.get_interface("farmToy")
		if host:
			mobile = host.touch
			best = int(host.best)
			muted = host.muted
	add_child(farm)
	add_child(camera)
	camera.near = 0.03
	camera.add_child(gun)
	add_child(sounds)
	add_child(display_set)
	_make_title()
	ui.game = self
	add_child(ui)
	if OS.has_feature("web") and host:
		get_viewport().size_changed.connect(_resize_hud)
		_resize_hud()
	_switch(Mode.TITLE)


func _resize_hud() -> void:
	var screen := get_viewport().get_visible_rect().size
	var ratio := screen / Vector2(maxf(1,host.cssWidth), maxf(1,host.cssHeight))
	var origin := Vector2(host.safeLeft,host.safeTop) * ratio
	var end := screen - Vector2(host.safeRight,host.safeBottom) * ratio
	if end.x <= origin.x or end.y <= origin.y:
		return
	ui.strip = Rect2(Vector2(host.stripLeft,host.stripTop)*ratio,Vector2(host.stripWidth,host.stripHeight)*ratio)
	ui.strip_gap = host.stripGap * ratio.x
	var bounds := Rect2(origin,end-origin)
	if bounds != ui.safe_bounds:
		ui.layout(bounds)
		if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
			_frame_field()


func _frame_field() -> void:
	var screen := get_viewport().get_visible_rect().size
	var units := 21.0 / (720.0 * ui.scale.y)
	camera.size = screen.y * units
	camera.position = Vector3(0,22,19)
	camera.look_at(Vector3(0,0,-0.8))
	var shift := (ui.safe_bounds.get_center() - screen * 0.5) * units
	camera.position += (camera.basis.y * shift.y - camera.basis.x * shift.x)


func _save() -> void:
	if host:
		host.saveGame(best, muted)
		return
	var save := ConfigFile.new()
	save.set_value("score", "best", best)
	save.set_value("sound", "muted", muted)
	save.save("user://farm.cfg")


func _sound(cue: String) -> void:
	if not muted:
		sounds.play(cue)


func _make_title() -> void:
	for i in 3:
		var zombie := Zombie.new()
		display_set.add_child(zombie)
		zombie.setup(i)
		zombie.position = [Vector3(-0.72, 0.08, 5.12), Vector3(-1.73, 0, 3.0), Vector3(2.18, 0, 3.05)][i]
		zombie.rotation.y = [2.72, 3.0, 2.3][i]
		zombie.scale = Vector3.ONE * [1.34, 1.05, 1.41][i]
	for i in 2:
		var flower := Bloom.new()
		display_set.add_child(flower)
		flower.setup(i)
		flower.position = [Vector3(-1.68, 0.08, 6.36), Vector3(-0.32, 0.02, 6.29)][i]
		flower.rotation.y = [0.36, -0.72][i]
		flower.scale = Vector3.ONE * [0.96, 1.0][i]


func _switch(next: Mode) -> void:
	mode = next
	fingers.clear()
	last_touch.clear()
	stick = Vector2.ZERO
	shovel = false
	if host:
		if mode == Mode.END:
			host.won = won
			host.kills = kills
			host.heads = heads
			host.hp = hp
		host.scene(Mode.keys()[mode], score, multiplier)
	firing = false
	aiming = false
	hovered = -1
	var view := previous if mode == Mode.PAUSE else mode
	var tactical := view in [Mode.BUILD, Mode.END]
	display_set.visible = view in [Mode.TITLE, Mode.HELP]
	gun.visible = view == Mode.FPS
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mode == Mode.FPS and not mobile else Input.MOUSE_MODE_VISIBLE
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	camera.set_cull_mask_value(2, not tactical)
	farm.environment.fog_depth_begin = 44 if tactical else 17
	farm.environment.fog_depth_end = 76 if tactical else 62
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if tactical else Camera3D.PROJECTION_PERSPECTIVE
	if tactical:
		_frame_field()
	elif display_set.visible:
		camera.position = Vector3(-2, 1.48, 8.6)
		camera.rotation = Vector3(-0.058, 0, 0)
		camera.fov = 56
	else:
		camera.fov = 70
		_pose()
	ui.buttons.clear()
	ui.queue_redraw()


func _reset() -> void:
	for e in enemies:
		e.skin.queue_free()
	for p in plants.values():
		p.skin.queue_free()
	for s in shards:
		s.mesh.queue_free()
	for fx in effects:
		fx.node.queue_free()
	enemies.clear()
	plants.clear()
	shards.clear()
	effects.clear()
	notices.clear()
	wave = 0
	spawned = 0
	hp = LIFE
	sun = 500 if host and host.shared else 300
	multiplier = 3 if host and host.triple else 1
	kills = 0
	heads = 0
	score = 0
	selected = 0
	live = false
	won = false
	hit = 0.0
	hurt = 0.0
	message_time = 0.0
	_ready_wave()


func _ready_wave() -> void:
	for s in shards:
		s.mesh.queue_free()
	shards.clear()
	live = false
	spawned = 0
	spawn_time = 0.0
	passive_time = 0.0
	ammo = MAG
	reload_time = 0.0
	shot_time = 0.0
	player = Vector3(0, 0, 11.65)
	lift = 0.0
	yaw = 0.0
	pitch = -0.046
	kick = 0.0
	for p in plants.values():
		p.health = PLANT_HP[p.kind]
	gun.tick(0.6, 0, false, -1)
	_switch(Mode.BUILD)


func _go() -> void:
	if not live:
		live = true
		_sound("wave")
		_note(["守住蓝色防线！", "疾行僵尸来袭！", "最后一波 · 当心巨型矿工！"][wave], 1.75)
	_switch(Mode.FPS)


func _finish(success: bool) -> void:
	won = success
	live = false
	if won:
		score += hp * 100 * multiplier
	if score > best:
		best = score
	if host or best == score:
		_save()
	_sound("win" if won else "lose")
	_switch(Mode.END)


func _pause() -> void:
	previous = mode
	_switch(Mode.PAUSE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and mode in [Mode.BUILD, Mode.FPS]:
		_pause()


func _touch(event: InputEventScreenTouch) -> void:
	var id := event.index
	if not event.pressed:
		var action: String = fingers.get(id, "")
		fingers.erase(id)
		last_touch.erase(id)
		if action == "move":
			stick = Vector2.ZERO
		if action == "fire":
			firing = fingers.values().has("fire")
		return
	var pos := event.position
	last_touch[id] = pos
	var key := ui.button_at(pos)
	if key == "fire":
		fingers[id] = "fire"
		firing = true
		_shoot()
	elif key:
		_press(key)
	elif mode == Mode.BUILD:
		var slot := _slot_under(pos)
		if slot >= 0:
			if shovel:
				_remove(slot)
			else:
				_plant(slot)
	elif mode == Mode.FPS:
		var movement := ui.local_point(pos) + Vector2(ui.extra,0) - PAD
		if movement.length() <= 155 and not fingers.values().has("move"):
			fingers[id] = "move"
			stick = (movement / 93.0).limit_length()
		else:
			fingers[id] = "look"


func _input(event: InputEvent) -> void:
	if host and host.blocked:
		if mode == Mode.PAUSE and host.canResume and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			_switch(previous)
		return
	if event is InputEventScreenTouch:
		_touch(event)
		return
	if event is InputEventScreenDrag:
		match fingers.get(event.index, ""):
			"move":
				stick = ((ui.local_point(event.position) + Vector2(ui.extra,0) - PAD) / 93.0).limit_length()
			"look", "fire":
				var factor := sensitivity_scale * (0.002 if aiming else 0.0036)
				var motion: Vector2 = event.position - last_touch[event.index]
				last_touch[event.index] = event.position
				yaw -= motion.x * factor
				pitch = clampf(pitch - motion.y * factor, -1.43, 1.43)
				_pose()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventMouseMotion and mode == Mode.FPS and not mobile:
		var sensitivity := 0.00155 if aiming else 0.0024
		yaw -= event.screen_relative.x * sensitivity
		pitch = clampf(pitch - event.screen_relative.y * sensitivity, -1.43, 1.43)
		_pose()
	elif event is InputEventMouseButton:
		if mode == Mode.FPS:
			if event.button_index == MOUSE_BUTTON_LEFT:
				firing = event.pressed
				if firing:
					_shoot()
			if event.button_index == MOUSE_BUTTON_RIGHT:
				aiming = event.pressed
		elif event.pressed:
			var button: String = ui.button_at(event.position)
			if button and event.button_index == MOUSE_BUTTON_LEFT:
				_press(button)
			elif mode == Mode.BUILD and not button:
				var slot := _slot_under(event.position)
				if slot >= 0:
					if event.button_index == MOUSE_BUTTON_LEFT:
						_plant(slot)
					elif event.button_index == MOUSE_BUTTON_RIGHT:
						_remove(slot)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_ESCAPE:
			match mode:
				Mode.PAUSE: _switch(previous)
				Mode.FPS, Mode.BUILD: _pause()
				Mode.HELP, Mode.END: _press("home")
		elif key == KEY_M:
			_press("sound")
		elif mode == Mode.FPS:
			if key == KEY_TAB:
				_switch(Mode.BUILD)
			elif key == KEY_R:
				_reload()
			elif key == KEY_SPACE and player.y <= 0.001:
				lift = 7.3
				_sound("jump")
		elif mode == Mode.BUILD:
			if key in [KEY_ENTER, KEY_SPACE] or (key == KEY_TAB and live):
				_go()
			elif key in [KEY_1, KEY_2, KEY_3]:
				selected = key - KEY_1
				_sound("click")
		elif key in [KEY_ENTER, KEY_SPACE]:
			match mode:
				Mode.PAUSE: _switch(previous)
				Mode.TITLE, Mode.END: _press("start")
				Mode.HELP: _switch(Mode.TITLE)


func _press(button: String) -> void:
	if button == "sound":
		muted = not muted
		_save()
	_sound("click")
	match button:
		"start": _reset()
		"help": _switch(Mode.HELP)
		"home":
			if mode != Mode.HELP:
				_reset()
			_switch(Mode.TITLE)
		"resume": _switch(previous)
		"pause": _pause()
		"go": _go()
		"0", "1", "2":
			selected = int(button)
			shovel = false
		"shovel": shovel = not shovel
		"build": _switch(Mode.BUILD)
		"aim": aiming = not aiming
		"reload": _reload()
		"jump":
			if player.y <= 0.001:
				lift = 7.3
				_sound("jump")


func slot_pos(slot: int) -> Vector3:
	return Vector3(Farm.LANES[slot % 3], 0.076, Farm.ROWS[slot / 3])


func _slot_under(pos: Vector2) -> int:
	var from := camera.project_ray_origin(pos)
	var dir := camera.project_ray_normal(pos)
	var world := from + dir * ((0.08 - from.y) / dir.y)
	for slot in 15:
		var diff := slot_pos(slot) - world
		if absf(diff.x) < 1.59 and absf(diff.z) < 1.5:
			return slot
	return -1


func _plant(slot: int) -> void:
	if plants.has(slot):
		_note("右键铲除，返还一半阳光")
		return
	if sun < COST[selected]:
		_note("阳光不足")
		return
	var p := Plant.new()
	p.kind = selected
	p.slot = slot
	p.health = PLANT_HP[selected]
	p.skin = Bloom.new()
	add_child(p.skin)
	p.skin.setup(selected)
	p.skin.position = slot_pos(slot)
	# Bloom's face is local +Z. All three lanes start at the -Z gate.
	p.skin.rotation.y = PI
	p.cooldown = 6 if selected == 1 else 0.15
	p.action = 1.0
	plants[slot] = p
	sun -= COST[selected]
	_spark(p.skin.position, Color("96f550"), 6)
	_sound("pickup")


func _remove(slot: int, destroyed := false) -> void:
	if not plants.has(slot):
		return
	var p := plants[slot]
	if not destroyed:
		sun += COST[p.kind] / 2
		_sound("click")
	_spark(p.skin.position + Vector3.UP * 0.4, Color("78ce47"), 9)
	p.skin.queue_free()
	plants.erase(slot)


func _process(delta: float) -> void:
	if host and host.dirty:
		host.dirty = false
		if OS.has_feature("web"):
			_resize_hud()
		best = int(host.best)
		muted = host.muted
		sensitivity_scale = host.sensitivity
		assist = host.assist
		if equipped != int(host.skin):
			equipped = int(host.skin)
			gun.equip(equipped)
		if host.pauseRequested:
			host.pauseRequested = false
			if mode in [Mode.BUILD, Mode.FPS]:
				_pause()
		if host.command:
			var command: String = host.command
			host.command = ""
			_press(command)
	if mode == Mode.PAUSE:
		ui.queue_redraw()
		return
	var dt := minf(delta, 0.06)
	time += dt
	if mode in [Mode.TITLE, Mode.HELP]:
		for actor in display_set.get_children():
			if actor is Zombie:
				actor.tick(dt * 0.44, true, 0.42 + sin(time * 2.1) * 0.25, 0.0)
			else:
				actor.tick(dt, 0.05, 0.0)
	if mode == Mode.BUILD:
		hovered = _slot_under(get_viewport().get_mouse_position())
	if mode in [Mode.BUILD, Mode.FPS]:
		message_time -= dt
		hit -= dt
		hurt -= dt
		if mode == Mode.FPS:
			_first_person(dt)
		# Building in combat slows the simulation but does not stop the horde.
		var step := dt * 0.3 if live and mode == Mode.BUILD else dt
		_update_plants(step)
		_effects(step)
		if live:
			_battle(step)
	if mode != Mode.FPS:
		var hover: bool = ui.button_at(get_viewport().get_mouse_position()) != "" or hovered >= 0
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover else Input.CURSOR_ARROW)
	ui.queue_redraw()


func _pose() -> void:
	camera.position = player + Vector3.UP * 1.62
	camera.rotation = Vector3(pitch + kick, yaw, 0)


func _first_person(dt: float) -> void:
	var side := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var forward := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	var dir := Vector3(side + stick.x, 0, forward + stick.y).limit_length().rotated(Vector3.UP, yaw)
	var speed := 3.7 if aiming else (9.0 if stick.length() > 0.91 or Input.is_key_pressed(KEY_SHIFT) else 6.5)
	player += dir * speed * dt
	# Slide past the zombies instead of letting the camera enter their heads.
	for e in enemies:
		var gap := Vector2(player.x - e.skin.position.x, player.z - e.skin.position.z)
		var radius := 0.77 * e.size + 0.09
		if gap.length_squared() < radius * radius:
			var push := gap.normalized() if not gap.is_zero_approx() else Vector2.RIGHT
			player.x = e.skin.position.x + push.x * radius
			player.z = e.skin.position.z + push.y * radius
	player.x = clampf(player.x, -9.35, 9.35)
	player.z = clampf(player.z, -10.2, 12.83)
	lift -= 21.0 * dt
	player.y = maxf(0, player.y + lift * dt)
	if player.y == 0:
		lift = 0.0
	kick *= exp(-dt * 17)
	_pose()
	camera.fov = lerpf(camera.fov, 52.0 if aiming else 70.0, 1.0 - exp(-dt * 18))
	shot_time -= dt
	if reload_time > 0:
		reload_time -= dt
		if reload_time <= 0:
			ammo = MAG
	elif firing:
		_shoot()
	elif ammo == 0 and shot_time <= 0:
		_reload()
	gun.tick(dt, dir.length(), aiming, 1.0 - reload_time / RELOAD if reload_time > 0 else -1.0)


func _reload() -> void:
	if ammo < MAG and reload_time <= 0:
		reload_time = RELOAD
		_sound("reload")


func _shoot() -> void:
	if shot_time > 0 or reload_time > 0:
		return
	if ammo <= 0:
		_reload()
		return
	ammo -= 1
	shot_time = 0.112
	kick = 0.005 if aiming else 0.011
	gun.fire()
	_sound("fire")
	var origin := camera.position
	var dir := -camera.basis.z
	var nearest := 48.0
	var target: Enemy
	var head := false
	for e in enemies:
		var body := AABB(e.skin.position + Vector3(-0.5, 0, -0.36) * e.size, Vector3(1.0, 1.83, 0.72) * e.size)
		if mobile and assist:
			body = body.grow(0.13 * e.size)
		var point = body.intersects_ray(origin, dir)
		if point != null and origin.distance_to(point) < nearest:
			target = e
			nearest = origin.distance_to(point)
			head = point.y > 1.02 * e.size
	if dir.y < -0.001:
		nearest = minf(nearest, -origin.y / dir.y)
	var impact := origin + dir * nearest
	var start := origin + camera.basis * (Vector3(0, -0.05, -0.64) if aiming else Vector3(0.17, -0.14, -0.54))
	if nearest > 0.8:
		_tracer(start, impact)
	if target:
		hit = 0.14
		critical = head
		_sound("head" if head else "hit")
		_spark(impact, GOLD if head else Color.WHITE, 4)
		_damage(target, 86 if head else 38, true, head)
	elif nearest < 48:
		_spark(impact, Color("e5c578"), 3)


func _spawn() -> void:
	var e := Enemy.new()
	var i := spawned
	e.lane = [1, 0, 2, 0, 2, 1, 2, 1, 0][i % 9]
	e.kind = 0
	if wave >= 1 and i % 4 == 2:
		e.kind = 1
	if wave >= 2 and i % 5 == 0:
		e.kind = 2
	e.boss = wave == 2 and i == WAVES[wave] - 3
	if e.boss:
		e.kind = 2
		e.lane = 1
		_note("巨型矿工出现！", 2.0)
	e.skin = Zombie.new()
	add_child(e.skin)
	e.skin.setup(e.kind)
	e.skin.rotation.y = PI
	e.skin.position = Vector3(Farm.LANES[e.lane], 0.04, Farm.SPAWN)
	e.size = 1.88 if e.boss else [1.0, 0.89, 1.2][e.kind]
	e.skin.scale = Vector3.ONE * e.size
	e.maximum = 1300 if e.boss else int(ZOMBIE_HP[e.kind] * (1 + 0.18 * wave))
	e.health = e.maximum
	e.speed = 1.25 if e.boss else SPEED[e.kind] * (1.0 + 0.13 * wave)
	enemies.append(e)
	spawned += 1


func _battle(dt: float) -> void:
	passive_time += dt
	if passive_time >= 7:
		passive_time -= 7
		sun += 15
	spawn_time -= dt
	if spawned < WAVES[wave] and spawn_time <= 0:
		_spawn()
		spawn_time = [1.25, 0.89, 0.66][wave] if spawned % 3 else [2.4, 1.82, 1.36][wave]
	for e in enemies.duplicate():
		_advance(e, dt)
		if hp <= 0:
			_finish(false)
			return
	_update_shards(dt)
	if spawned == WAVES[wave] and enemies.is_empty():
		if wave + 1 == WAVES.size():
			_finish(true)
		else:
			wave += 1
			sun += 50
			_sound("wave")
			_note("成功守住！植物已恢复，阳光 +50", 2.5)
			if host:
				_save()
			_ready_wave()


func _advance(e: Enemy, dt: float) -> void:
	e.attack -= dt
	e.hurt = maxf(0, e.hurt - dt * 7.5)
	var blocked := false
	var target: Plant
	for other in enemies:
		if other == e:
			break
		if other.lane == e.lane and other.skin.position.z - e.skin.position.z < 0.50 * (other.size + e.size):
			blocked = true
			break
	for row in 5:
		var slot := row * 3 + e.lane
		if not plants.has(slot):
			continue
		var distance := plants[slot].skin.position.z - e.skin.position.z
		if distance >= -0.18 and distance < 0.56 + 0.52 * e.size:
			target = plants[slot]
			break
	if blocked:
		e.attack = 0.0
	elif target:
		if e.attack <= 0:
			e.attack = 0.84
			target.health -= 105 if e.boss else [24, 16, 48][e.kind]
			target.hurt = 1.0
			_spark(target.skin.position + Vector3.UP * 0.68, Color("b4e355"), 3)
			if target.health <= 0:
				_remove(target.slot, true)
	else:
		e.skin.position.z += dt * e.speed
	if e.skin.position.z > Farm.GATE:
		hp = maxi(0, hp - (5 if e.boss else [1, 1, 2][e.kind]))
		hurt = 0.5
		_sound("hurt")
		_spark(e.skin.position + Vector3.UP, Color("ff5651"), 12)
		e.skin.queue_free()
		enemies.erase(e)
	else:
		e.skin.tick(dt, not blocked and target == null, clampf((e.attack - 0.44) * 2.5, 0, 1), e.hurt)


func _update_plants(dt: float) -> void:
	for p in plants.values():
		p.hurt = maxf(0, p.hurt - dt * 4.0)
		p.action = maxf(0, p.action - dt * 3.0)
		p.skin.tick(dt, p.action, p.hurt)
		if not live:
			continue
		p.cooldown -= dt
		if p.cooldown > 0:
			continue
		if p.kind == 1:
			p.cooldown = 6.0
			p.action = 1.0
			sun += 25
			_notice(p.skin.position + Vector3.UP, "+25", GOLD)
			_spark(p.skin.position + Vector3.UP, GOLD, 5)
		elif p.kind == 0:
			var front: Enemy
			for e in enemies:
				if e.lane == p.slot % 3 and e.skin.position.z < p.skin.position.z:
					if not front or e.skin.position.z > front.skin.position.z:
						front = e
			if front:
				var shard := Shard.new()
				shard.mesh = _cube(ICE, Vector3(0.14, 0.14, 0.48))
				shard.mesh.position = p.skin.transform * Bloom.SHARD_ORIGIN
				shard.target = front
				shards.append(shard)
				p.action = 1.0
				p.cooldown = 1.08


func _update_shards(dt: float) -> void:
	for s in shards.duplicate():
		if enemies.has(s.target):
			var dest: Vector3 = s.target.skin.position + Vector3.UP * 0.86 * s.target.size
			s.mesh.position = s.mesh.position.move_toward(dest, dt * 22)
			if s.mesh.position.distance_to(dest) > 0.32:
				continue
			_spark(dest, ICE, 3)
			_damage(s.target, 14, false, false)
		s.mesh.queue_free()
		shards.erase(s)


func _damage(e: Enemy, amount: int, rifle: bool, head: bool) -> void:
	e.health -= amount
	e.hurt = 0.73
	var top := e.skin.position + Vector3.UP * e.size * 1.85
	if e.health > 0:
		if rifle:
			_notice(top, str(amount), GOLD if head else Color.WHITE)
		return
	kills += 1
	if head:
		heads += 1
	var bonus: int = 500 if e.boss else [100, 125, 200][e.kind]
	var earned := (bonus + (50 if head else 0)) * multiplier
	score += earned
	sun += 10 if head else 5
	_notice(top, "爆头 +%d" % earned if head else "+%d" % earned, GOLD if head else ICE)
	_spark(top - Vector3.UP * 0.85, [Color("94e64e"), Color("c390ff"), GOLD][e.kind], 14)
	_sound("kill")
	e.skin.queue_free()
	enemies.erase(e)


func _cube(color: Color, size: Vector3) -> MeshInstance3D:
	if not blocks.has(color):
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		var mesh := BoxMesh.new()
		mesh.material = mat
		blocks[color] = mesh
	var node := MeshInstance3D.new()
	node.mesh = blocks[color]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.scale = size
	return node


func _tracer(start: Vector3, end: Vector3) -> void:
	var beam := _cube(Color("fff1a3"), Vector3(0.015, 0.015, start.distance_to(end)))
	beam.position = (start + end) * 0.5
	beam.look_at(end, Vector3.UP)
	effects.append({"node": beam, "life": 0.044, "velocity": Vector3.ZERO})


func _spark(pos: Vector3, color: Color, count: int) -> void:
	for i in count:
		var node := _cube(color, Vector3.ONE * rng.randf_range(0.033, 0.11))
		node.position = pos
		var v := Vector3(rng.randf_range(-2, 2), rng.randf_range(1.5, 4), rng.randf_range(-2, 2))
		effects.append({"node": node, "life": rng.randf_range(0.15, 0.36), "velocity": v})


func _effects(dt: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		var fx := effects[i]
		fx.life -= dt
		if fx.life <= 0:
			fx.node.queue_free()
			effects.remove_at(i)
		elif fx.velocity != Vector3.ZERO:
			fx.velocity.y -= dt * 14
			fx.node.position += fx.velocity * dt
			fx.node.rotate_x(dt * 5.2)
	for i in range(notices.size() - 1, -1, -1):
		notices[i].life -= dt
		if notices[i].life <= 0:
			notices.remove_at(i)


func _note(text: String, duration := 1.35) -> void:
	message = text
	message_time = duration


func _notice(pos: Vector3, text: String, color: Color) -> void:
	notices.append({"pos": pos, "text": text, "color": color, "life": 0.75})
