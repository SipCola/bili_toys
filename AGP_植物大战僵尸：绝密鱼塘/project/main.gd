extends "res://run.gd"

const INK=Color("#142f32")
const CREAM=Color("#fff2ca")
const GOLD=Color("#ffce55")
const LEAF=Color("#87d554")
const RED=Color("#ff8062")
const TEAL=Color("#28575a")
const FRAMES=[13,16,18,18,21,17]
var sheets=[]
var shovel=preload("res://spade.png")
var font=SystemFont.new()
var buttons=[]
var scale_px=94.
var origin=Vector2.ZERO
var selected=null
var face_left=true

func _ready():
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	font.font_weight=700
	for i in 6: sheets.append(load("res://a%d.png"%i))
	restore()

func _process(delta):
	clock+=delta
	notice_time-=delta
	if page=="play":
		var dt=minf(delta,.1)
		if popup=="" and fish=="" and stun<=0:
			var dir=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
			if dir!=Vector2.ZERO:
				cancel()
				var next=hero+dir.normalized()*dt*4.5
				if valid(Vector2i(next.round())): hero=next
				if dir.x: face_left=dir.x<0
		if not route.is_empty() and route.front().x!=hero.x: face_left=route.front().x<hero.x
		if fish!="": face_left=true
		tick(dt)
	queue_redraw()

func pick(i):
	tool=-1 if tool==i else i
	notice_time=0

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: held=false

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and page=="play":
		if e.keycode==KEY_ESCAPE:
			popup="quit" if popup=="" else ""
		elif e.keycode==KEY_B: popup="" if popup=="bag" else "bag"
		elif popup=="":
			match e.keycode:
				KEY_1,KEY_2,KEY_3,KEY_4: pick(e.keycode-KEY_1)
				KEY_C: end_cast("切线")
				KEY_E:
					tool=-1
					order(Vector2i(shore-1,roundi(hero.y)))
	if not e is InputEventMouseButton: return
	if not e.pressed:
		if e.button_index==1: held=false
		return
	if e.button_index==2:
		if popup=="bag":
			for item in bag:
				if item_rect(item).has_point(e.position):
					use_item(item,true)
					selected=null
					break
		elif page=="play" and popup=="": end_cast("切线")
		return
	if e.button_index!=1: return
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][0].has_point(e.position):
			buttons[i][1].call()
			buttons.clear()
			return
	if page=="play" and popup=="":
		var p=Vector2i(((e.position-origin)/scale_px).floor())
		if Rect2i(0,0,width,rows).has_point(p): order(p)

func box(r,c,radius=14,border=0,edge=INK):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border)
	style.border_color=edge
	draw_style_box(style,r)

func label(x,y,w,s,size=22,c=CREAM):
	draw_string(font,Vector2(x,y+size*.37),str(s),HORIZONTAL_ALIGNMENT_CENTER,w,size,c)

func btn(x,y,w,h,s,fn,c=CREAM,size=22):
	var r=Rect2(x,y,w,h)
	buttons.append([r,fn])
	box(Rect2(x,y+4,w,h),Color("#0b2226"))
	box(r,c.lightened(.09) if r.has_point(get_local_mouse_position()) else c,14,3)
	label(x,y+h*.5,w,s,size,INK)

func bar(x,y,w,n,c,h=10):
	box(Rect2(x,y,w,h),INK,h/2)
	if n>0: box(Rect2(x,y,w*minf(n,1.),h),c,h/2)

func sprite(id,pos,h,alpha=1.,flip=false):
	var tex=sheets[id]
	var cell=tex.get_size()/Vector2(5,ceil(FRAMES[id]/5.))
	var f=int(clock*11)%FRAMES[id]
	var size=cell*h/cell.y
	draw_set_transform(pos,0,Vector2(-1 if flip else 1,1))
	draw_texture_rect_region(tex,Rect2(-size*.5,size),Rect2(Vector2(f%5,f/5)*cell,cell),Color(1,1,1,alpha))
	draw_set_transform(Vector2.ZERO)

func water(r):
	draw_rect(r,Color("#258fa4"))
	for i in 85:
		var a=r.position+Vector2(fposmod(i*87.+clock*9,r.size.x-36)+18,fposmod(i*61.,r.size.y-16)+8)
		draw_line(a-Vector2(11,0),a+Vector2(11,0),Color("#54bdc4"),3,true)

func home():
	draw_rect(Rect2(0,0,1280,720),Color("#9cdacc"))
	draw_circle(Vector2(164,120),78,Color("#ffedab"))
	for i in 14:
		draw_circle(Vector2(i*110,380+sin(i)*42),155,Color("#4c9772"))
		draw_circle(Vector2(i*108,434),120,Color("#256456"))
	water(Rect2(0,436,1280,284))
	for i in 20: draw_circle(Vector2(i*36,660+sin(i)*12),65,Color("#83bf50"))
	draw_line(Vector2(331,463),Vector2(80,316),Color("#613d26"),10,true)
	draw_line(Vector2(80,316),Vector2(100,541),CREAM,2)
	draw_circle(Vector2(100,541+sin(clock*4)*4),9,RED)
	sprite(5,Vector2(387,435),376,1.,true)
	sprite(0,Vector2(227,583),131)
	sprite(2,Vector2(534,567),145)
	box(Rect2(47,47,551,142),Color("#75452c"),29,6,Color("#442d25"))
	box(Rect2(58,58,529,120),Color("#965834"),22,3,Color("#cc9257"))
	label(60,89,525,"植 物 大 战 僵 尸",26,CREAM)
	label(60,138,525,"绝 密 鱼 塘",57,GOLD)
	box(Rect2(628,33,616,651),INK,30,5,Color("#508675"))
	label(651,86,570,"金币  %d      力量  %d      装备价值  %d" % [coins,level,value()],24,GOLD)
	if page=="result":
		label(653,212,566,result,48,LEAF if result=="撤离成功" else RED)
		label(656,322,562,"带出 %d 件物资，自动出售 +%d 金币"%[bag.size(),income] if result=="撤离成功" else "本局物资与竿线丢失，已补给竹竿",25)
		btn(739,490,396,80,"返回营地",func(): page="home",GOLD)
	elif page=="shop":
		for i in 3:
			btn(673,140+i*80,525,64,"%s套装    %d    %s"%[RODS[i],PRICE[i],"已装备" if i==kit else "换装差价 %+d"%(PRICE[i]-value())],func(): shop(i),LEAF if kit==i else CREAM)
		btn(673,402,525,66,("重新购买" if line_hp<=0 or rod<=0 else "整备竿线")+"    %d 金币"%repair(),func(): shop(3))
		btn(673,483,525,66,"训练力量 +1     %d 金币"%(level*2000),func(): shop(4))
		btn(673,580,525,65,"返回营地",func(): page="home",GOLD)
	else:
		for i in 3:
			var y=136+i*92
			btn(667,y,539,78,"",func(): diff=i,LEAF if diff==i else CREAM)
			label(678,y+39,90,["简单","困难","噩梦"][i],21,INK)
			label(778,y+39,138,MAPS[i],27,INK)
			label(926,y+39,260,"%d 分钟   门槛 %d"%[[8,12,15][i],GATE[i]],20,INK)
		label(650,449,570,"%s    耐久 %d%%    线组 %d / %d"%[RODS[kit],rod,line_hp,LINE[kit]])
		label(650,502,570,"死亡、超时或退出会丢失竿线和背包物资",20,RED)
		btn(668,550,203,82,"装备与训练",func(): page="shop")
		btn(884,550,320,82,"出发  ›" if value()>=GATE[diff] else "还差 %d"%(GATE[diff]-value()),begin,GOLD,30)

func center(p):
	return origin+(Vector2(p)+Vector2(.5,.5))*scale_px

func board():
	scale_px=minf(1224./width,474./rows)
	var s=scale_px
	origin=Vector2(640,339)-Vector2(width,rows)*s*.5
	var field=Rect2(origin,Vector2(width,rows)*s)
	box(field.grow(9),Color("#845e39"),10,3,Color("#c59861"))
	water(Rect2(origin,Vector2(shore,rows)*s))
	for i in rows*2:
		var pad=center(Vector2(.07+fposmod(i*1.37,shore-1.8),fposmod(i*.59,rows-.6)))
		var radius=s*(.13+.07*sin(i*11.))
		draw_circle(pad+Vector2(0,3),radius,Color("#176c70"))
		draw_circle(pad,radius,Color("#61b966"))
		draw_colored_polygon([pad,pad+Vector2(radius,0),pad+Vector2(.78,-.63)*radius],Color("#258fa4"))
		if i%3==1:
			for k in 5: draw_circle(pad+Vector2.from_angle(k*TAU/5)*5,4,Color("#ffe8e3"))
			draw_circle(pad,3,GOLD)
	for x in range(shore,width):
		for y in rows:
			var p=Vector2i(x,y)
			var a=center(p)
			var rect=Rect2(a-Vector2.ONE*s*.5,Vector2.ONE*s)
			var grass=Color("#8fc752") if (x+y)%2 else Color("#83ba48")
			draw_rect(rect.grow(.35),grass.darkened(.15*diff))
			for i in 3:
				var tuft=a+Vector2(sin(x*17+y*7+i),cos(x+y*9+i*4))*s*.38
				draw_line(tuft,tuft+Vector2(3,-5),Color("#3b753942"),2)
			if rocks.has(p):
				box(rect.grow(-6),Color("#687577"),10,4,INK)
				label(a.x-s/2,a.y,s,"†",30)
			if tool in [0,1,2] and open(p): draw_circle(a,4,CREAM)
			if tool==3 and (p==cave or plants.has(p)): draw_rect(rect.grow(-2),GOLD,false,4)
	for i in rows*5:
		var a=origin+Vector2(s*shore,s*(i+.5)/5.)
		draw_line(a,a+Vector2(-4,-7),Color("#bfdd69"),3)
		draw_line(a,a+Vector2(4,-10),Color("#577f31"),3)
	for y in pools:
		var a=center(Vector2(shore-1,y))
		var c=GOLD if pools[y].gold else Color.WHITE
		draw_arc(a,s*(.31+.04*sin(clock*4)),0,TAU,40,c,2,true)
		for i in 5:
			draw_circle(a+Vector2(sin(i*4)*.18,.24-fposmod(clock*.42+i*.19,.55))*s,s*(.04+i*.01),c,false,2,true)
	var hole=center(cave)
	for i in 9: draw_circle(hole+Vector2.from_angle(i*TAU/9)*s*.32,s*.14,Color("#a97847"))
	draw_circle(hole,s*.315,Color("#392924"))
	draw_arc(hole,s*.36,PI,TAU,24,Color("#dfac61"),s*.09,true)
	label(hole.x-s/2,hole.y,s,"?",int(s*.41),GOLD)
	for p in plants:
		var plant=plants[p]
		sprite(plant.id,center(p),s*.81)
		bar(center(p).x-s*.32,center(p).y+s*.37,s*.64,plant.hp/(260. if plant.id==1 else 65.),LEAF,5)
	for z in enemies:
		var a=center(z.pos)
		sprite(4 if z.eat else 3,a-Vector2(0,s*.12),s*1.16)
		if z.warn>0: label(a.x-25,a.y-s*.6,50,"!",32,RED)
	for p in peas:
		draw_circle(center(p),s*.105,INK)
		draw_circle(center(p),s*.08,LEAF)
	var me=center(hero)
	if fish!="":
		var bob=me+Vector2(-s,sin(clock*5)*4)
		var tip=me-Vector2(s*.76,s*.64)
		draw_line(me,tip,Color("#542e1f"),6)
		draw_line(tip,bob,CREAM,2)
		draw_circle(bob,8,RED)
	if stun>0 and wet: me.x-=s*.65
	draw_circle(me+Vector2(0,s*.35),s*.21,Color("#16352980"))
	sprite(5,me-Vector2(0,s*.16+abs(sin(clock*16))*5*int(route.size()>0)),s*1.22,.55 if hit>.6 else 1.,face_left)
	if job!="":
		var a=center(target)
		draw_arc(a,s*.43,0,TAU,40,GOLD,4)
		if job=="plant": sprite(seed_id,a,s*.78,.65)
		if job=="cast" and work>0:
			draw_line(me,me.lerp(a,work/duration()),CREAM,3)
		if job in ["remove","dig"]:
			draw_texture_rect(shovel,Rect2(a-Vector2.ONE*s*.34+Vector2(0,8*sin(work*18)),Vector2.ONE*s*.68),false)
		if work>0: bar(a.x-48,a.y+25,96,work/duration(),GOLD)


func hud():
	label(15,28,152,MAPS[diff],24)
	label(15,65,152,"%02d:%02d"%[int(remain)/60,int(remain)%60],25,GOLD)
	label(168,25,155,"生命 %d"%hp,20)
	bar(182,49,130,hp*.01,RED,14)
	label(326,25,180,"阳光 %d"%sun,22,GOLD)
	label(326,61,180,"力量 %d"%power(),19)
	label(516,25,228,"%s %d%%   线 %d"%[RODS[kit],rod,line_hp],19)
	label(516,61,228,"钩 %d   饵 %d"%[hooks,bait],20)
	label(742,43,175,"估值 %d"%total(),20,GOLD)
	btn(926,12,177,59,"背包  B",func(): popup="bag"; selected=null)
	btn(1116,12,137,59,"放弃",func(): popup="quit",RED)
	for i in 4:
		var x=21+i*139
		btn(x,601,130,98,"",func(): pick(i),GOLD if tool==i else CREAM)
		if i==3:
			draw_texture_rect(shovel,Rect2(x+37,607,55,55),false)
		else:
			sprite(i,Vector2(x+44,635),55)
			label(x+70,636,56,"%ds"%ceili(cd[i]) if cd[i]>0 else COST[i],18,Color("#a03725") if sun<COST[i] or cd[i]>0 else INK)
		label(x,679,130,SEEDS[i],19,INK)
	if fish!="":
		btn(958,603,169,94,"按住收线",func(): held=true,LEAF if held else GOLD,25)
		btn(1135,603,122,94,"切线",func(): end_cast("切线"),RED)
		if fish=="fight":
			for i in 3: label(579,620+i*31,80,["张力","上岸","时间"][i],18)
			var x=664
			for i in 4:
				draw_rect(Rect2(x,613,[81,121.5,54,13.5][i],14),[Color.SKY_BLUE,LEAF,GOLD,RED][i])
				x+=[81,121.5,54,13.5][i]
			draw_rect(Rect2(661+tension*2.7,608,6,24),Color.WHITE)
			bar(664,645,270,progress*.01,LEAF,13)
			bar(664,676,270,timer/18.,GOLD,13)
		else:
			label(565,639,390,{"wait":"等待咬钩…","bite":"咬钩了！快收线","risk":"力量不足！吃玉米或切线"}[fish],24,GOLD)
			label(565,676,390,"%.1f 秒"%timer,19)
	else:
		var hint="点气泡钓鱼   ·   铲子挖洞撤离"
		if tool>=0: hint="点植物铲除，点洞口挖掘" if tool==3 else "点草地种下"+SEEDS[tool]
		elif job!="": hint={"dig":"开挖撤离通道","cast":"前往钓点","plant":"前往种植","remove":"前往铲除","move":"移动中"}[job]
		elif rod<=0 or line_hp<=0: hint="装备报废，请用铲子挖洞撤离"
		if stun>0: hint="落水自救中…" if wet else "切线中…"
		label(567,631,692,hint,25,GOLD)
		if notice_time<=0: label(567,675,692,"WASD 移动   /   1–4 工具   /   空格收线   /   C 切线",18)

func item_rect(item):
	return Rect2(Vector2(346,198)+Vector2(item.rect.position)*82,Vector2(item.rect.size)*82).grow(-3)

func overlay():
	buttons.clear()
	draw_rect(Rect2(0,0,1280,720),Color("#082425ac"))
	if popup=="bag":
		box(Rect2(304,113,672,484),TEAL,22,4)
		label(335,156,610,"渔篓    ·    打开背包时战斗继续",24)
		for i in 16: box(Rect2(346+i%4*82,198+i/4*82,82,82).grow(-2),INK)
		for item in bag:
			var r=item_rect(item)
			btn(r.position.x,r.position.y,r.size.x,r.size.y,LOOT[item.id],func(): selected=item,GOLD if selected==item else CREAM,17)
		if selected!=null and selected in bag:
			label(694,226,244,"%s  %d 金币"%[LOOT[selected.id],worth(selected.id)],20)
			if selected.id in [1,2,3]:
				btn(704,265,218,55,"力量 +1  45秒" if selected.id==1 else "恢复耐久",func(): use_item(selected,false); selected=null,LEAF)
			btn(704,334,218,55,"丢弃",func(): use_item(selected,true); selected=null,RED)
		else: label(680,275,268,"点物品使用或丢弃",19)
		if pending>=0:
			btn(693,410,241,57,"放弃待收 "+LOOT[pending],func(): pending=-1,RED,18)
		btn(704,501,218,58,"关闭",func(): popup="")
	else:
		box(Rect2(320,230,640,260),TEAL)
		label(330,304,620,"切线会损失一钩一饵，确认切线？" if popup=="cut" else "放弃将丢失本局竿线与物资，确认离开？",24)
		btn(374,370,246,72,"继续游戏",func(): popup="")
		btn(659,370,246,72,"确认",confirm,RED)

func confirm():
	if popup=="cut": end_cast("切线")
	else: finish("放弃行动")
	popup=""

func _draw():
	buttons.clear()
	draw_rect(Rect2(0,0,1280,720),INK)
	if page=="play":
		board()
		hud()
		if popup!="": overlay()
	else: home()
	if notice_time>0:
		var y=675 if page=="play" and fish=="" else (112 if page=="play" else 652)
		var x=576 if y==675 else 23
		box(Rect2(x,y-23,655,46),INK)
		label(x,y,655,note,19,GOLD)



