extends SceneTree

func _initialize():
	call_deferred("test")

func test():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.testing=true
	g.set_process(false)
	g.level=1
	g.coins=0
	await process_frame
	if "--preview" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/pond-menu.png")
		g.diff=0
		g.kit=0
		g.begin()
		g.zombie(Vector2(8,2))
		g.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("TEMP")+"/pond-play.png")
		quit()
		return
	for i in 3:
		g.kit=i
		g.line_hp=g.LINE[i]
		g.rod=100
		g.diff=i
		assert(g.value()==g.PRICE[i])
		for j in 20:
			g.begin()
			var y=g.pools.keys()[0]
			g.order(Vector2i(g.shore-1,y))
			assert(g.job=="cast")
			for k in 200: g.walk(.05)
			assert(g.fish=="wait")
			g.end_cast("切线")
			g.end_cast("切线")
			assert(g.bait==4 and g.hooks==2)
			g.stun=0
			g.tool=3
			g.order(g.cave)
			assert(g.job=="dig")
			for k in 400: g.walk(.05)
			assert(g.page=="result")
		g.begin()
		g.queue_redraw()
		await process_frame
		await process_frame
	g.diff=0
	g.kit=0
	g.begin()
	var p=Vector2i(6,2)
	if p==g.cave: p.y+=1
	g.tool=0
	g.order(p)
	assert(g.sun==150)
	for i in 50: g.tick(.05)
	assert(g.sun==50 and g.plants.has(p))
	g.tool=3
	g.order(p)
	for i in 15: g.tick(.05)
	assert(g.plants.is_empty() and g.sun==50)
	g.order(Vector2i(3,g.pools.keys()[0]))
	for i in 100:
		g.tick(.05)
		if g.fish=="bite": break
	assert(g.fish=="bite")
	g.weight=3
	g.held=true
	g.tick(.05)
	assert(g.fish=="fight")
	g.queue_redraw()
	await process_frame
	await process_frame
	g.spawn=100
	for i in 300:
		g.held=g.tension<55
		g.tick(.05)
		if g.fish=="": break
	assert(g.bait==4 and g.hooks==3 and g.rod==94)
	g.bag.clear()
	assert(g.pack(4))
	g.popup="bag"
	g.queue_redraw()
	await process_frame
	await process_frame
	g.finish("撤离成功")
	g.finish("撤离成功")
	assert(g.coins==9500)
	g.begin()
	g.fish="fight"
	g.timer=10
	g.tension=99
	g.held=true
	g.tick(.1)
	assert(g.line_hp==0 and g.hooks==2 and g.bait==4)
	g.remain=.01
	g.tick(.1)
	assert(g.result=="时间耗尽" and g.kit==0)
	g.begin()
	g.order(Vector2i(3,g.pools.keys()[0]))
	g.pools.erase(g.target.y)
	g.tick(.02)
	assert(g.job=="" and g.bait==5)
	g.hero=Vector2(g.cave)
	g.tool=3
	g.order(g.cave)
	g.walk(.01)
	g.walk(2.)
	g.zombie(g.hero)
	g.tick(.05)
	assert(g.hp==85 and g.work==0 and g.job=="dig")
	g.hp=1
	g.hit=0
	g.work=2.99
	g.tick(.05)
	assert(g.result=="体力耗尽")
	g.diff=1
	g.kit=1
	g.line_hp=95.99
	assert(g.value()==14999)
	g.begin()
	assert(g.page=="result")
	g.line_hp=96.
	assert(g.value()==15000)
	g.begin()
	assert(g.page=="play")
	g.finish("撤离成功")
	g.kit=2
	g.diff=2
	g.line_hp=249.999
	assert(g.value()==79999)
	g.begin()
	assert(g.page=="result")
	g.line_hp=250.
	g.begin()
	assert(g.page=="play")
	g.fish="risk"
	g.weight=g.power()+1
	g.timer=.01
	g.tick(.05)
	assert(g.stun>0 and g.bait==4 and g.hooks==2)
	g.finish("落水")
	print("PASS: thresholds, missing target, dig interruption, death, drowning")
	print("PASS: 60 routes, farm, fishing, pack, extraction, timeout")
	quit()


