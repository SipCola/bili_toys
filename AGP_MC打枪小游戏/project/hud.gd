extends Control
## Scale the 1280x720 HUD inside the safe area. Expand both edges on wide screens.
const INK := Color("102039")
const BASE := Color("14263bef")
const BLUE := Color("243f5c")
const LIGHT := Color("d9edff")
const WHITE := Color("fffdf2")
const GOLD := Color("ffda54")
const GREEN := Color("9eef6d")
const CYAN := Color("5df1f2")
const RED := Color("ff7058")
const SEEDS := ["晶刺花", "金铃花", "铁叶盾"]
const DESCRIPTIONS := ["自动射击同路僵尸", "每 6 秒产 25 阳光", "挡住僵尸，保护后排"]
const PLANTS := [
	["...c.c.c...", "..ctctctc..", ".ctbbbbbtc.", ".bbcwwwwbb.", ".bcwwwwwcb.", ".bcwkwkwcb.", "..cwwwwwc..", "...bbbbbb..", "gg...g...gg", ".llgggggll.", "...ggggg..."],
	[".....g...l.", "....gggll..", "...gyyyg...", "...yhhhy...", "..yhhhhhyo.", "..hykykyyo.", "..hyyyyyyo.", ".hyyyyyyyyo", "ooooyyyoooo", "ll..ooo..ll", "..ggggggg.."],
	["..l.....l..", ".lgll.llgl.", "lggglllgggl", "glhhhhhhhlg", ".glgkgkglg.", "ssgglllggss", "swsgglggsws", "sssllgllsss", ".ssgglggss.", "..sgglggs..", "....ggg...."]
]
const PALETTE := {
	"c":Color("2cdeff"), "b":Color("1872dd"), "t":Color("9affff"), "w":Color("eaffff"),
	"k":INK, "g":Color("22a75c"), "l":Color("9be949"), "y":Color("ffbf1c"),
	"h":Color("fff683"), "o":Color("ee7412"), "s":Color("90a2b4")
}
var game
var font: Font = preload("res://hud.ttf")
var heavy := FontVariation.new()
var buttons: Dictionary[String, Rect2] = {}
var mouse := Vector2.ZERO
var extra := 0.0
var draw_offset := Vector2.ZERO
var strip := Rect2(24,20,1232,74)
var strip_gap := 16.0
var safe_bounds := Rect2(0,0,1280,720)


func layout(bounds: Rect2) -> void:
	safe_bounds = bounds
	var unit := minf(bounds.size.x / 1280.0, bounds.size.y / 720.0)
	scale = Vector2.ONE * unit
	position = bounds.get_center() - Vector2(640,360) * unit
	extra = maxf(0.0, bounds.size.x / unit * 0.5 - 640.0)
	buttons.clear()
	queue_redraw()


func local_point(point: Vector2) -> Vector2:
	return (point - position) / scale


func _shift(x: float, y := 0.0) -> void:
	draw_offset = Vector2(x,y)
	mouse = local_point(get_viewport().get_mouse_position()) - draw_offset
	draw_set_transform(draw_offset)


func _register(key: String, rect: Rect2) -> void:
	rect.position += draw_offset
	buttons[key] = rect


func _ready() -> void:
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if DisplayServer.get_name() == "headless":
		hide()
		return
	heavy.base_font = font
	heavy.variation_embolden = 0.72


func button_at(pos: Vector2) -> String:
	pos = local_point(pos)
	for key in buttons:
		var rect := buttons[key]
		if key in ["aim","fire","jump"]:
			if rect.get_center().distance_to(pos) <= rect.size.x * 0.5:
				return key
		elif rect.has_point(pos):
			return key
	return ""


func _text(label: String, x: float, y: float, px: int, color := WHITE, edge := 0, align := 0, bold := false) -> void:
	var f: Font = heavy if bold else font
	var width := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var off := 0.5 if align == 0 else (1.0 if align > 0 else 0.0)
	var pos := Vector2(roundf(x - width * off), roundf(y + (f.get_ascent(px) - f.get_descent(px)) * 0.5))
	if edge > 0:
		draw_string_outline(f, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, edge, INK)
	draw_string(f, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _box(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x, y, w, h), tint)


func _plate(r: Rect2, color := BASE, edge := INK, bevel := 4.0) -> void:
	var p := r.position
	var e := r.end
	var b := bevel
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(b, 0), Vector2(e.x-b, p.y), Vector2(e.x-b, p.y+b),
		Vector2(e.x, p.y+b), e - Vector2(0,b), e - Vector2(b,b),
		e - Vector2(b,0), Vector2(p.x+b,e.y), Vector2(p.x+b,e.y-b),
		Vector2(p.x,e.y-b), p + Vector2(0,b), p + Vector2(b,b)
	]), edge)
	draw_rect(r.grow(-b), color)


func _fade(from: float, to: float, strength: float) -> void:
	var a := Color("06142c")
	a.a = strength
	var b := Color(a, 0)
	# Decorative shading, unlike controls, extends behind the host chrome.
	var start := local_point(Vector2.ZERO)
	var end := local_point(get_viewport_rect().size)
	from = (start.x if from < to else end.x) - draw_offset.x
	draw_polygon(PackedVector2Array([Vector2(from,start.y),Vector2(to,start.y),Vector2(to,end.y),Vector2(from,end.y)]),
		PackedColorArray([a,b,b,a]))


func _pixel(icon: Array, x: float, y: float, unit: float) -> void:
	for row in icon.size():
		for col in icon[row].length():
			var tint: String = icon[row][col]
			if tint != ".":
				_box(x + col * unit, y + row * unit, unit, unit, PALETTE[tint])


func _sun(x: float, y: float, u: float) -> void:
	_pixel(["....y....",".y..y..y.","..yhhhy..","..hyyyh..","yyhyyyhyy","..hyyyh..","..yhhhy..",".y..y..y.","....y...."], x - 4.5*u, y - 4.5*u, u)


func _button(key: String, r: Rect2, label: String, px: int, gold := false, play := false) -> void:
	_register(key, r)
	var hover := r.has_point(mouse)
	var rect := r
	if hover:
		rect.position.y -= 3
	var color := (Color("ffea76") if hover else GOLD) if gold else (Color("385776") if hover else BLUE)
	var front := INK if gold else WHITE
	_plate(Rect2(r.position + Vector2(0,5),r.size), INK, INK, 6)
	_plate(rect, Color("d47c20") if gold else Color("112a43"), INK, 5)
	var face := rect.grow(-5)
	face.size.y -= 6
	draw_rect(face, color)
	_box(face.position.x, face.position.y, face.size.x, 4, Color("fff9aa") if gold else Color("547692"))
	var center := face.get_center()
	if play:
		var x := center.x - (label.length() * px * 0.5) - 17
		for i in 4:
			_box(x + i * 5, center.y - 14 + i * 4, 5, 28 - i * 8, front)
		center.x += 18
	_text(label, center.x, center.y, px, front, 0, 0, true)


func _sound_button() -> void:
	var r := Rect2(1192, 27, 58, 54)
	_register("sound",r)
	_plate(r, BLUE if r.has_point(mouse) else BASE)
	_box(1205, 50, 6, 10, WHITE)
	for i in 3:
		_box(1210+i*3, 48-i*3, 4, 14+i*6, WHITE)
	if game.muted:
		draw_line(Vector2(1225,49),Vector2(1236,60),RED,4)
		draw_line(Vector2(1236,49),Vector2(1225,60),RED,4)
	else:
		for i in 2:
			_box(1224+i*7, 51-i*4, 3, 8+i*8, WHITE)
			_box(1221+i*7, 48-i*4, 3, 3, WHITE)
			_box(1221+i*7, 59+i*4, 3, 3, WHITE)


func _title() -> void:
	_shift(-extra)
	_fade(0, 750, 0.76)
	_shift(-extra * 0.60)
	# Offset layers give the block lettering a dark extrusion.
	var first := "方块"
	var second := "枪手"
	for pass_index in 6:
		var dy: int = [15, 10, 8, 5, 2, 0][pass_index]
		var edge: int = [25, 23, 21, 0, 0, 0][pass_index]
		var a: Color = [INK, INK, INK, Color("638697"), Color("c0e3ec"), WHITE][pass_index]
		var b: Color = [INK, INK, INK, Color("d3761a"), Color("ffa825"), GOLD][pass_index]
		_text(first, 186, 261+dy, 119, a, edge, 0, true)
		_text(second, 427, 261+dy, 119, b, edge, 0, true)
	_plate(Rect2(158,115,297,57), Color("236d4a"), INK, 5)
	_pixel([".......lll","......llgg",".lll.llgg.","..lgggg...","...ggg....","....gg....","....gg...."], 178,128,4)
	_text("植 物 守 卫 战", 324, 143, 25, WHITE, 0, 0, true)
	_text("种下植物，举枪击退三波僵尸！", 307, 370, 26, WHITE, 7)
	_button("start", Rect2(107,418,400,88), "开始游戏", 34, true, true)
	_button("help", Rect2(107,526,400,78), "玩法说明", 26)
	if game.best > 0:
		_text("最高分   %06d" % game.best, 307, 652, 20, WHITE, 5)
	if not game.host:
		_shift(extra)
		_sound_button()


func _help() -> void:
	draw_rect(Rect2(local_point(Vector2.ZERO),get_viewport_rect().size / scale),Color("071829a9"))
	_plate(Rect2(166,54,948,612), BLUE, INK, 7)
	_text("守住农场",640,136,42,GOLD,5,0,true)
	_text("击退三波僵尸。僵尸越过蓝线会扣除农场生命。",640,194,25)
	for i in 3:
		var x := 380 + 260*i
		_pixel(PLANTS[i],x-27,238,5)
		_text(SEEDS[i], x, 322, 24, WHITE, 0, 0, true)
		_text(DESCRIPTIONS[i],x,357,21,LIGHT)
	_box(230,388,820,3,Color("446580"))
	_text("布防",265,427,24,GREEN)
	_text("点选卡片后点土地种植，铲除返还一半阳光" if game.mobile else ("1 / 2 / 3 选植物     左键种植     右键铲除返还一半阳光"),324,427,23,WHITE,0,-1)
	_text("战斗",265,468,24,CYAN)
	_text("左摇杆移动，推满奔跑，右侧滑动瞄准，按住开火" if game.mobile else ("WASD 移动    空格跳跃    左键射击    右键瞄准    R 换弹"),324,468,23,WHITE,0,-1)
	_text("切换",265,509,24,GOLD)
	_text("点布防补种，点返回射击继续，顶部暂停" if game.mobile else ("Tab 补种或回到射击     Esc 暂停     M 开关音效"),324,509,23,WHITE,0,-1)
	_button("home",Rect2(454,551,372,78),"知道了",24,true)


func _status() -> void:
	# All gaps and the capsule clearance come from the same strip as the menu.
	var h := strip.size.y / scale.y
	var gap := strip_gap / scale.x
	var width := strip.size.x / scale.x
	var available := width - 4*gap - h
	var health := roundf(available * 0.275)
	var sunlight := roundf(available * 0.165)
	var wave := roundf(available * 0.305)
	var points := available - health - sunlight - wave
	var origin := local_point(strip.position)
	var y := h * 0.5
	var pad := h * 0.20
	var label := mini(25,roundi(h * 0.32))
	_shift(origin.x,origin.y)
	_plate(Rect2(0,0,health,h))
	_text("农场",pad,h*0.33,label,WHITE,0,-1)
	_text("%d / 10" % game.hp,health-pad,h*0.33,label,LIGHT,0,1)
	var segment := (health-2*pad+3)/10.0
	for i in 10:
		_box(pad+segment*i,h*0.61,segment-3,h*0.18,(GREEN if game.hp>3 else RED) if game.hp>i else BLUE)
	var x := health + gap
	_plate(Rect2(x,0,sunlight,h))
	_sun(x+sunlight*.25,y,minf(h*.055,sunlight*.04))
	_text(str(game.sun),x+sunlight*.65,y,mini(30,roundi(sunlight*.22)),GOLD,0,0,true)
	x += sunlight + gap
	_plate(Rect2(x,0,wave,h))
	var wave_text := "第 %d / 3 波" % (game.wave+1)
	if game.live:
		var total: int = game.WAVES[game.wave]
		var done: int = game.spawned - game.enemies.size()
		_text(wave_text,x+pad,h*.33,label,WHITE,0,-1)
		_text("%d / %d" % [done,total],x+wave-pad,h*.33,label,LIGHT,0,1)
		_box(x+pad,h*.61,wave-2*pad,h*.18,BLUE)
		_box(x+pad,h*.61,(wave-2*pad)*done/total,h*.18,GOLD)
	else:
		_text(wave_text+"  布防中",x+wave*.5,y,mini(label,roundi(wave/11)),WHITE,0,0,true)
	x += wave + gap
	var pause_rect := Rect2(x,0,h,h)
	if game.mode == game.Mode.BUILD or game.mobile:
		_register("pause",pause_rect)
		_plate(pause_rect, BLUE if pause_rect.has_point(mouse) else BASE)
		for part in [.32,.56]:
			_box(x+h*part,h*.30,h*.12,h*.40,WHITE)
	else:
		_plate(pause_rect)
		_text("ESC",x+y,y,label,LIGHT)
	x += h + gap
	var boosted: bool = game.multiplier > 1
	_plate(Rect2(x,0,points,h))
	_text("×3" if boosted else "得分",x+pad,y,label+2 if boosted else label,GOLD if boosted else LIGHT,0,-1,true)
	_text("%06d" % game.score,x+points-pad,y,mini(30,roundi(points*.132)),WHITE,0,1,true)


func _build() -> void:
	_shift(extra)
	_fade(1280,966,0.55)
	_shift(-extra)
	_fade(0,344,0.55)
	_text("选择植物",24,128,25,WHITE,6,-1,true)
	for i in 3:
		var y := 164 + i * 116
		var r := Rect2(24,y,270,100)
		_register(str(i),r)
		var chosen: bool = i == game.selected and not game.shovel
		var can: bool = game.sun >= game.COST[i]
		_plate(r, BLUE if chosen or r.has_point(mouse) else BASE, GOLD if chosen else INK,5)
		_pixel(PLANTS[i],44,y+29,5)
		if not game.mobile:
			_box(34,y+9,22,22,GOLD if chosen else LIGHT)
			_text(str(i+1),45,y+20,15,INK,0,0,true)
		_text(SEEDS[i],106,y+32,24,WHITE,0,-1,true)
		_sun(211,y+33,2)
		_text(str(game.COST[i]),274,y+32,21,GOLD if can else RED,0,1,true)
		_text(DESCRIPTIONS[i],106,y+68,20,LIGHT,0,-1)
	if game.mobile:
		_button("shovel",Rect2(24,572,270,82),"取消铲除" if game.shovel else "铲除",27,game.shovel)
		_text("铲除返还一半阳光",159,532,21,LIGHT,5)
	else:
		_text("左键种植  ·  右键铲除", 160,547,19,WHITE,5)
		_text("铲除返还一半阳光", 160,578,17,LIGHT,5)
	_shift(0)
	for slot in 15:
		var c: Vector2 = local_point(game.camera.unproject_position(game.slot_pos(slot)))
		var hover: bool = slot == game.hovered
		var can: bool = game.sun >= game.COST[game.selected]
		if hover:
			var tint: Color = GOLD if can or slot in game.plants else RED
			var frame := Rect2(c.round()-Vector2(47,31),Vector2(94,62))
			draw_rect(frame.grow(2),INK,false,6)
			draw_rect(frame,tint,false,4)
		if not slot in game.plants:
			var col := Color("ffeeca9c") if not hover else WHITE
			_box(c.x-10,c.y-3,20,6,col)
			_box(c.x-3,c.y-10,6,20,col)
	if not game.live:
		for lane in 3:
			var x := 434 + lane * 206
			var y := 140.0 + sin(game.time * 3.7)*4.0
			for j in 2:
				var m := y + 16*j
				draw_polyline(PackedVector2Array([Vector2(x-16,m-7),Vector2(x,m+3),Vector2(x+16,m-7)]),INK,10)
				draw_polyline(PackedVector2Array([Vector2(x-16,m-7),Vector2(x,m+3),Vector2(x+16,m-7)]),RED,6)
	_text("农 场 防 线",640,661,20,WHITE,5,0,true)
	_shift(extra)
	if game.live:
		_plate(Rect2(986,164,270,144))
		_text("战斗中 · 0.3 倍速",1121,210,23,GOLD,0,0,true)
		_text("僵尸还在前进",1121,262,20,WHITE)
	else:
		_plate(Rect2(986,164,270,216))
		_text(["草芽僵尸","疾行僵尸","巨型矿工"][game.wave],1121,213,24,GOLD,0,0,true)
		_text(["三路来袭，守住蓝线","紫巾僵尸移动更快","矿工会重击植物"][game.wave],1121,272,21,WHITE)
		_text(["试试每路一株晶刺花","在前排种铁叶盾","集火瞄准头部"][game.wave],1121,331,21,LIGHT)
	_text("战斗中可随时补种" if game.mobile else ("按 Tab 切换视角" if game.live else "开战后按 Tab 补种"),1121,532,20,WHITE,5)
	_button("go",Rect2(986,572,270,82),"返回射击" if game.live else "开始战斗",27,true,true)


func _fps() -> void:
	var center := local_point(get_viewport_rect().size * 0.5)
	var gap: float = (5.0 if game.aiming else 8.0) + game.kick*330
	for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_line(center + dir*gap,center + dir*(gap+10),INK,6)
		draw_line(center + dir*(gap+1),center + dir*(gap+9),WHITE,3)
		if game.hit > 0:
			var a: Vector2 = dir.rotated(PI/4.0)
			draw_line(center + a*13,center + a*24,INK,6)
			draw_line(center + a*14,center + a*23,GOLD if game.critical else WHITE,4)
	_box(center.x-2,center.y-2,4,4,WHITE)
	_shift(-extra)
	if game.mobile:
		var pad: Vector2 = game.PAD
		draw_circle(pad,108,Color("10203986"))
		draw_circle(pad,104,Color("c8faffb0"),false,5)
		draw_circle(pad + game.stick * 75,43,Color("ffda54cb") if game.stick.length()>0.91 else Color("e2f5ffc8"))
		_button("build",Rect2(24,274,166,82),"布防",28)
		_shift(extra)
		_pad("aim","开镜",Vector2(1120,220),55,game.aiming)
		_pad("fire","开火",Vector2(1120,426),90,game.firing)
		_pad("jump","跳跃",Vector2(885,621),56,false)
		_register("reload",Rect2(983,584,272,108))
		_plate(Rect2(984,588,272,100),BLUE if game.reload_time>0 else BASE)
		_text("换弹",1034,642,25,GOLD,0,0,true)
		_box(1076,617,3,54,LIGHT)
	else:
		_plate(Rect2(25,620,213,69))
		_plate(Rect2(37,632,65,43),LIGHT,BLUE,3)
		_text("Tab",69,653,21,INK,0,0,true)
		_text("切换布防",165,654,22,WHITE)
		_shift(extra)
		_plate(Rect2(1049,606,206,84))
		for i in 3:
			_box(1072+11*i,637,8,24,GOLD)
			_box(1074+11*i,631,4,6,GOLD)
			_box(1072+11*i,663,8,4,GOLD)
	_text("%02d" % game.ammo,1147,647,42,RED if game.ammo < 6 else WHITE,0,0,true)
	_text("/ 24",1212,654,22,LIGHT)
	_shift(0)
	if game.reload_time > 0:
		_text("换弹中",640,414,18,WHITE,4)
		_box(580,435,120,8,INK)
		_box(582,437,116 * (1.0-game.reload_time/game.RELOAD),4,GOLD)
	elif game.ammo < 6:
		_text("请换弹" if game.mobile else ("R  换弹"),640,414,18,GOLD,5)
	var danger := [false,false,false]
	for e in game.enemies:
		if e.skin.position.z > 4:
			danger[e.lane] = true
	for i in 3:
		if danger[i]:
			_text(["左路告急","中路告急","右路告急"][i],525+115*i,117,19,RED,5,0,true)
	if not game.mobile and game.wave == 0 and game.spawned < 6:
		_text("WASD 移动     左键射击     右键瞄准     R 换弹",640,660,18,WHITE,5)


func _pad(key: String, label: String, at: Vector2, radius: float, active: bool) -> void:
	_register(key,Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2))
	draw_circle(at,radius,Color("102039aa") if not active else Color("bc6b15d0"))
	draw_circle(at,radius-4,GOLD if key == "fire" or active else LIGHT,false,4)
	_text(label,at.x,at.y,33 if key == "fire" else 25,WHITE,3,0,true)


func _markers() -> void:
	var cam: Camera3D = game.camera
	for e in game.enemies:
		var pos: Vector3 = e.skin.position + Vector3.UP * 1.94 * e.size
		if cam.is_position_behind(pos):
			continue
		if e.health < e.maximum or e.kind == 2:
			_bar(local_point(cam.unproject_position(pos)), float(e.health)/e.maximum, RED, 84 if e.boss else 47)
	for p in game.plants.values():
		var top: Vector3 = p.skin.position + Vector3.UP * 1.49
		if not cam.is_position_behind(top) and p.health < game.PLANT_HP[p.kind]:
			_bar(local_point(cam.unproject_position(top)), float(p.health)/game.PLANT_HP[p.kind], GREEN, 48)
	for n in game.notices:
		if not cam.is_position_behind(n.pos):
			var v := local_point(cam.unproject_position(n.pos))
			v.y -= 18 + (0.75-n.life)*51
			if safe_bounds.grow(-48 * scale.x).has_point(position + v * scale):
				_text(n.text,v.x,v.y,20,n.color,5,0,true)


func _bar(pos: Vector2, ratio: float, color: Color, width: float) -> void:
	if not safe_bounds.grow(-0.55 * width * scale.x).has_point(position + pos * scale):
		return
	var left := roundf(pos.x - width*0.5)
	_box(left-2,pos.y-2,width+4,9,INK)
	_box(left,pos.y,width*ratio,5,color)


func _modal() -> void:
	_box(0,0,1280,720,Color("081425ac"))
	_plate(Rect2(362,132,556,456),BLUE,INK,7)
	var paused: bool = game.mode == game.Mode.PAUSE
	var headline := "已暂停" if paused else ("农场守住了！" if game.won else "防线被突破")
	_text(headline,640,208,45,GOLD,5,0,true)
	if paused:
		_text("第 %d 波    ·    已击退 %d 只僵尸" % [game.wave + 1, game.kills],640,284,23)
		_text("Tab 切换布防     Esc 继续     M 音效",640,331,18,LIGHT)
		_sound_button()
	else:
		_text("得分  %06d      最高分  %06d" % [game.score,game.best],640,278,24)
		_text("击退 %d     爆头击杀 %d     剩余生命 %d" % [game.kills,game.heads,game.hp],640,328,19,LIGHT)
	_button("resume" if paused else "start",Rect2(470,386,340,72),"继续游戏" if paused else "再来一局",28,true,true)
	_button("home",Rect2(470,481,340,58),"返回主菜单",21)


func _draw() -> void:
	_shift(0)
	buttons.clear()
	match game.mode:
		game.Mode.TITLE: _title()
		game.Mode.HELP: _help()
		game.Mode.PAUSE, game.Mode.END:
			if not game.host:
				_modal()
		_:
			if game.hurt > 0:
				draw_rect(Rect2(local_point(Vector2.ZERO),get_viewport_rect().size / scale),Color(1,0.2,0.1,game.hurt),false,34)
			if game.mode == game.Mode.BUILD:
				_build()
			else:
				_fps()
			_shift(0)
			_markers()
			_status()
			_shift(0)
			if game.message_time > 0:
				_text(game.message,640,177,24,GOLD,6,0,true)
