extends Control

const SAVE = "user://story.cfg"
const ROLES = ["路人甲","头号粉丝","命定之人","雷霆供电商","首席经纪人"]
const TASKS = ["直接开玩","关注 UP 主","一键三连","为 UP 主充电","分享作品"]
const ACTS = ["讲台上的秘密","走廊偶遇实操","请停止共享屏幕","第十七次修订","替他填完最后一页"]
const INK = Color("#202038")
const TEAL = Color("#146965")
const GOLD = Color("#ffbe57")
const PAPER = Color("#fff6df")
var data: Dictionary
var save := ConfigFile.new()
var state: Dictionary
var menu := ""
var viewing := -1
var box := VBoxContainer.new()
var art := TextureRect.new()
var keepsake := TextureRect.new()
var font := SystemFont.new()
var save_failed := false

func _ready():
	font.font_names = ["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	data = JSON.parse_string(FileAccess.get_file_as_string("res://story.json"))
	save.load(SAVE)
	state = save.get_value("game","current",{})
	menu = "home" if not state.is_empty() else "start"
	art.texture = preload("res://jiahao.svg")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0,0.34,0.49,0.77,1.0])
	fade.gradient.colors = PackedColorArray([Color.TRANSPARENT,Color.TRANSPARENT,Color("121328bd"),Color("101125ef"),Color("101125fa")])
	fade.fill_to = Vector2.DOWN
	fade.height = 1024
	var shade := TextureRect.new()
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keepsake.position = Vector2(474,438)
	keepsake.size = Vector2(216,180)
	keepsake.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	keepsake.pivot_offset = keepsake.size/2
	keepsake.rotation_degrees = -9
	add_child(keepsake)
	box.add_theme_constant_override("separation",14)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_END
	box.offset_left = 36
	box.offset_right = -36
	box.offset_bottom = -42
	box.offset_top = 42
	render()

func persist():
	save.set_value("game","current",state)
	save_failed = save.save(SAVE) != OK

func label(value:String, pixels:int, color:Color=INK):
	var line = Label.new()
	line.text = value
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_override("font",font)
	line.add_theme_font_size_override("font_size",pixels+6)
	line.add_theme_color_override("font_color",GOLD if color==TEAL else PAPER)
	line.add_theme_color_override("font_shadow_color",Color("090a20cc"))
	line.add_theme_constant_override("shadow_offset_y",3)
	box.add_child(line)
	return line

func button(value:String, action:Callable, color:Color=INK, pixels:int=21):
	var b = Button.new()
	b.text = value
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_color_override("font_disabled_color",Color("#c4c5d3"))
	b.custom_minimum_size.y = 76
	b.add_theme_font_override("font",font)
	b.add_theme_font_size_override("font_size",pixels+7)
	for mode in ["normal","hover","pressed","focus","disabled"]:
		var style = StyleBoxFlat.new()
		style.bg_color = color if mode=="normal" else color.lightened(0.14)
		if color==INK:
			style.bg_color.a = 0.82
			style.set_border_width_all(2)
			style.border_color = Color("ffffff60")
		if mode=="disabled":
			style.bg_color = Color("#28283bbe")
		style.set_corner_radius_all(20)
		style.set_content_margin_all(10)
		b.add_theme_stylebox_override(mode,style)
		b.add_theme_color_override("font_"+mode+"_color",INK if color==GOLD else Color.WHITE)
	b.pressed.connect(action)
	box.add_child(b)
	return b

func space():
	var gap = Control.new()
	gap.custom_minimum_size.y = 4
	box.add_child(gap)

func show_menu(page:String):
	menu = page
	render()

func render():
	keepsake.hide()
	for node in box.get_children():
		box.remove_child(node)
		node.queue_free()
	art.modulate = Color.WHITE
	if save_failed:
		label("存档失败，请检查本地存储空间",16)
	match menu:
		"home":
			label("攻略嘉豪",52)
			label("他电脑里怎么也有个攻略？",26,TEAL)
			space()
			button("继续故事    ·    "+ROLES[state.role],show_menu.bind(""),GOLD)
			button("重新选角",show_menu.bind("start"))
			button("结局图鉴",show_menu.bind("gallery"),TEAL)
		"start","cards":
			label("攻略嘉豪   /   角色卡",22,TEAL)
			label("在嘉豪眼里，你是谁？",38)
			label("本地试玩  ·  五张卡均可体验，互动条件仅作展示",19)
			space()
			for i in range(5):
				var selected = i==state.get("role",0)
				button(TASKS[i]+"     /     "+ROLES[i],select.bind(i),GOLD if selected else INK)
			if not state.is_empty():
				button("返回",show_menu.bind("" if menu=="cards" else "home"),TEAL)
		"gallery":
			var unlocked = save.get_value("game","gallery",[])
			label("结局图鉴     %d / 10"%unlocked.size(),32)
			for i in range(10):
				var title = data.end[i].title if i in unlocked else "未解锁"
				var kind = "约定" if i>=5 else "告白"
				var b = button(kind+"  /  "+ROLES[i%5]+"   "+title,review.bind(i),TEAL if i>=5 else INK,16)
				b.custom_minimum_size.y = 56
				b.disabled = i not in unlocked
			button("返回标题",show_menu.bind("home"),GOLD)
		"review":
			ending(viewing,true)
		_:
			play()

func review(index:int):
	viewing = index
	show_menu("review")

func select(index:int):
	if menu=="start":
		state = {"role":index,"act":0,"stage":"intro","item":-1,"final":-1,"queue":data.intro.duplicate(),"asked":false}
		if save.has_section("checkpoints"):
			save.erase_section("checkpoints")
	else:
		state.role = index
	menu = ""
	update_story()

func update_story():
	if state.queue.is_empty():
		match state.stage:
			"intro":
				state.stage = "choice"
			"after_open":
				state.act = 1
				state.stage = "choice"
				var event = data.events[state.role]
				if state.role==0 and not state.math:
					event = "嘉豪问「你一般做到第几题才肯抬头？」你说「看谁叫我」。他回「那我叫一次试试」。"
				state.queue = [event]+data.hall+[state.callback]
			"after_hall":
				state.act = 2
				state.stage = "choice"
				state.queue = ["周五班会。嘉豪背对大屏，举起话筒。"]
				if state.item>=0:
					state.queue.append(["他隔空比了个五。","他悄悄敲了两下话筒。","他咬住吸管逗你。","他对你无声倒数。","他举起手表给你看提前到场的时间。"][state.item])
				state.queue += data.screen
			"rescue":
				if state.rescue==3:
					state.stage = "side"
					state.queue = data.side[state.location][0].duplicate()
				else:
					alone()
			"after_side":
				alone()
			"after_reply":
				state.act = 4
				state.stage = "choice"
				state.queue = [state.postscript,"嘉豪　所以，明天我该以什么身份来找你？"]
			"ending":
				state.stage = "result"
				var unlocked = save.get_value("game","gallery",[])
				if state.final not in unlocked:
					unlocked.append(state.final)
					save.set_value("game","gallery",unlocked)
	if state.queue.is_empty() and state.stage=="choice" and state.act in [1,4]:
		save.set_value("checkpoints",str(state.act),state.duplicate(true))
	persist()
	render()

func alone():
	state.act = 3
	state.stage = "choice"
	state.queue = data.alone.duplicate()
	if state.rescue==3:
		state.queue.append("嘉豪的备注　"+state.memo)
	state.queue += data.ppt+[data.react[state.rescue],"嘉豪　如果你只是觉得我挺好笑的，也行。你直说。明天开始，我换条路。"]

func advance(skip:bool=false):
	if state.queue.is_empty():
		return
	if skip:
		state.queue.clear()
	else:
		state.queue.pop_front()
	update_story()

func rewind(act:int):
	var role = state.role
	state = save.get_value("checkpoints",str(act)).duplicate(true)
	state.role = role
	update_story()

func choose(option:int):
	var act = state.act
	var role = state.role
	if state.stage=="side":
		var answer = data.side[state.location][1][option]
		state.memo = answer[2]
		state.queue = [answer[1]]
		state.stage = "after_side"
	elif act==4:
		if option==2:
			state.asked = true
			state.queue = data.extra.duplicate()
		else:
			state.final = role+5*option
			state.stage = "ending"
			state.queue = data.end[state.final].lines.duplicate()
	else:
		if option==3:
			state.queue = [data.special[act-1][role][2]]
		else:
			state.queue = data.choices[act][option][1].duplicate()
		match act:
			0:
				if option==0 and role>0:
					state.queue = [data.open[role][3]]
				state.math = option==0 and role==0
				var photo = ["第三题草稿","水杯上的箭头","收藏图标","满格电池","隔壁班门牌"][role]
				state.callback = ["嘉豪给你发来一张照片。是"+photo+"。","嘉豪　上次那个内向的朋友，今天自己来了。","嘉豪发来一张两边袖子都拍干净的照片。"][option]
				state.stage = "after_open"
				state.queue += data.classroom
			1:
				state.item = role if option==3 else -1
				state.hall = option
				if option==3:
					state.queue.append("获得信物　"+data.special[0][role][3]+"，告白时可以再提起。")
				state.stage = "after_hall"
				state.queue += data.rehearse
			2:
				state.location = role
				state.rescue = option
				state.stage = "rescue"
				state.queue += data.note
			3:
				state.postscript = ["他把椅子移到门边给你看距离。","他在卷子上留了一道题，约好明天讲。","他在桌面上画了一条经过你的路线。","批注　"+data.special[2][role][3]][option]
				state.queue.append(["他把文档里的「自然」两个字删了。","他对着玻璃窗说「你看，我就说有用」。","他指着便利贴问「你能不能把答案也贴回来？」","嘉豪　别忘了，咱们还有个约定。"][state.hall])
				state.queue += data.blank
				state.stage = "after_reply"
	update_story()

func play():
	var role = state.role
	var act = state.act
	if state.stage=="result":
		ending(state.final,false)
		return
	label("第%d幕    /    "%(act+1)+ACTS[act],23,TEAL)
	if state.stage!="ending":
		var item = "" if state.item<0 else "     ·     信物  "+data.special[0][state.item][3]
		button(ROLES[role]+"   ·   切换身份"+item,show_menu.bind("cards"),TEAL,18)
	space()
	if not state.queue.is_empty():
		var parts = state.queue[0].split("　",true,1)
		if parts.size()>1:
			label(parts[0],23,TEAL)
		label(parts[-1],28)
		space()
		button("继续    ›",advance.bind(false),GOLD)
		button("快进本段",advance.bind(true))
	elif state.stage=="side":
		label(data.side[state.location][0][0],26)
		for i in range(2):
			button(data.side[state.location][1][i][0],choose.bind(i))
	elif act==4:
		label("你希望我明天以什么身份来找你？",26)
		button(data.end[role].option,choose.bind(0),GOLD,19)
		if state.item==role:
			button(data.end[role+5].option,choose.bind(1),TEAL)
		else:
			button("回到走廊赴约   /   "+data.special[0][role][3],rewind.bind(1),TEAL)
		if not state.asked:
			button("再听他说两句",choose.bind(2))
	else:
		var question = [data.open[role][1],"你准备怎么跟他偶遇？","全班都在看，怎么救场？","他准备退出了，你怎么留他？"][act]
		label(question,24)
		for i in range(3):
			var special = act==0 and i==0
			var value = data.open[role][2] if special else data.choices[act][i][0]
			button(value,choose.bind(i),GOLD if special else INK,19)
		if act>0:
			button(data.special[act-1][role][1],choose.bind(3),GOLD,19)
	button("返回标题",show_menu.bind("home"),INK,18)

func ending(index:int,reading:bool):
	var result = data.end[index]
	keepsake.texture = load("res://keepsakes/%d.svg"%index)
	keepsake.show()
	art.modulate = [Color.WHITE,Color("ffdfde"),Color("fdedb5"),Color("c5eaff"),Color("ebceff")][index%5]
	label("雷霆结局   /   "+ROLES[index%5]+("   ·   兑现约定" if index>=5 else "   ·   直接告白"),22,TEAL)
	space()
	label(result.title,32)
	label(result.body,24)
	label(result.quote,24,TEAL)
	space()
	if not reading:
		button("回到告白前",rewind.bind(4),GOLD)
		button("回到走廊赴约",rewind.bind(1))
	button("结局图鉴",show_menu.bind("gallery"),TEAL)
	button("返回标题",show_menu.bind("home"))
