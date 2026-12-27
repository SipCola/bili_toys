extends Node2D

const MAPS = ["后院鱼塘","废弃农场","午夜湿地"]
const RODS = ["竹竿","碳素竿","黄金竿"]
const GATE = [0,15000,80000]
const PRICE = [0,17000,80000]
const LINE = [100,160,250]
const COST = [100,50,50]
const SEEDS = ["豌豆射手","坚果","向日葵","铲子"]
const LOOT = ["鲫鱼","玉米","备用线","备用竿","黄金花"]
const SIZE = [Vector2i.ONE,Vector2i.ONE,Vector2i(1,2),Vector2i(1,3),Vector2i(2,2)]
const DIR = [Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT]
const SAVE = "user://pond.cfg"
var page = "home"
var diff = 0
var coins = 0
var level = 1
var kit = 0
var rod = 100
var line_hp = 100.0
var width = 12
var rows = 5
var shore = 4
var hero = Vector2.ZERO
var cave = Vector2i.ZERO
var rocks = {}
var plants = {}
var enemies = []
var peas = []
var pools = {}
var bag = []
var pending = -1
var popup = ""
var hp = 100
var sun = 150
var cd = [0.,0.,0.]
var tool = -1
var job = ""
var target = Vector2i.ZERO
var route = []
var work = 0.
var seed_id = 0
var marked = null
var remain = 0.
var spawn = 0.
var daylight = 0.
var hit = 0.
var buff = 0.
var stun = 0.
var wet = false
var hooks = 3
var bait = 5
var fish = ""
var timer = 0.
var tension = 0.
var progress = 0.
var weight = 0
var rare = false
var held = false
var refill = 0.
var note = ""
var notice_time = 0.
var result = ""
var income = 0
var clock = 0.
var testing = false

func tell(s):
	note = s
	notice_time = 3.

func value():
	return floori([0,12000,45000][kit]*rod/100.) + floori([0,5000,35000][kit]*line_hp/LINE[kit])

func save_profile(deployed=false):
	if testing: return true
	var cfg = ConfigFile.new()
	cfg.set_value("home","data",[coins,level,0,100,100.] if deployed else [coins,level,kit,rod,line_hp])
	if cfg.save(SAVE) != OK:
		tell("存档写入失败，请检查目录权限")
		return false
	return true

func restore():
	var cfg = ConfigFile.new()
	if cfg.load(SAVE)==OK:
		var data = cfg.get_value("home","data")
		coins=data[0]
		level=data[1]
		kit=data[2]
		rod=data[3]
		line_hp=data[4]

func repair():
	var lost = PRICE[kit]-value()
	return ceili(lost*.6) if rod>0 and line_hp>0 else lost

func shop(i):
	var cost = level*2000 if i==4 else (repair() if i==3 else PRICE[i]-value())
	if coins<cost:
		tell("金币还差 %d" % (cost-coins))
		return
	coins-=cost
	if i==4:
		level+=1
	else:
		if i<3: kit=i
		rod=100
		line_hp=float(LINE[kit])
	save_profile()

func begin():
	if value()<GATE[diff]:
		tell("装备价值还差 %d，请先换装或整备" % (GATE[diff]-value()))
		return
	if kit==0: shop(0)
	if rod<=0 or line_hp<=0: return tell("竿线已报废，请先整备或换装")
	if not save_profile(true): return
	page="play"
	width=12+6*diff
	rows=5+2*diff
	shore=4+diff
	hero=Vector2(width-2,rows/2)
	cave=Vector2i(randi_range([4,11,21][diff],[7,16,22][diff]),randi_range(0,rows-1))
	rocks.clear()
	for col in range(shore+3,width-2,4):
		if diff==0: break
		for y in range(1,rows-1,3):
			var p=Vector2i(col,y)
			if p!=cave: rocks[p]=true
	plants.clear()
	enemies.clear()
	peas.clear()
	pools.clear()
	bag.clear()
	route.clear()
	job=""
	tool=-1
	popup=""
	pending=-1
	hp=100
	sun=150
	cd=[0.,0.,0.]
	hooks=3
	bait=5
	stun=0.
	held=false
	fish=""
	buff=0.
	hit=0.
	remain=[480.,720.,900.][diff]
	spawn=9.
	daylight=10.
	refill=0.
	for i in 3: bubble()
	notice_time=0

func worth(id):
	return [1600,900,2200,3200,9500][id]*[1,5,25][diff]

func total():
	var v=0
	for item in bag: v+=worth(item.id)
	return v

func finish(reason):
	if page!="play": return
	page="result"
	result=reason
	income=0
	if reason=="撤离成功":
		income=total()
		coins+=income
	else:
		kit=0
		rod=100
		line_hp=100.
		bag.clear()
	popup=""
	held=false
	notice_time=0
	save_profile()

func pack(id):
	for y in 4:
		for x in 4:
			var rect=Rect2i(Vector2i(x,y),SIZE[id])
			if rect.end.x>4 or rect.end.y>4: continue
			var valid=true
			for item in bag:
				if item.rect.intersects(rect): valid=false
			if valid:
				bag.append({"rect":rect,"id":id})
				return true
	return false

func use_item(item,discard):
	if not discard:
		match item.id:
			1: buff=45.
			2,3:
				if fish!="" or stun>0 or rod<=0 or line_hp<=0:
					tell("仅空闲时可维护，报废后请撤离")
					return
				if item.id==2: line_hp=float(LINE[kit])
				else: rod=100
			_:
				tell("撤离后自动出售 %d 金币" % worth(item.id))
				return
	bag.erase(item)
	if pending>=0 and pack(pending): pending=-1

func bubble():
	var y=randi_range(0,rows-1)
	while pools.has(y): y=(y+1)%rows
	pools[y]={"life":randf_range(12,20),"gold":randf()<.32}

func valid(p):
	return p.x>=shore and p.x<width and p.y>=0 and p.y<rows and not rocks.has(p)

func open(p):
	return valid(p) and p!=cave and not plants.has(p)

func cancel():
	job=""
	route.clear()
	work=0.

func order(p):
	if stun>0: return tell("暂时无法行动")
	var action="move"
	if tool==3:
		if p==cave: action="dig"
		elif plants.has(p): action="remove"
		else: return tell("铲子只能挖洞或铲除植物")
	elif tool>=0:
		if not open(p): return tell("这里不能种植")
		if sun<COST[tool] or cd[tool]>0: return tell("阳光不足或种子冷却中")
		action="plant"
	elif p.x<shore:
		if p.x<shore-2 or not pools.has(p.y): return tell("请点击岸边冒泡的水格")
		if fish!="": return tell("正在钓鱼，切线将损失一钩一饵")
		if pending>=0: return tell("先打开背包处理待收物品")
		if rod<=0 or line_hp<=0 or min(hooks,bait)<=0: return tell("竿线或钩饵不足，请挖洞撤离")
		p.x=shore-1
		action="cast"
	elif not valid(p): return tell("这里无法通行")
	if fish!="" and (action not in ["plant","remove"] or hero.distance_to(Vector2(p))>1.05):
		popup="cut"
		return
	var start=Vector2i(hero.round())
	var queue=[start]
	var parent={start:null}
	var path=[]
	while not queue.is_empty():
		var a=queue.pop_front()
		var reached = a==p if action=="move" else Vector2(a).distance_to(Vector2(p))<=1
		if reached:
			while a!=null:
				path.push_front(Vector2(a))
				a=parent[a]
			break
		for dir in DIR:
			var b=a+dir
			if valid(b) and not parent.has(b):
				parent[b]=a
				queue.append(b)
	if path.is_empty(): return tell("没有可走的路线")
	route=path
	target=p
	job=action
	work=0.
	seed_id=tool
	tool=-1
	marked=pools.get(p.y) if job=="cast" else plants.get(p)
	notice_time=0

func duration():
	return [3.,5.,8.][diff] if job=="dig" else .32

func walk(dt):
	if job=="": return
	if (job=="cast" and not is_same(pools.get(target.y),marked)) or (job=="remove" and not is_same(plants.get(target),marked)):
		cancel()
		return tell("目标已消失")
	if not route.is_empty():
		hero=hero.move_toward(route.front(),dt*5.4)
		if hero==route.front(): route.pop_front()
		return
	if job=="move": return cancel()
	work+=dt
	if work<duration(): return
	match job:
		"dig": finish("撤离成功")
		"remove": plants.erase(target)
		"plant":
			if open(target) and sun>=COST[seed_id] and cd[seed_id]<=0:
				sun-=COST[seed_id]
				cd[seed_id]=[7.,15.,10.][seed_id]
				plants[target]={"id":seed_id,"hp":260 if seed_id==1 else 65,"tick":.3}
			else: tell("种植失败，未扣阳光")
		"cast":
			fish="wait"
			rare=marked.gold
			timer=randf_range(1.2,3.2)
			held=false
	cancel()


func strength():
	return level+int(buff>0)

func power():
	return strength()+maxi(2,floori([2,7,16][kit]*minf(1.,strength()/float([1,6,15][kit]))))

func end_cast(why):
	if fish=="": return
	fish=""
	held=false
	pools.erase(roundi(hero.y))
	bait-=1
	popup="" if popup=="cut" else popup
	if why=="跑鱼": return tell("鱼跑了，损失一份饵")
	if why!="上岸":
		hooks-=1
		wet=why=="落水"
		stun=.6
		if wet:
			var gap=weight-power()
			var bracket=int(gap>3)+int(gap>7)+int(gap>12)
			stun=[2.,3.,5.,7.][bracket]
			if randf()<[.1,.25,.5,.8][bracket]:
				if bag.is_empty() or randf()<.5: line_hp=0.
				else: bag.erase(bag.pick_random())
		if why=="断线": line_hp=0.
		cancel()
		return tell(why+"，损失一钩一饵")
	rod=maxi(0,rod-[6,4,3][kit])
	if randf()<(.19 if rare else .09):
		var dist=1
		for n in [4,7,11,16,20]:
			if strength()>=n: dist+=1
		while dist>0 and not valid(Vector2i(hero)+Vector2i(dist,0)): dist-=1
		zombie(hero+Vector2(dist,0))
		return tell("钓出了僵尸！")
	var id=[0,0,0,1,2,3].pick_random()
	if randf()<(.16 if rare else .045)*[1,2,4][diff]:
		id=4
		for i in 3: zombie()
	if not pack(id):
		pending=id
		popup="bag"
		return tell("背包空间不足")
	tell("%s 已入包  +%d" % [LOOT[id],worth(id)])

func fishing(dt):
	timer-=dt
	match fish:
		"wait":
			if timer<=0:
				timer=1.
				fish="bite"
				weight=randi_range(1,3+diff*3+int(rare)*2)
		"bite":
			if held or Input.is_key_pressed(KEY_SPACE):
				fish="fight" if power()>=weight else "risk"
				timer=18. if fish=="fight" else 1.5
				tension=42.
				progress=0.
			elif timer<=0: end_cast("跑鱼")
		"risk":
			if power()>=weight:
				fish="fight"
				timer=18.
			elif timer<=0: end_cast("落水")
		"fight":
			tension=clampf(tension+dt*((44 if held or Input.is_key_pressed(KEY_SPACE) else -32)+sin(clock*4)*12),0,100)
			var zone=int(tension>=30)+int(tension>=75)+int(tension>=95)
			progress+=dt*[0,8,18,35][zone]
			line_hp-=dt*[0,0,3,20][zone]
			if tension>=100 or line_hp<=0: end_cast("断线")
			elif progress>=100: end_cast("上岸")
			elif timer<=0: end_cast("跑鱼")

func zombie(pos=null):
	if pos==null:
		pos=Vector2(width-1,randi_range(0,rows-1))
		if diff and randf()<.2 and not rocks.is_empty():
			pos=Vector2(rocks.keys().pick_random())+Vector2.DOWN
		elif diff and randf()<.4:
			pos=Vector2(randi_range(shore+4,width-1),[0,rows-1].pick_random())
	enemies.append({"pos":pos,"hp":100,"check":2.,"warn":0.,"dest":pos.y,"eat":false})

func combat(dt):
	spawn-=dt
	daylight-=dt
	if daylight<=0:
		sun+=25
		daylight=10.
	if spawn<=0:
		spawn=[10.,6.,4.][diff]
		zombie()
	for p in plants:
		var plant=plants[p]
		plant.tick-=dt
		if plant.tick>0: continue
		if plant.id==2:
			sun+=25
			plant.tick=12.
		if plant.id==0:
			for z in enemies:
				if abs(z.pos.y-p.y)<.5 and z.pos.x>=p.x-.3:
					peas.append(Vector2(p))
					plant.tick=1.2
					break
	for i in range(peas.size()-1,-1,-1):
		peas[i].x+=dt*6
		var gone=peas[i].x>=width
		for z in enemies:
			if z.pos.distance_to(peas[i])<.52:
				z.hp-=25
				if z.hp<=0: enemies.erase(z)
				gone=true
				break
		if gone: peas.remove_at(i)
	for z in enemies:
		var p=Vector2i(z.pos.round())
		z.eat=plants.has(p)
		if z.eat:
			plants[p].hp-=dt*14
			if plants[p].hp<=0: plants.erase(p)
			continue
		var dist=z.pos.distance_to(hero)
		if dist<.72:
			if hit<=0:
				hit=.85
				hp-=15
				if job=="dig" and work>0:
					work=0
					tell("受击，挖掘进度重置")
			continue
		z.check-=dt
		if z.warn>0:
			z.warn-=dt
			continue
		if z.pos.y!=z.dest:
			z.pos.y=move_toward(z.pos.y,z.dest,dt*1.2)
			continue
		if z.check<=0:
			z.check=2.
			var next=p+Vector2i(0,signi(roundi(hero.y)-p.y))
			if dist<=5 and next!=p and valid(next) and randf()<[.1,.3,.5][diff]:
				z.warn=.55
				z.dest=float(next.y)
				continue
		if dist<2 and valid(Vector2i(z.pos.move_toward(hero,.4).round())):
			z.pos=z.pos.move_toward(hero,dt*.62)
			z.dest=z.pos.y
		elif rocks.has(p+Vector2i.LEFT):
			z.dest=float(p.y+1)
		else:
			z.pos.x-=dt*(.32+.06*diff)
			if z.pos.x<shore-.5: enemies.erase(z)

func tick(dt):
	remain-=dt
	hit-=dt
	buff-=dt
	stun-=dt
	for i in 3: cd[i]=maxf(0,cd[i]-dt)
	for y in pools.keys():
		if fish!="" and y==roundi(hero.y): continue
		pools[y].life-=dt
		if pools[y].life<=0:
			pools.erase(y)
			refill=randf_range(2,4)
	refill-=dt
	if pools.size()<3 and refill<=0:
		bubble()
		refill=2.
	combat(dt)
	if hp<=0 or remain<=0: return finish("体力耗尽" if hp<=0 else "时间耗尽")
	if fish!="": fishing(dt)
	if stun<=0 and not (job=="dig" and hit>=.85): walk(dt)


