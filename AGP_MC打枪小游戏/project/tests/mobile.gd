extends SceneTree
const Game = preload("res://main.gd")
var game: Game
var errors := 0

class Host:
	var shared := true
	var triple := true
	var dirty := false
	var blocked := false
	var won := false
	var kills := 0
	var heads := 0
	var hp := 0
	var result := 0
	var best := 0
	func saveGame(value, _muted):
		best = value
	func scene(mode, score, _multiplier):
		if mode == "END":
			result = score

func _initialize():
	call_deferred("run")

func check(condition, label):
	if not condition:
		push_error(label)
		errors += 1

func touch(id, pos, pressed=true):
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = pos
	event.pressed = pressed
	game._input(event)

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.mobile = true
	game.host = Host.new()
	game.best = 0
	game.muted = true
	game._reset()
	check(game.sun == 500 and game.multiplier == 3, "rewards")
	var point := game.camera.unproject_position(game.slot_pos(7))
	touch(0,point)
	check(game.plants.has(7) and game.sun == 400, "plant")
	game._press("shovel")
	touch(0,point)
	check(game.plants.is_empty() and game.sun == 450, "remove")
	game._go()
	game.ui.buttons["fire"] = Rect2(1042,344,164,164)
	touch(0,Game.PAD + Vector2.RIGHT*100)
	touch(1,Vector2(1124,426))
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(1100,431)
	game._input(drag)
	game._process(0.05)
	check(game.player.x>0.4 and game.firing and game.ammo==23, "move and shoot")
	check(abs(game.yaw-0.0864)<0.001 and abs(game.pitch+0.064)<0.001, "independent aim")
	touch(1,drag.position,false)
	check(not game.firing and game.stick.length()>0.9,"release fire only")
	game._pause()
	check(game.stick==Vector2.ZERO and game.fingers.is_empty(),"pause clears fingers")
	game._switch(game.previous)
	game._damage(game.enemies[0],999,true,true)
	check(game.score==450,"triple headshot")
	game._finish(true)
	check(game.host.won and game.host.best==3450 and game.host.result==3450,"triple life bonus")
	game._reset()
	check(game.sun==500 and game.score==0, "replay without stacking")
	# Wide phone with asymmetric cutouts. Keep touch zones and the field aligned.
	var bounds := Rect2(80,52,1590,620)
	game.ui.layout(bounds)
	game._frame_field()
	for i in 15:
		var projected := game.camera.unproject_position(game.slot_pos(i))
		check(bounds.has_point(projected) and game._slot_under(projected)==i,"wide slot %d" % i)
	game._go()
	var pad := game.ui.position + (Game.PAD - Vector2(game.ui.extra,0)) * game.ui.scale
	touch(0,pad + Vector2.RIGHT * 85)
	check(game.stick.x > 0.9,"wide stick")
	var fire := Vector2(1120 + game.ui.extra,426)
	game.ui.buttons["fire"] = Rect2(fire-Vector2(90,90),Vector2(180,180))
	var target := game.ui.position + fire * game.ui.scale
	check(game.ui.button_at(target)=="fire","wide fire")
	check(game.ui.button_at(target + Vector2(85,85)*game.ui.scale)=="","round dead corners")
	game.queue_free()
	await process_frame
	print("Touch and rewards: %d failures" % errors)
	quit(1 if errors else 0)
