extends SceneTree
class Trial extends "res://main.gd":
	func persist():
		save.set_value("game","current",state)
		var copy = ConfigFile.new()
		assert(copy.parse(save.encode_to_text())==OK)
		save=copy
		state=save.get_value("game","current")

func _initialize():
	call_deferred("run")

func run():
	var game=Trial.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.save=ConfigFile.new()
	game.show_menu("start")
	await check_layout(game)
	for i in range(5):
		for mode in range(4):
			game.menu="start"
			game.select(i)
			game.advance(true)
			game.choose(mode%3)
			game.advance(true)
			game.advance(true)
			await check_layout(game)
			game.choose(mode)
			game.advance(true)
			game.advance(true)
			game.choose(mode)
			game.advance(true)
			if mode==3:
				game.advance(true)
				game.choose(i%2)
				game.advance(true)
			game.advance(true)
			game.choose(mode)
			game.advance(true)
			game.advance(true)
			game.choose(2)
			game.advance(true)
			game.choose(1 if mode==3 else 0)
			game.advance(true)
			assert(game.state.stage=="result")
			await process_frame
			await process_frame
			assert(game.box.get_child(0).global_position.y > 420)
			assert(game.box.get_global_rect().end.y <= game.size.y)
			game.rewind(4)
			game.rewind(1)
			assert(game.state.item==-1)
	game.show_menu("gallery")
	await process_frame
	await process_frame
	print("Results: ",game.save.get_value("game","gallery")," size ",game.box.size)
	game.box.get_child(10).pressed.emit()
	assert(game.viewing==9)
	game.show_menu("cards")
	game.select(1)
	game.choose(3)
	game.advance(true)
	game.advance(true)
	game.show_menu("cards")
	game.select(4)
	game.choose(3)
	game.advance(true)
	game.show_menu("cards")
	game.select(0)
	game.advance(true)
	assert(game.state.location==4 and game.state.item==1)
	game.choose(1)
	game.advance(true)
	game.advance(true)
	game.choose(0)
	game.advance(true)
	game.advance(true)
	game.show_menu("cards")
	game.select(1)
	game.choose(1)
	while not game.state.queue.is_empty():
		game.advance()
	assert(game.state.final==6)
	print("Mixed route OK")
	quit()

func check_layout(game):
	await process_frame
	await process_frame
	assert(game.box.get_child(0).global_position.y > 450)
	for child in game.box.get_children():
		var bounds = child.get_global_rect()
		assert(bounds.end.y <= game.size.y and bounds.end.x <= game.size.x)
